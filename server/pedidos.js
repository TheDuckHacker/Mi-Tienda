const express = require('express');
const {
  API_KEY,
  ID_VALIDO,
  obtenerFila,
  crearFila,
  actualizarFila,
  usuarioDesdeJwt,
} = require('./appwrite');

const router = express.Router();

const MAX_ITEMS = 50;
const MAX_CANTIDAD = 1000;
const MINUTOS_RECOGIDA_EFECTIVO = 90;

// Campos opcionales que pueden no existir aún en la tabla de pedidos.
const CAMPOS_OPCIONALES = ['clienteNombre', 'clienteTelefono', 'fechaLimiteRecogida'];

const error = (res, status, mensaje) => res.status(status).json({ error: mensaje });

function mensajeAppwrite(e) {
  return e.response?.data?.message || e.message || 'Error desconocido';
}

// Las rutas de pedidos exigen servidor configurado y un usuario válido.
router.use(async (req, res, next) => {
  if (!API_KEY) {
    console.error('❌ APPWRITE_API_KEY no configurada: los pedidos no pueden crearse.');
    return error(res, 500, 'Servidor no configurado correctamente. Contacta al administrador.');
  }

  const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!m) return error(res, 401, 'Debes iniciar sesión.');

  try {
    req.usuario = await usuarioDesdeJwt(m[1]);
    next();
  } catch (e) {
    if (e.response && e.response.status >= 400 && e.response.status < 500) {
      return error(res, 401, 'Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    console.error('⚠️ Error validando sesión:', e.message);
    return error(res, 502, 'No se pudo validar tu sesión. Intenta de nuevo.');
  }
});

// Deja el pedido con la forma que espera la app (campos + id).
const aPedido = (fila) => ({ ...fila, id: fila.$id });

// POST /api/pedidos — crea un pedido en una tienda.
// La app solo manda QUÉ quiere (productoId + cantidad): precios, total,
// estado y fechas los decide el servidor.
router.post('/', async (req, res) => {
  try {
    const { negocioId, items, metodoPago, clienteNombre, clienteTelefono } = req.body || {};

    if (typeof negocioId !== 'string' || !ID_VALIDO.test(negocioId)) {
      return error(res, 400, 'Falta elegir una tienda.');
    }
    if (metodoPago !== 'efectivo' && metodoPago !== 'qr') {
      return error(res, 400, 'Método de pago inválido.');
    }
    if (!Array.isArray(items) || items.length === 0 || items.length > MAX_ITEMS) {
      return error(res, 400, 'El pedido debe tener entre 1 y 50 productos.');
    }
    for (const it of items) {
      if (
        !it ||
        typeof it.productoId !== 'string' ||
        !ID_VALIDO.test(it.productoId) ||
        !Number.isInteger(it.cantidad) ||
        it.cantidad < 1 ||
        it.cantidad > MAX_CANTIDAD
      ) {
        return error(res, 400, 'Hay un producto inválido en el pedido.');
      }
    }

    const negocio = await obtenerFila('negocios', negocioId);
    if (!negocio) return error(res, 404, 'No encontramos esa tienda.');
    if (!negocio.duenoId) return error(res, 500, 'La tienda no tiene dueño asignado.');

    // Precios y datos siempre desde la base de datos, nunca desde la app.
    const productos = await Promise.all(items.map((it) => obtenerFila('productos', it.productoId)));
    const itemsFinales = [];
    let total = 0;

    for (let i = 0; i < items.length; i++) {
      const p = productos[i];
      if (!p || p.negocioId !== negocioId) {
        return error(res, 400, 'Un producto del pedido ya no está disponible en esta tienda.');
      }
      const cantidad = items[i].cantidad;
      total += Number(p.precio) * cantidad;
      itemsFinales.push({
        producto: {
          id: p.$id,
          nombre: p.nombre,
          descripcion: p.descripcion || '',
          precio: p.precio,
          imagen: p.imagen || '',
          categoria: p.categoria || '',
          stock: p.stock ?? 0,
          unidad: p.unidad || 'unidad',
        },
        cantidad,
      });
    }
    total = Math.round(total * 100) / 100;

    const ahora = new Date();
    const data = {
      items: JSON.stringify(itemsFinales),
      total,
      metodoPago,
      estado: 'reservado',
      fechaCreacion: ahora.toISOString(),
      usuarioId: req.usuario.id,
      negocioId,
      pagoConfirmado: false,
      pagoVerificadoPorAdmin: false,
    };
    if (typeof clienteNombre === 'string' && clienteNombre.trim()) {
      data.clienteNombre = clienteNombre.trim().slice(0, 100);
    }
    if (typeof clienteTelefono === 'string' && clienteTelefono.trim()) {
      data.clienteTelefono = clienteTelefono.trim().slice(0, 30);
    }
    if (metodoPago === 'efectivo') {
      data.fechaLimiteRecogida = new Date(
        ahora.getTime() + MINUTOS_RECOGIDA_EFECTIVO * 60 * 1000
      ).toISOString();
    }

    // Solo el cliente y el dueño de ESTA tienda ven el pedido; solo el dueño
    // lo modifica directamente. El cliente actúa por los endpoints de abajo.
    const permisos = [
      ...new Set([
        `read("user:${req.usuario.id}")`,
        `read("user:${negocio.duenoId}")`,
        `update("user:${negocio.duenoId}")`,
        `delete("user:${negocio.duenoId}")`,
      ]),
    ];

    let fila;
    try {
      fila = await crearFila('pedidos', data, permisos);
    } catch (e) {
      const msg = mensajeAppwrite(e);
      if (msg.includes('Unknown attribute') && CAMPOS_OPCIONALES.some((c) => msg.includes(c))) {
        CAMPOS_OPCIONALES.forEach((c) => delete data[c]);
        fila = await crearFila('pedidos', data, permisos);
      } else {
        throw e;
      }
    }

    return res.status(201).json({ pedido: aPedido(fila) });
  } catch (e) {
    console.error('⚠️ Error creando pedido:', mensajeAppwrite(e));
    return error(res, 500, `No se pudo crear el pedido: ${mensajeAppwrite(e)}`);
  }
});

// Carga un pedido y comprueba que pertenece al usuario autenticado.
async function pedidoDelUsuario(req, res) {
  const id = req.params.id;
  if (!ID_VALIDO.test(id)) {
    error(res, 400, 'Pedido inválido.');
    return null;
  }
  const pedido = await obtenerFila('pedidos', id);
  if (!pedido) {
    error(res, 404, 'El pedido no existe.');
    return null;
  }
  if (pedido.usuarioId !== req.usuario.id) {
    error(res, 403, 'Este pedido no es tuyo.');
    return null;
  }
  return pedido;
}

// POST /api/pedidos/:id/cancelar — el cliente cancela su pedido reservado.
router.post('/:id/cancelar', async (req, res) => {
  try {
    const pedido = await pedidoDelUsuario(req, res);
    if (!pedido) return;

    if (pedido.estado !== 'reservado') {
      return error(res, 409, 'Solo se pueden cancelar pedidos reservados.');
    }

    const fila = await actualizarFila('pedidos', pedido.$id, { estado: 'cancelado' });
    return res.json({ pedido: aPedido(fila) });
  } catch (e) {
    console.error('⚠️ Error cancelando pedido:', mensajeAppwrite(e));
    return error(res, 500, `No se pudo cancelar el pedido: ${mensajeAppwrite(e)}`);
  }
});

// POST /api/pedidos/:id/confirmar-pago — el cliente avisa que ya pagó por QR.
router.post('/:id/confirmar-pago', async (req, res) => {
  try {
    const pedido = await pedidoDelUsuario(req, res);
    if (!pedido) return;

    if (pedido.estado === 'completado') {
      return error(res, 409, 'Este pedido ya fue completado. No se puede confirmar el pago nuevamente.');
    }
    if (pedido.estado === 'cancelado') {
      return error(res, 409, 'Este pedido fue cancelado. No se puede confirmar el pago.');
    }
    if (pedido.metodoPago !== 'qr') {
      return error(res, 409, 'Este pedido no se paga por QR.');
    }

    const fila = await actualizarFila('pedidos', pedido.$id, {
      pagoConfirmado: true,
      fechaConfirmacionPago: new Date().toISOString(),
    });
    return res.json({ pedido: aPedido(fila) });
  } catch (e) {
    console.error('⚠️ Error confirmando pago:', mensajeAppwrite(e));
    return error(res, 500, `No se pudo confirmar el pago: ${mensajeAppwrite(e)}`);
  }
});

module.exports = router;
