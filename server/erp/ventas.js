const express = require('express');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, q } = require('../appwrite');
const { ErrorApi, r2, ahoraISO, texto, limpiar, ruta, conBloqueo, auditar, rangoFechas } = require('./util');
const { productoDelNegocio, moverStock, cajaAbierta, siguienteNumeroVenta, costoDe, precioPara, consumirLotes, devolverLotes } = require('./stock');
const { exigir, puede } = require('./acceso');

const router = express.Router();

const METODOS = ['efectivo', 'qr', 'tarjeta', 'credito'];
const REF_VALIDA = /^[a-zA-Z0-9_-]{8,64}$/;

// Forma de la venta que recibe la app (items ya convertidos de JSON).
function aVenta(fila) {
  let items = [];
  try {
    items = JSON.parse(fila.items || '[]');
  } catch (e) {
    items = [];
  }
  return { ...fila, id: fila.$id, items };
}

// Crea la venta (stock, saldo del cliente, caja y correlativo). Dentro de conBloqueo().
async function registrarVenta(ctx, d) {
  const { productos, metodoPago, clienteId, descuento, montoPagado, nota, refCliente, origen, pedidoId } = d;

  const items = [];
  const advertencias = [];
  let subtotal = 0;
  let costoTotal = 0;

  for (const { producto, cantidad, precio, mayor } of productos) {
    const costo = await costoDe(producto.$id);
    const sub = r2(precio * cantidad);
    subtotal += sub;
    costoTotal += costo * cantidad;
    items.push({
      productoId: producto.$id,
      nombre: producto.nombre,
      cantidad,
      precio,
      mayor: mayor === true ? true : undefined,
      costo,
      subtotal: sub,
    });
    if ((Number(producto.stock) || 0) < cantidad) {
      advertencias.push(`Stock insuficiente de ${producto.nombre}: quedará en negativo.`);
    }
  }

  subtotal = r2(subtotal);
  if (descuento > subtotal) throw new ErrorApi(400, 'El descuento no puede superar el subtotal.');
  const total = r2(subtotal - descuento);

  let cliente = null;
  if (clienteId) {
    cliente = await obtenerFila('clientes', clienteId);
    if (!cliente || cliente.negocioId !== ctx.negocioId) {
      throw new ErrorApi(400, 'El cliente no existe en esta tienda.');
    }
  }

  let pagado = total;
  let saldo = 0;
  if (metodoPago === 'credito') {
    if (!cliente) throw new ErrorApi(400, 'Para vender a crédito elige un cliente.');
    pagado = r2(Math.min(Math.max(montoPagado || 0, 0), total));
    saldo = r2(total - pagado);
  }

  const caja = await cajaAbierta(ctx.negocioId, ctx.usuario.id);
  const numero = await siguienteNumeroVenta(ctx.negocio);

  // Stock y lotes primero: así la venta guarda de qué lote salió cada cosa
  // y una anulación puede devolverlo.
  for (let i = 0; i < productos.length; i++) {
    const { producto, cantidad } = productos[i];
    await moverStock(ctx, producto, -cantidad, 'venta', `V${numero}`, undefined);
    const usados = await consumirLotes(ctx, producto, cantidad);
    if (usados.length) items[i].lotes = usados;
  }

  const fila = await crearFila(
    'ventas',
    limpiar({
      negocioId: ctx.negocioId,
      numero,
      fecha: ahoraISO(),
      items: JSON.stringify(items),
      subtotal,
      descuento: r2(descuento),
      total,
      costoTotal: r2(costoTotal),
      metodoPago,
      clienteId: cliente?.$id,
      clienteNombre: cliente?.nombre,
      usuarioId: ctx.usuario.id,
      vendedorNombre: (ctx.usuario.nombre || '').slice(0, 100) || undefined,
      cajaId: caja?.$id,
      sucursalId: caja?.sucursalId,
      estado: 'completada',
      pagado,
      saldo,
      refCliente,
      origen: origen || 'pos',
      pedidoId,
      nota,
    })
  );

  if (cliente && saldo > 0) {
    await actualizarFila('clientes', cliente.$id, { saldo: r2((Number(cliente.saldo) || 0) + saldo) });
  }

  return { fila, advertencias };
}

