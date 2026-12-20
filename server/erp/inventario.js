const express = require('express');
const { ID_VALIDO, listarFilas, obtenerFila, q } = require('../appwrite');
const { ErrorApi, texto, ruta, conBloqueo, auditar } = require('./util');
const { productoDelNegocio, moverStock, costosDelNegocio, fijarCosto } = require('./stock');
const { exigir } = require('./acceso');

const router = express.Router();
router.use(exigir('inventario'));

// POST /api/erp/inventario/ajuste — corrige el stock (conteo físico, merma, etc.).
// Se manda `nuevoStock` (lo contado) y el servidor calcula la diferencia.
router.post(
  '/ajuste',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};
    const nuevoStock = Number(b.nuevoStock);
    if (!ID_VALIDO.test(b.productoId || '') || !Number.isInteger(nuevoStock) || nuevoStock < -1000000 || nuevoStock > 100000000) {
      throw new ErrorApi(400, 'Producto o cantidad inválidos.');
    }
    const nota = texto(b.nota, 200);

    const resultado = await conBloqueo(ctx.negocioId, async () => {
      const producto = await productoDelNegocio(ctx.negocioId, b.productoId);
      const anterior = Number(producto.stock) || 0;
      const delta = nuevoStock - anterior;
      if (delta === 0) return { anterior, nuevoStock };
      await moverStock(ctx, producto, delta, 'ajuste', undefined, nota);
      return { anterior, nuevoStock, nombre: producto.nombre };
    });

    if (resultado.nombre) {
      await auditar(ctx, 'ajuste_stock', `${resultado.nombre}: ${resultado.anterior} → ${resultado.nuevoStock}${nota ? ` (${nota})` : ''}`);
    }
    res.json({ stock: resultado.nuevoStock });
  })
);

// GET /api/erp/inventario/costos — costo de cada producto ({ productoId: costo }).
// Solo roles con acceso a inventario: el cajero y los clientes nunca lo ven.
router.get(
  '/costos',
  ruta(async (req, res) => {
    res.json({ costos: await costosDelNegocio(req.ctx.negocioId) });
  })
);

// PUT /api/erp/inventario/costo — fija el costo de un producto { productoId, costo }.
router.put(
  '/costo',
  ruta(async (req, res) => {
    const ctx = req.ctx;
    const b = req.body || {};
    const costo = Number(b.costo);
    if (!ID_VALIDO.test(b.productoId || '') || !Number.isFinite(costo) || costo < 0 || costo > 100000000) {
      throw new ErrorApi(400, 'Producto o costo inválidos.');
    }
    const producto = await productoDelNegocio(ctx.negocioId, b.productoId);
    await fijarCosto(ctx.negocioId, producto.$id, Math.round(costo * 100) / 100);
    await auditar(ctx, 'costo', `${producto.nombre}: costo ${costo}`);
    res.json({ ok: true });
  })
);

// GET /api/erp/inventario/movimientos?productoId&limit — kardex.
router.get(
  '/movimientos',
  ruta(async (req, res) => {
    const consultas = [q.equal('negocioId', req.ctx.negocioId), q.orderDesc('fecha')];
    if (req.query.productoId) {
      if (!ID_VALIDO.test(req.query.productoId)) throw new ErrorApi(400, 'Producto inválido.');
      consultas.push(q.equal('productoId', req.query.productoId));
    }
    const filas = await listarFilas('movimientos', consultas, Math.min(Number(req.query.limit) || 100, 500));
    res.json({ movimientos: filas.map((f) => ({ ...f, id: f.$id })) });
  })
);

module.exports = router;
