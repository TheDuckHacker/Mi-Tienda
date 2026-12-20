const express = require('express');
const { ID_VALIDO, listarFilas, crearFila, actualizarFila, obtenerFila, eliminarFila, q } = require('../appwrite');
const { ErrorApi, r2, ahoraISO, texto, limpiar, ruta, conBloqueo, auditar, rangoFechas } = require('./util');
const { cajaAbierta } = require('./stock');
const { exigir, puede } = require('./acceso');

const aFila = (f) => ({ ...f, id: f.$id });

// ---------------------------------------------------------------- Caja

const cajaRouter = express.Router();
cajaRouter.use(exigir('caja'));

// Resume los movimientos de una caja y calcula cuánto efectivo debería haber.
async function resumenCaja(negocioId, caja) {
  const porCaja = [q.equal('negocioId', negocioId), q.equal('cajaId', caja.$id)];
  const [ventas, pagos, gastos, compras] = await Promise.all([
    listarFilas('ventas', porCaja),
    listarFilas('pagos', porCaja),
    listarFilas('gastos', porCaja),
    listarFilas('compras', porCaja),
  ]);

  const r = { ventasEfectivo: 0, ventasQr: 0, ventasTarjeta: 0, ventasCredito: 0, cobrosDeudas: 0, gastos: 0, pagosProveedores: 0, comprasEfectivo: 0 };

  for (const v of ventas.filter((x) => x.estado === 'completada')) {
    if (v.metodoPago === 'efectivo') r.ventasEfectivo += Number(v.total) || 0;
    else if (v.metodoPago === 'qr') r.ventasQr += Number(v.total) || 0;
    else if (v.metodoPago === 'tarjeta') r.ventasTarjeta += Number(v.total) || 0;
    else if (v.metodoPago === 'credito') {
      r.ventasCredito += Number(v.total) || 0;
      r.ventasEfectivo += Number(v.pagado) || 0; // entrada inicial de una venta a crédito
    }
  }
  for (const p of pagos.filter((x) => x.metodo === 'efectivo')) {
    if (p.tipo === 'cliente') r.cobrosDeudas += Number(p.monto) || 0;
    else r.pagosProveedores += Number(p.monto) || 0;
  }
  r.gastos = gastos.reduce((s, g) => s + (Number(g.monto) || 0), 0);
  r.comprasEfectivo = compras.filter((c) => c.metodoPago !== 'transferencia').reduce((s, c) => s + (Number(c.pagado) || 0), 0);

  for (const k of Object.keys(r)) r[k] = r2(r[k]);
  r.montoInicial = r2(caja.montoInicial);
  r.esperadoEfectivo = r2(r.montoInicial + r.ventasEfectivo + r.cobrosDeudas - r.gastos - r.pagosProveedores - r.comprasEfectivo);
  return r;
}

// Tu caja (cada cajero tiene la suya).
cajaRouter.get(
  '/actual',
  ruta(async (req, res) => {
    const caja = await cajaAbierta(req.ctx.negocioId, req.ctx.usuario.id);
    if (!caja) return res.json({ caja: null, resumen: null });
    res.json({ caja: aFila(caja), resumen: await resumenCaja(req.ctx.negocioId, caja) });
  })
);

cajaRouter.post(
  '/abrir',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};
    const montoInicial = r2(Number(b.montoInicial ?? 0));
    if (!(montoInicial >= 0)) throw new ErrorApi(400, 'Monto inicial inválido.');

    const caja = await conBloqueo(ctx.negocioId, async () => {
      if (await cajaAbierta(ctx.negocioId, ctx.usuario.id)) throw new ErrorApi(409, 'Ya tienes una caja abierta.');

      let sucursal = null;
      if (b.sucursalId) {
        if (!ID_VALIDO.test(b.sucursalId)) throw new ErrorApi(400, 'Sucursal inválida.');
        sucursal = await obtenerFila('sucursales', b.sucursalId);
        if (!sucursal || sucursal.negocioId !== ctx.negocioId || sucursal.activa === false) {
          throw new ErrorApi(404, 'Esa sucursal no existe.');
        }
      }
      const nombre = texto(b.nombre, 60) || `Caja de ${(ctx.usuario.nombre || 'cajero').slice(0, 40)}`;

      return crearFila('cajas', limpiar({
        negocioId: ctx.negocioId,
        nombre,
        sucursalId: sucursal?.$id,
        sucursalNombre: sucursal?.nombre,
        estado: 'abierta',
        abiertaPor: ctx.usuario.id,
        abiertaPorNombre: (ctx.usuario.nombre || '').slice(0, 100),
        fechaApertura: ahoraISO(),
        montoInicial,
      }));
    });
    await auditar(ctx, 'caja_abierta', `${caja.nombre}${caja.sucursalNombre ? ` (${caja.sucursalNombre})` : ''}: monto inicial ${montoInicial}`);
    res.status(201).json({ caja: aFila(caja) });
  })
);

