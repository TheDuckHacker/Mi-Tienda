const { API_KEY, usuarioDesdeJwt } = require('./appwrite');

const error = (res, status, mensaje) => res.status(status).json({ error: mensaje });

// Middleware: exige servidor configurado y un usuario válido (JWT de Appwrite).
async function autenticar(req, res, next) {
  if (!API_KEY) {
    console.error('❌ APPWRITE_API_KEY no configurada.');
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
}

module.exports = { autenticar, error };
