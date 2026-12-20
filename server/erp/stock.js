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
async function cajaAbierta(negocioId) {
  const cajas = await listarFilas(
    'cajas',
    [q.equal('negocioId', negocioId), q.equal('estado', 'abierta')],
    1
  );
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

module.exports = { productoDelNegocio, moverStock, cajaAbierta, siguienteNumeroVenta, costoDe, costosDelNegocio, fijarCosto };