cajaRouter.post(
  '/cerrar',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};
    const montoContado = r2(Number(b.montoContado));
    if (!(montoContado >= 0)) throw new ErrorApi(400, 'Escribe el efectivo contado.');

    const cerrada = await conBloqueo(ctx.negocioId, async () => {
      let caja;
      if (b.cajaId) {
        // Cerrar la caja de otra persona: solo quien ve todas las ventas (dueño y gerente).
        if (!ID_VALIDO.test(b.cajaId)) throw new ErrorApi(400, 'Caja inválida.');
        caja = await obtenerFila('cajas', b.cajaId);
        if (!caja || caja.negocioId !== ctx.negocioId) throw new ErrorApi(404, 'Esa caja no existe.');
        if (caja.abiertaPor !== ctx.usuario.id && !puede(ctx.rol, 'ventas_todas')) {
          throw new ErrorApi(403, 'Solo el dueño o el gerente cierran la caja de otra persona.');
        }
        if (caja.estado !== 'abierta') throw new ErrorApi(409, 'Esa caja ya está cerrada.');
      } else {
        caja = await cajaAbierta(ctx.negocioId, ctx.usuario.id);
        if (!caja) throw new ErrorApi(409, 'No tienes una caja abierta.');
      }
      const resumen = await resumenCaja(ctx.negocioId, caja);
      return actualizarFila('cajas', caja.$id, {
        estado: 'cerrada',
        fechaCierre: ahoraISO(),
        cerradaPor: ctx.usuario.id,
        montoContado,
        montoEsperado: resumen.esperadoEfectivo,
        diferencia: r2(montoContado - resumen.esperadoEfectivo),
      });
    });
    await auditar(ctx, 'caja_cerrada', `Contado ${montoContado}, diferencia ${cerrada.diferencia}`);
    res.json({ caja: aFila(cerrada) });
  })
);

// Todas las cajas abiertas ahora, con su resumen (dueño y gerente).
cajaRouter.get(
  '/abiertas',
  ruta(async (req, res) => {
    if (!puede(req.ctx.rol, 'ventas_todas')) throw new ErrorApi(403, 'Tu rol no tiene permiso para esto.');
    const cajas = await listarFilas('cajas', [q.equal('negocioId', req.ctx.negocioId), q.equal('estado', 'abierta'), q.orderAsc('fechaApertura')], 100);
    const items = [];
    for (const caja of cajas) items.push({ caja: aFila(caja), resumen: await resumenCaja(req.ctx.negocioId, caja) });
    res.json({ cajas: items });
  })
);

// Historial: el dueño y el gerente ven todas; el cajero solo las suyas.
cajaRouter.get(
  '/historial',
  ruta(async (req, res) => {
    const consultas = [q.equal('negocioId', req.ctx.negocioId), q.orderDesc('fechaApertura')];
    if (!puede(req.ctx.rol, 'ventas_todas')) consultas.push(q.equal('abiertaPor', req.ctx.usuario.id));
    const filas = await listarFilas('cajas', consultas, 60);
    res.json({ cajas: filas.map(aFila) });
  })
);

// -------------------------------------------------------------- Gastos

const gastosRouter = express.Router();
gastosRouter.use(exigir('gastos'));

gastosRouter.get(
  '/',
  ruta(async (req, res) => {
    const { desde, hasta } = rangoFechas(req.query, 30);
    const filas = await listarFilas(
      'gastos',
      [q.equal('negocioId', req.ctx.negocioId), q.gte('fecha', desde), q.lte('fecha', hasta), q.orderDesc('fecha')],
      500
    );
    res.json({ gastos: filas.map(aFila) });
  })
);

gastosRouter.post(
  '/',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};
    const monto = r2(Number(b.monto));
    const concepto = texto(b.concepto, 200);
    if (!concepto) throw new ErrorApi(400, 'Escribe el concepto del gasto.');
    if (!(monto > 0)) throw new ErrorApi(400, 'El monto debe ser mayor a cero.');

    const caja = await cajaAbierta(ctx.negocioId, ctx.usuario.id);
    const fila = await crearFila(
      'gastos',
      limpiar({
        negocioId: ctx.negocioId,
        fecha: ahoraISO(),
        concepto,
        categoria: texto(b.categoria, 50) || 'General',
        monto,
        usuarioId: ctx.usuario.id,
        cajaId: caja?.$id,
      })
    );
    await auditar(ctx, 'gasto', `${concepto}: ${monto}`);
    res.status(201).json({ gasto: aFila(fila) });
  })
);

gastosRouter.delete(
  '/:id',
  ruta(async (req, res) => {
    if (req.ctx.rol !== 'admin' && req.ctx.rol !== 'gerente') {
      throw new ErrorApi(403, 'Tu rol no tiene permiso para esto.');
    }
    if (!ID_VALIDO.test(req.params.id)) throw new ErrorApi(400, 'Gasto inválido.');
    const gasto = await obtenerFila('gastos', req.params.id);
    if (!gasto || gasto.negocioId !== req.ctx.negocioId) throw new ErrorApi(404, 'El gasto no existe.');
    await eliminarFila('gastos', gasto.$id);
    await auditar(req.ctx, 'gasto_eliminado', `${gasto.concepto}: ${gasto.monto}`);
    res.json({ ok: true });
  })
);

module.exports = { cajaRouter, gastosRouter };
