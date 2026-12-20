const express = require('express');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, q } = require('../appwrite');
const { ErrorApi, r2, ahoraISO, texto, limpiar, ruta, conBloqueo, auditar, rangoFechas } = require('./util');
const { productoDelNegocio, moverStock, cajaAbierta, costoDe, fijarCosto, fechaValida, hoy, crearLote } = require('./stock');
const { exigir } = require('./acceso');

const router = express.Router();
router.use(exigir('compras'));

const METODOS = ['efectivo', 'transferencia', 'credito'];

const aCompra = (fila) => {
  let items = [];
  try {
    items = JSON.parse(fila.items || '[]');
  } catch (e) {
    items = [];
  }
  return { ...fila, id: fila.$id, items };
};

// POST /api/erp/compras — ingresa mercadería: sube el stock y actualiza el costo.
router.post(
  '/',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};

    if (!METODOS.includes(b.metodoPago)) throw new ErrorApi(400, 'Método de pago inválido.');
    if (!Array.isArray(b.items) || b.items.length === 0 || b.items.length > 100) {
      throw new ErrorApi(400, 'La compra debe tener entre 1 y 100 productos.');
    }
    if (b.proveedorId && !ID_VALIDO.test(b.proveedorId)) throw new ErrorApi(400, 'Proveedor inválido.');

    const lineas = [];
    for (const it of b.items) {
      const costo = Number(it?.costoUnitario);
      if (!it || !ID_VALIDO.test(it.productoId || '') || !Number.isInteger(it.cantidad) || it.cantidad < 1 || it.cantidad > 1000000 || !(costo >= 0)) {
        throw new ErrorApi(400, 'Hay un producto inválido en la compra.');
      }
      const vencimiento = it.vencimiento ? String(it.vencimiento) : undefined;
      if (vencimiento && !fechaValida(vencimiento)) throw new ErrorApi(400, 'La fecha de vencimiento no es válida (usa AAAA-MM-DD).');
      if (vencimiento && vencimiento < hoy()) throw new ErrorApi(400, 'No puedes ingresar mercadería que ya venció.');
      lineas.push({ productoId: it.productoId, cantidad: it.cantidad, costo: r2(costo), vencimiento, lote: texto(it.lote, 40) });
    }

    const resultado = await conBloqueo(ctx.negocioId, async () => {
      let proveedor = null;
      if (b.proveedorId) {
        proveedor = await obtenerFila('proveedores', b.proveedorId);
        if (!proveedor || proveedor.negocioId !== ctx.negocioId) throw new ErrorApi(400, 'El proveedor no existe.');
      }
      if (b.metodoPago === 'credito' && !proveedor) {
        throw new ErrorApi(400, 'Para comprar a crédito elige un proveedor.');
      }

      const items = [];
      let total = 0;
      const productos = [];
      for (const l of lineas) {
        const producto = await productoDelNegocio(ctx.negocioId, l.productoId);
        productos.push({ producto, l });
        total += l.costo * l.cantidad;
        items.push({ productoId: producto.$id, nombre: producto.nombre, cantidad: l.cantidad, costoUnitario: l.costo, subtotal: r2(l.costo * l.cantidad), vencimiento: l.vencimiento, lote: l.lote });
      }
      total = r2(total);

      let pagado = total;
      let saldo = 0;
      if (b.metodoPago === 'credito') {
        pagado = r2(Math.min(Math.max(Number(b.pagado) || 0, 0), total));
        saldo = r2(total - pagado);
      }

      const caja = b.metodoPago === 'efectivo' || (b.metodoPago === 'credito' && pagado > 0) ? await cajaAbierta(ctx.negocioId, ctx.usuario.id) : null;

      const fila = await crearFila(
        'compras',
        limpiar({
          negocioId: ctx.negocioId,
          fecha: ahoraISO(),
          proveedorId: proveedor?.$id,
          proveedorNombre: proveedor?.nombre,
          items: JSON.stringify(items),
          total,
          pagado,
          saldo,
          metodoPago: b.metodoPago,
          usuarioId: ctx.usuario.id,
          cajaId: caja?.$id,
          nota: texto(b.nota, 200),
        })
      );

      for (const { producto, l } of productos) {
        const stockActual = Math.max(Number(producto.stock) || 0, 0);
        const costoActual = await costoDe(producto.$id);
        // Costo promedio ponderado entre lo que había y lo que entra.
        const nuevoCosto = stockActual > 0 ? r2((stockActual * costoActual + l.cantidad * l.costo) / (stockActual + l.cantidad)) : l.costo;
        await moverStock(ctx, producto, l.cantidad, 'compra', fila.$id);
        await fijarCosto(ctx.negocioId, producto.$id, nuevoCosto);
        if (l.vencimiento) await crearLote(ctx, producto, { cantidad: l.cantidad, vencimiento: l.vencimiento, codigo: l.lote, compraId: fila.$id });
      }

      if (proveedor && saldo > 0) {
        await actualizarFila('proveedores', proveedor.$id, { saldo: r2((Number(proveedor.saldo) || 0) + saldo) });
      }
      return fila;
    });

    await auditar(ctx, 'compra', `Compra por ${resultado.total} (${b.metodoPago})`);
    res.status(201).json({ compra: aCompra(resultado) });
  })
);

router.get(
  '/',
  ruta(async (req, res) => {
    const { desde, hasta } = rangoFechas(req.query, 30);
    const filas = await listarFilas(
      'compras',
      [q.equal('negocioId', req.ctx.negocioId), q.gte('fecha', desde), q.lte('fecha', hasta), q.orderDesc('fecha')],
      Math.min(Number(req.query.limit) || 100, 500)
    );
    res.json({ compras: filas.map(aCompra) });
  })
);

module.exports = router;