// POST /api/erp/ventas — venta de mostrador (idempotente por refCliente).
router.post(
  '/',
  exigir('ventas'),
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};

    if (typeof b.refCliente !== 'string' || !REF_VALIDA.test(b.refCliente)) {
      throw new ErrorApi(400, 'Falta la referencia de la venta.');
    }
    if (!METODOS.includes(b.metodoPago)) throw new ErrorApi(400, 'Método de pago inválido.');
    if (!Array.isArray(b.items) || b.items.length === 0 || b.items.length > 100) {
      throw new ErrorApi(400, 'La venta debe tener entre 1 y 100 productos.');
    }
    const descuento = Number(b.descuento ?? 0);
    if (!(descuento >= 0)) throw new ErrorApi(400, 'Descuento inválido.');
    if (b.clienteId && !ID_VALIDO.test(b.clienteId)) throw new ErrorApi(400, 'Cliente inválido.');

    // Unimos líneas repetidas del mismo producto.
    const cantidades = new Map();
    for (const it of b.items) {
      if (!it || !ID_VALIDO.test(it.productoId || '') || !Number.isInteger(it.cantidad) || it.cantidad < 1 || it.cantidad > 100000) {
        throw new ErrorApi(400, 'Hay un producto inválido en la venta.');
      }
      cantidades.set(it.productoId, (cantidades.get(it.productoId) || 0) + it.cantidad);
    }

    const resultado = await conBloqueo(ctx.negocioId, async () => {
      // Idempotencia: si la app reenvía la misma venta (reintento offline), devolvemos la ya creada.
      const previa = await listarFilas('ventas', [q.equal('negocioId', ctx.negocioId), q.equal('refCliente', b.refCliente)], 1);
      if (previa[0]) return { fila: previa[0], advertencias: [], repetida: true };

      const productos = [];
      for (const [productoId, cantidad] of cantidades) {
        const producto = await productoDelNegocio(ctx.negocioId, productoId);
        const { precio, mayor } = precioPara(producto, cantidad);
        productos.push({ producto, cantidad, precio, mayor });
      }

      const r = await registrarVenta(ctx, {
        productos,
        metodoPago: b.metodoPago,
        clienteId: b.clienteId,
        descuento,
        montoPagado: Number(b.montoPagado) || 0,
        nota: texto(b.nota, 200),
        refCliente: b.refCliente,
      });
      return r;
    });

    res.status(resultado.repetida ? 200 : 201).json({
      venta: aVenta(resultado.fila),
      advertencias: resultado.advertencias,
    });
  })
);

// GET /api/erp/ventas?desde&hasta&limit — los cajeros solo ven sus ventas.
router.get(
  '/',
  exigir('ventas'),
  ruta(async (req, res) => {
    const { desde, hasta } = rangoFechas(req.query, 7);
    const limite = Math.min(Number(req.query.limit) || 100, 500);

    const consultas = [
      q.equal('negocioId', req.ctx.negocioId),
      q.gte('fecha', desde),
      q.lte('fecha', hasta),
      q.orderDesc('fecha'),
    ];
    if (!puede(req.ctx.rol, 'ventas_todas')) {
      consultas.push(q.equal('usuarioId', req.ctx.usuario.id));
    }

    const filas = await listarFilas('ventas', consultas, limite);
    res.json({ ventas: filas.map(aVenta) });
  })
);

// POST /api/erp/ventas/:id/anular — devuelve el stock y revierte la deuda del cliente.
router.post(
  '/:id/anular',
  exigir('ventas_anular'),
  ruta(async (req, res) => {
    const ctx = req.ctx;
    if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Venta inválida.');
    const motivo = texto((req.body || {}).motivo, 200);

    const fila = await conBloqueo(ctx.negocioId, async () => {
      const venta = await obtenerFila('ventas', req.params.id);
      if (!venta || venta.negocioId !== ctx.negocioId) throw new ErrorApi(404, 'La venta no existe.');
      if (venta.estado !== 'completada') throw new ErrorApi(409, 'Esta venta ya fue anulada.');

      const aVenta_ = aVenta(venta);
      for (const it of aVenta_.items) {
        const producto = await obtenerFila('productos', it.productoId);
        if (producto && producto.negocioId === ctx.negocioId) {
          await moverStock(ctx, producto, it.cantidad, 'anulacion', `V${venta.numero}`, motivo);
          await devolverLotes(it.lotes);
        }
      }

      if (venta.clienteId && Number(venta.saldo) > 0) {
        const cliente = await obtenerFila('clientes', venta.clienteId);
        if (cliente && cliente.negocioId === ctx.negocioId) {
          await actualizarFila('clientes', cliente.$id, {
            saldo: r2(Math.max(0, (Number(cliente.saldo) || 0) - Number(venta.saldo))),
          });
        }
      }

      return actualizarFila(
        'ventas',
        venta.$id,
        limpiar({ estado: 'anulada', anuladaPor: ctx.usuario.id, fechaAnulacion: ahoraISO(), nota: motivo ? `Anulada: ${motivo}` : undefined })
      );
    });

    await auditar(ctx, 'venta_anulada', `Venta #${fila.numero} por ${fila.total}${motivo ? ` (${motivo})` : ''}`);
    res.json({ venta: aVenta(fila) });
  })
);

module.exports = { router, registrarVenta, aVenta };
