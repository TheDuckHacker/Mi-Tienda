const { crearFila } = require('../appwrite');

class ErrorApi extends Error {
  constructor(status, mensaje) {
    super(mensaje);
    this.status = status;
  }
}

const r2 = (n) => Math.round((Number(n) || 0) * 100) / 100;
const ahoraISO = () => new Date().toISOString();

const texto = (valor, max) =>
  typeof valor === 'string' && valor.trim() ? valor.trim().slice(0, max) : undefined;

// Quita las claves undefined/null para no mandar columnas inexistentes a Appwrite.
const limpiar = (obj) =>
  Object.fromEntries(Object.entries(obj).filter(([, v]) => v !== undefined && v !== null));

function responderError(res, e) {
  if (e instanceof ErrorApi) {
    return res.status(e.status).json({ error: e.message });
  }
  const detalle = e.response?.data?.message || e.message || 'Error desconocido';
  console.error('⚠️ Error en ERP:', detalle);
  return res.status(500).json({ error: `Error del servidor: ${detalle}` });
}

// Envuelve un handler async para convertir los errores en respuestas JSON.
const ruta = (fn) => async (req, res) => {
  try {
    await fn(req, res);
  } catch (e) {
    responderError(res, e);
  }
};

// Ejecuta las operaciones de un mismo negocio de una en una, para que dos
// ventas simultáneas no se pisen al actualizar el stock o los saldos.
// (Válido mientras el servidor corra en una sola instancia.)
const colas = new Map();
function conBloqueo(negocioId, fn) {
  const previo = colas.get(negocioId) || Promise.resolve();
  const actual = previo.then(fn);
  const cola = actual.catch(() => {});
  colas.set(negocioId, cola);
  cola.then(() => {
    if (colas.get(negocioId) === cola) colas.delete(negocioId);
  });
  return actual;
}

// Registro de actividad (best-effort: nunca debe romper la operación).
async function auditar(ctx, accion, detalle) {
  try {
    await crearFila('auditoria', {
      negocioId: ctx.negocioId,
      usuarioId: ctx.usuario.id,
      usuarioNombre: (ctx.usuario.nombre || '').slice(0, 100),
      rol: ctx.rol,
      accion: accion.slice(0, 50),
      detalle: String(detalle || '').slice(0, 500),
      fecha: ahoraISO(),
    });
  } catch (e) {
    console.warn('⚠️ No se pudo registrar auditoría:', e.message);
  }
}

// Parseo de fechas de filtro (?desde=...&hasta=...).
function rangoFechas(query, diasPorDefecto = 30) {
  const hasta = query.hasta ? new Date(query.hasta) : new Date();
  const desde = query.desde
    ? new Date(query.desde)
    : new Date(hasta.getTime() - diasPorDefecto * 24 * 3600 * 1000);
  if (isNaN(hasta) || isNaN(desde)) throw new ErrorApi(400, 'Fechas inválidas.');
  return { desde: desde.toISOString(), hasta: hasta.toISOString() };
}

module.exports = {
  ErrorApi,
  r2,
  ahoraISO,
  texto,
  limpiar,
  ruta,
  responderError,
  conBloqueo,
  auditar,
  rangoFechas,
};
