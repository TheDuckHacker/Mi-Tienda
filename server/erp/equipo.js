const express = require('express');
const crypto = require('crypto');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, eliminarFila, q } = require('../appwrite');
const { ErrorApi, ahoraISO, texto, limpiar, ruta, auditar } = require('./util');
const { exigir, ROLES_EMPLEADO } = require('./acceso');

const aFila = (f) => ({ ...f, id: f.$id, activo: f.activo !== false });

// Código de invitación legible (sin 0/O/1/I/L), 8 caracteres.
const ALFABETO = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const generarCodigo = () =>
  Array.from(crypto.randomBytes(8), (b) => ALFABETO[b % ALFABETO.length]).join('');

// ---------------------------------------------------- Gestión (solo dueño)

const router = express.Router();
router.use(exigir('equipo'));

router.get(
  '/',
  ruta(async (req, res) => {
    const filas = await listarFilas('empleados', [q.equal('negocioId', req.ctx.negocioId)], 200);
    res.json({ empleados: filas.map(aFila) });
  })
);

// Crea la invitación: el empleado la canjea con su código al entrar a la app.
router.post(
  '/',
  ruta(async (req, res) => {
    const b = req.body || {};
    const nombre = texto(b.nombre, 100);
    if (!nombre) throw new ErrorApi(400, 'Escribe el nombre del empleado.');
    if (!ROLES_EMPLEADO.includes(b.rol)) throw new ErrorApi(400, 'Rol inválido.');

    const fila = await crearFila(
      'empleados',
      limpiar({
        negocioId: req.ctx.negocioId,
        nombre,
        rol: b.rol,
        email: texto(b.email, 150),
        codigoInvitacion: generarCodigo(),
        activo: true,
        fechaCreacion: ahoraISO(),
      })
    );
    await auditar(req.ctx, 'empleado_invitado', `${nombre} (${b.rol})`);
    res.status(201).json({ empleado: aFila(fila) });
  })
);

const cargar = async (req) => {
  if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Empleado inválido.');
  const fila = await obtenerFila('empleados', req.params.id);
  if (!fila || fila.negocioId !== req.ctx.negocioId) throw new ErrorApi(404, 'El empleado no existe.');
  return fila;
};

router.patch(
  '/:id',
  ruta(async (req, res) => {
    const fila = await cargar(req);
    const b = req.body || {};
    const cambios = {};
    if (b.rol !== undefined) {
      if (!ROLES_EMPLEADO.includes(b.rol)) throw new ErrorApi(400, 'Rol inválido.');
      cambios.rol = b.rol;
    }
    if (b.activo !== undefined) cambios.activo = !!b.activo;
    if (b.nombre !== undefined) {
      const nombre = texto(b.nombre, 100);
      if (!nombre) throw new ErrorApi(400, 'Escribe el nombre.');
      cambios.nombre = nombre;
    }
    const actualizada = await actualizarFila('empleados', fila.$id, cambios);
    await auditar(req.ctx, 'empleado_editado', `${fila.nombre}: ${JSON.stringify(cambios)}`);
    res.json({ empleado: aFila(actualizada) });
  })
);

router.delete(
  '/:id',
  ruta(async (req, res) => {
    const fila = await cargar(req);
    await eliminarFila('empleados', fila.$id);
    await auditar(req.ctx, 'empleado_eliminado', fila.nombre);
    res.json({ ok: true });
  })
);

// GET /api/erp/equipo/actividad — últimas acciones registradas.
router.get(
  '/actividad/lista',
  ruta(async (req, res) => {
    const filas = await listarFilas('auditoria', [q.equal('negocioId', req.ctx.negocioId), q.orderDesc('fecha')], 100);
    res.json({ actividad: filas.map((f) => ({ ...f, id: f.$id })) });
  })
);

// ------------------------------------- Canje de invitación (sin tienda aún)

// Pocos intentos fallidos por usuario para que no se adivinen códigos.
const fallos = new Map();
const MAX_FALLOS = 8;
const VENTANA_MS = 10 * 60 * 1000;

function registrarFallo(usuarioId) {
  const ahora = Date.now();
  const lista = (fallos.get(usuarioId) || []).filter((t) => ahora - t < VENTANA_MS);
  lista.push(ahora);
  fallos.set(usuarioId, lista);
}

const canjear = ruta(async (req, res) => {
  const usuario = req.usuario;
  const reciente = (fallos.get(usuario.id) || []).filter((t) => Date.now() - t < VENTANA_MS);
  if (reciente.length >= MAX_FALLOS) {
    throw new ErrorApi(429, 'Demasiados intentos. Espera unos minutos e intenta de nuevo.');
  }

  const codigo = String((req.body || {}).codigo || '').trim().toUpperCase().replace(/[\s-]/g, '');
  const filas = codigo ? await listarFilas('empleados', [q.equal('codigoInvitacion', codigo)], 1) : [];
  const invitacion = filas[0];

  if (!invitacion || invitacion.usuarioId || invitacion.activo === false) {
    registrarFallo(usuario.id);
    throw new ErrorApi(404, 'Código de invitación inválido o ya usado.');
  }

  await actualizarFila('empleados', invitacion.$id, { usuarioId: usuario.id, codigoInvitacion: '' });
  res.json({ negocioId: invitacion.negocioId, rol: invitacion.rol, nombre: invitacion.nombre });
});

module.exports = { router, canjear };
