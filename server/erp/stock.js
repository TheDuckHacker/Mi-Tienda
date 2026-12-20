const { obtenerFila, listarFilas, crearFila, actualizarFila, q } = require('../appwrite');
const { ErrorApi, ahoraISO, limpiar } = require('./util');

// Carga un producto y comprueba que pertenece al negocio.
async function productoDelNegocio(negocioId, productoId) {
  const p = await obtenerFila('productos', productoId);
  if (!p || p.negocioId !== negocioId) {
    throw new ErrorApi(400, 'Un producto ya no está disponible en esta tienda.');
  }
  return p;
}

// Suma `delta` al stock del producto y deja el movimiento en el kardex.
// Debe llamarse dentro de conBloqueo(). Devuelve el stock resultante.
async function moverStock(ctx, producto, delta, tipo, referencia, nota, extraProducto = {}) {
  const stockActual = Number(producto.stock) || 0;
  const nuevoStock = stockActual + delta;

  await actualizarFila('productos', producto.$id, { stock: nuevoStock, ...extraProducto });
  await crearFila(
    'movimientos',
    limpiar({
      negocioId: ctx.negocioId,
      productoId: producto.$id,
      productoNombre: (producto.nombre || '').slice(0, 100),
      tipo,
      cantidad: delta,
      stockResultante: nuevoStock,
      referencia: referencia ? String(referencia).slice(0, 64) : undefined,
      usuarioId: ctx.usuario.id,
      fecha: ahoraISO(),
      nota: nota ? String(nota).slice(0, 200) : undefined,
    })
  );

  producto.stock = nuevoStock;
  return nuevoStock;
}

// Caja abierta del negocio (como mucho una a la vez), o null.
// Cada cajero tiene su propia caja: varias pueden estar abiertas a la vez.
// Con `usuarioId` se busca la caja abierta de esa persona.
async function cajaAbierta(negocioId, usuarioId) {
  const consultas = [q.equal('negocioId', negocioId), q.equal('estado', 'abierta')];
  if (usuarioId) consultas.push(q.equal('abiertaPor', usuarioId));
  const cajas = await listarFilas('cajas', consultas, 1);
  return cajas[0] || null;
}

// Siguiente número de venta del negocio (correlativo).
async function siguienteNumeroVenta(negocio) {
  const numero = (Number(negocio.ultimaVenta) || 0) + 1;
  await actualizarFila('negocios', negocio.$id, { ultimaVenta: numero });
  negocio.ultimaVenta = numero;
  return numero;
}

// ---------------------------------------------------------------------------
// Costos: viven en una tabla privada (erp_costos), con el id del producto como
// id de fila, para que ningún cliente pueda leer lo que le cuesta al negocio.
// ---------------------------------------------------------------------------

async function costoDe(productoId) {
  const fila = await obtenerFila('costos', productoId);
  return fila ? Number(fila.costo) || 0 : 0;
}

// Mapa productoId -> costo de todos los productos del negocio.
async function costosDelNegocio(negocioId) {
  const filas = await listarFilas('costos', [q.equal('negocioId', negocioId)]);
  const mapa = {};
  for (const f of filas) mapa[f.productoId || f.$id] = Number(f.costo) || 0;
  return mapa;
}

async function fijarCosto(negocioId, productoId, costo) {
  const existente = await obtenerFila('costos', productoId);
  if (existente) {
    if (existente.negocioId !== negocioId) throw new ErrorApi(400, 'Producto inválido.');
    await actualizarFila('costos', productoId, { costo });
  } else {
    await crearFila('costos', { negocioId, productoId, costo }, [], productoId);
  }
}

// ---------------------------------------------------------------------------
// Precio por mayor: si el producto tiene precioMayor y cantidadMayor, a partir
// de esa cantidad en una misma venta se cobra el precio por mayor.
// ---------------------------------------------------------------------------
function precioPara(producto, cantidad) {
  const normal = Number(producto.precio) || 0;
  const mayor = Number(producto.precioMayor) || 0;
  const minimo = Number(producto.cantidadMayor) || 0;
  if (mayor > 0 && minimo >= 2 && cantidad >= minimo) return { precio: mayor, mayor: true };
  return { precio: normal, mayor: false };
}

// ---------------------------------------------------------------------------
// Lotes con vencimiento. El stock total sigue en el producto; los lotes dicen
// cuánto de ese stock vence cuándo. Las ventas gastan primero el lote que
// vence antes (PEPS) y NUNCA sacan de un lote vencido.
// ---------------------------------------------------------------------------

// Fecha de hoy en Bolivia (UTC-4), 'AAAA-MM-DD'.
function hoy() {
  return new Date(Date.now() - 4 * 3600 * 1000).toISOString().slice(0, 10);
}

function diasHasta(fecha) {
  const a = Date.parse(`${hoy()}T00:00:00Z`);
  const b = Date.parse(`${fecha}T00:00:00Z`);
  return Math.round((b - a) / 86400000);
}

const FECHA_VALIDA = /^\d{4}-\d{2}-\d{2}$/;
function fechaValida(f) {
  return typeof f === 'string' && FECHA_VALIDA.test(f) && !Number.isNaN(Date.parse(`${f}T00:00:00Z`)) && new Date(`${f}T00:00:00Z`).toISOString().slice(0, 10) === f;
}

// Lotes con unidades de un producto, el que vence antes primero.
async function lotesActivos(negocioId, productoId) {
  const consultas = [q.equal('negocioId', negocioId)];
  if (productoId) consultas.push(q.equal('productoId', productoId));
  const filas = await listarFilas('lotes', consultas);
  return filas.filter((l) => Number(l.cantidad) > 0).sort((a, b) => String(a.vencimiento).localeCompare(String(b.vencimiento)));
}

async function crearLote(ctx, producto, { cantidad, vencimiento, codigo, compraId }) {
  return crearFila('lotes', limpiar({
    negocioId: ctx.negocioId,
    productoId: producto.$id,
    productoNombre: (producto.nombre || '').slice(0, 100),
    codigo: codigo ? String(codigo).slice(0, 40) : undefined,
    vencimiento,
    cantidad,
    cantidadInicial: cantidad,
    fechaIngreso: ahoraISO(),
    compraId,
  }));
}

// Descuenta `cantidad` de los lotes vigentes (PEPS). Devuelve [{loteId, cantidad}]
// con lo que salió de lotes; el resto salió de stock sin lote.
async function consumirLotes(ctx, producto, cantidad) {
  const usados = [];
  let falta = cantidad;
  const hoyStr = hoy();
  for (const lote of await lotesActivos(ctx.negocioId, producto.$id)) {
    if (falta <= 0) break;
    if (String(lote.vencimiento) < hoyStr) continue; // vencido: no se vende
    const toma = Math.min(falta, Number(lote.cantidad));
    await actualizarFila('lotes', lote.$id, { cantidad: Number(lote.cantidad) - toma });
    usados.push({ loteId: lote.$id, cantidad: toma });
    falta -= toma;
  }
  return usados;
}

// Devuelve a sus lotes lo que una venta anulada había sacado.
async function devolverLotes(usados) {
  for (const u of usados || []) {
    const lote = await obtenerFila('lotes', u.loteId);
    if (lote) await actualizarFila('lotes', lote.$id, { cantidad: Number(lote.cantidad) + Number(u.cantidad) });
  }
}

module.exports = {
  productoDelNegocio, moverStock, cajaAbierta, siguienteNumeroVenta, costoDe, costosDelNegocio, fijarCosto,
  precioPara, hoy, diasHasta, fechaValida, lotesActivos, crearLote, consumirLotes, devolverLotes,
};
