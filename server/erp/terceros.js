const express = require('express');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, eliminarFila, q } = require('../appwrite');
const { ErrorApi, r2, ahoraISO, texto, limpiar, ruta, conBloqueo, auditar } = require('./util');
const { cajaAbierta } = require('./stock');
const { exigir } = require('./acceso');

const METODOS_PAGO = ['efectivo', 'qr', 'transferencia', 'tarjeta'];

const aFila = (f) => ({ ...f, id: f.$id });

// Rutas comunes de clientes y proveedores: listado, alta, edición, baja y
// cobro/pago de deudas. `tipo` es 'cliente' o 'proveedor'.
function crearRutasTerceros(tabla, modulo, tipo) {
  const router = express.Router();
  router.use(exigir(modulo));

  router.get(
    '/',
    ruta(async (req, res) => {
      const filas = await listarFilas(tabla, [q.equal('negocioId', req.ctx.negocioId), q.orderAsc('nombre')], 2000);
      res.json({ items: filas.map(aFila) });
    })
  );

  router.post(
    '/',
    ruta(async (req, res) => {
      const b = req.body || {};
      const nombre = texto(b.nombre, 100);
      if (!nombre) throw new ErrorApi(400, 'Escribe el nombre.');
      const fila = await crearFila(
        tabla,
        limpiar({
          negocioId: req.ctx.negocioId,
          nombre,
          telefono: texto(b.telefono, 30),
          direccion: texto(b.direccion, 200),
          saldo: 0,
          fechaCreacion: ahoraISO(),
        })
      );
      res.status(201).json({ item: aFila(fila) });
    })
  );

  const cargar = async (req) => {
    if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Identificador inválido.');
    const fila = await obtenerFila(tabla, req.params.id);
    if (!fila || fila.negocioId !== req.ctx.negocioId) throw new ErrorApi(404, 'No existe.');
    return fila;
  };

  router.patch(
    '/:id',
    ruta(async (req, res) => {
      const fila = await cargar(req);
      const b = req.body || {};
      const nombre = b.nombre !== undefined ? texto(b.nombre, 100) : fila.nombre;
      if (!nombre) throw new ErrorApi(400, 'Escribe el nombre.');
      const actualizada = await actualizarFila(tabla, fila.$id, {
        nombre,
        telefono: texto(b.telefono, 30) || '',
        direccion: texto(b.direccion, 200) || '',
      });
      res.json({ item: aFila(actualizada) });
    })
  );

  router.delete(
    '/:id',
    ruta(async (req, res) => {
      if (req.ctx.rol !== 'admin' && req.ctx.rol !== 'gerente') {
        throw new ErrorApi(403, 'Tu rol no tiene permiso para esto.');
      }
      const fila = await cargar(req);
      if (Math.abs(Number(fila.saldo) || 0) > 0.009) {
        throw new ErrorApi(409, 'No se puede eliminar: tiene una deuda pendiente.');
      }
      await eliminarFila(tabla, fila.$id);
      await auditar(req.ctx, `${tipo}_eliminado`, fila.nombre);
      res.json({ ok: true });
    })
  );

  // Cobro de deuda de un cliente / pago a un proveedor.
  router.post(
    '/:id/pago',
    ruta(async (req, res) => {
      const ctx = req.ctx;
      const b = req.body || {};
      const monto = r2(Number(b.monto));
      if (!(monto > 0)) throw new ErrorApi(400, 'Escribe un monto mayor a cero.');
      const metodo = METODOS_PAGO.includes(b.metodo) ? b.metodo : 'efectivo';

      const resultado = await conBloqueo(ctx.negocioId, async () => {
        const fila = await cargar(req);
        const saldo = Number(fila.saldo) || 0;
        if (monto > saldo + 0.009) {
          throw new ErrorApi(400, `El monto supera la deuda actual (${r2(saldo)}).`);
        }
        const caja = metodo === 'efectivo' ? await cajaAbierta(ctx.negocioId, ctx.usuario.id) : null;

        const pago = await crearFila(
          'pagos',
          limpiar({
            negocioId: ctx.negocioId,
            tipo,
            entidadId: fila.$id,
            entidadNombre: fila.nombre,
            monto,
            metodo,
            fecha: ahoraISO(),
            usuarioId: ctx.usuario.id,
            cajaId: caja?.$id,
            nota: texto(b.nota, 200),
          })
        );
        const actualizada = await actualizarFila(tabla, fila.$id, { saldo: r2(Math.max(0, saldo - monto)) });
        return { pago, actualizada };
      });

      await auditar(ctx, `${tipo}_pago`, `${resultado.actualizada.nombre}: ${monto} (${metodo})`);
      res.json({ item: aFila(resultado.actualizada), pago: aFila(resultado.pago) });
    })
  );

  router.get(
    '/:id/pagos',
    ruta(async (req, res) => {
      const fila = await cargar(req);
      const pagos = await listarFilas('pagos', [q.equal('negocioId', req.ctx.negocioId), q.equal('entidadId', fila.$id), q.orderDesc('fecha')], 100);
      res.json({ pagos: pagos.map(aFila) });
    })
  );

  return router;
}

module.exports = {
  clientes: crearRutasTerceros('clientes', 'clientes', 'cliente'),
  proveedores: crearRutasTerceros('proveedores', 'proveedores', 'proveedor'),
};
