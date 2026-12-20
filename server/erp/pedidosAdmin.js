const express = require('express');
const { ID_VALIDO, obtenerFila, actualizarFila } = require('../appwrite');
const { ErrorApi, ahoraISO, texto, limpiar, ruta, conBloqueo, auditar } = require('./util');
const { productoDelNegocio } = require('./stock');
const { registrarVenta, aVenta } = require('./ventas');
const { exigir } = require('./acceso');

const router = express.Router();
router.use(exigir('pedidos'));

// POST /api/erp/pedidos/:id/completar — el dueño entrega un pedido online:
// se descuenta el stock y el pedido pasa a ser una venta en los reportes.
router.post(
  '/:id/completar',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Pedido inválido.');
    const b = req.body || {};
    const observaciones = texto(b.observaciones, 500);

    const resultado = await conBloqueo(ctx.negocioId, async () => {
      const pedido = await obtenerFila('pedidos', req.params.id);
      if (!pedido || pedido.negocioId !== ctx.negocioId) throw new ErrorApi(404, 'El pedido no existe en esta tienda.');
      if (pedido.estado === 'completado') throw new ErrorApi(409, 'Este pedido ya fue completado.');
      if (pedido.estado === 'cancelado') throw new ErrorApi(409, 'Este pedido fue cancelado.');

      let lineas = [];
      try {
        lineas = JSON.parse(pedido.items || '[]');
      } catch (e) {
        throw new ErrorApi(422, 'El pedido tiene productos ilegibles.');
      }

      const cantidades = new Map();
      for (const l of lineas) {
        const id = l?.producto?.id;
        if (!ID_VALIDO.test(id || '') || !Number.isInteger(l.cantidad) || l.cantidad < 1) continue;
        cantidades.set(id, (cantidades.get(id) || 0) + l.cantidad);
      }
      if (cantidades.size === 0) throw new ErrorApi(422, 'El pedido no tiene productos válidos.');

      const productos = [];
      for (const [productoId, cantidad] of cantidades) {
        const producto = await productoDelNegocio(ctx.negocioId, productoId);
        // Precio pactado en el pedido (si cambió el precio después, se respeta el del pedido).
        const linea = lineas.find((l) => l?.producto?.id === productoId);
        productos.push({ producto, cantidad, precio: Number(linea?.producto?.precio ?? producto.precio) });
      }

      const { fila: venta } = await registrarVenta(ctx, {
        productos,
        metodoPago: pedido.metodoPago === 'qr' ? 'qr' : 'efectivo',
        descuento: 0,
        refCliente: `pedido-${pedido.$id}`,
        origen: 'pedido',
        pedidoId: pedido.$id,
      });

      const actualizado = await actualizarFila(
        'pedidos',
        pedido.$id,
        limpiar({
          estado: 'completado',
          pagoVerificadoPorAdmin: b.pagoVerificado === true ? true : undefined,
          fechaVerificacionAdmin: b.pagoVerificado === true ? ahoraISO() : undefined,
          observacionesPago: observaciones,
        })
      );
      return { pedido: actualizado, venta };
    });

    await auditar(ctx, 'pedido_completado', `Pedido ${resultado.pedido.$id} → venta #${resultado.venta.numero}`);
    res.json({ pedido: { ...resultado.pedido, id: resultado.pedido.$id }, venta: aVenta(resultado.venta) });
  })
);

module.exports = router;
