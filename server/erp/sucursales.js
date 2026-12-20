const express = require('express');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, q } = require('../appwrite');
const { ErrorApi, ahoraISO, texto, limpiar, ruta, auditar } = require('./util');

const router = express.Router();
const aFila = (f) => ({ ...f, id: f.$id });
const LIMITE = 20;

const soloDueno = (req) => {
  if (req.ctx.rol !== 'admin') throw new ErrorApi(403, 'Solo el dueño gestiona las sucursales.');
};

// GET /api/erp/sucursales — cualquier miembro de la tienda (el cajero la elige al abrir caja).
router.get(
  '/',
  ruta(async (req, res) => {
    const filas = await listarFilas('sucursales', [q.equal('negocioId', req.ctx.negocioId), q.orderAsc('nombre')], 100);
    // Las desactivadas solo las ve el dueño (para reactivarlas).
    const visibles = req.ctx.rol === 'admin' ? filas : filas.filter((s) => s.activa !== false);
    res.json({ sucursales: visibles.map(aFila) });
  })
);

router.post(
  '/',
  ruta(async (req, res) => {
    soloDueno(req);
    const nombre = texto((req.body || {}).nombre, 80);
    if (!nombre) throw new ErrorApi(400, 'Escribe el nombre de la sucursal.');
    const existentes = await listarFilas('sucursales', [q.equal('negocioId', req.ctx.negocioId)], 100);
    if (existentes.length >= LIMITE) throw new ErrorApi(409, `Máximo ${LIMITE} sucursales.`);
    if (existentes.some((s) => s.nombre.toLowerCase() === nombre.toLowerCase())) {
      throw new ErrorApi(409, 'Ya tienes una sucursal con ese nombre.');
    }
    const fila = await crearFila(
      'sucursales',
      limpiar({
        negocioId: req.ctx.negocioId,
        nombre,
        direccion: texto((req.body || {}).direccion, 200),
        activa: true,
        fechaCreacion: ahoraISO(),
      })
    );
    await auditar(req.ctx, 'sucursal_creada', nombre);
    res.status(201).json({ sucursal: aFila(fila) });
  })
);

// PATCH /api/erp/sucursales/:id — { nombre?, direccion?, activa? }
router.patch(
  '/:id',
  ruta(async (req, res) => {
    soloDueno(req);
    if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Sucursal inválida.');
    const s = await obtenerFila('sucursales', req.params.id);
    if (!s || s.negocioId !== req.ctx.negocioId) throw new ErrorApi(404, 'La sucursal no existe.');
    const b = req.body || {};

    const cambios = {};
    if (b.nombre !== undefined) {
      cambios.nombre = texto(b.nombre, 80);
      if (!cambios.nombre) throw new ErrorApi(400, 'El nombre no puede quedar vacío.');
    }
    if (b.direccion !== undefined) cambios.direccion = texto(b.direccion, 200) || '';
    if (b.activa !== undefined) {
      if (typeof b.activa !== 'boolean') throw new ErrorApi(400, 'Valor inválido.');
      if (b.activa === false) {
        const abiertas = await listarFilas(
          'cajas',
          [q.equal('negocioId', req.ctx.negocioId), q.equal('estado', 'abierta'), q.equal('sucursalId', s.$id)],
          1
        );
        if (abiertas.length) throw new ErrorApi(409, 'Cierra las cajas abiertas de esta sucursal primero.');
      }
      cambios.activa = b.activa;
    }
    const fila = await actualizarFila('sucursales', s.$id, cambios);
    await auditar(req.ctx, 'sucursal_editada', `${fila.nombre}${b.activa === false ? ' (desactivada)' : ''}`);
    res.json({ sucursal: aFila(fila) });
  })
);

module.exports = router;
