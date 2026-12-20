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

module.exports = { productoDelNegocio, moverStock, cajaAbierta, siguienteNumeroVenta };
