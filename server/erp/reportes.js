const express = require('express');
const { listarFilas, q } = require('../appwrite');
const { r2, ruta, rangoFechas } = require('./util');
const { exigir } = require('./acceso');
const { aVenta } = require('./ventas');
const { costosDelNegocio, lotesActivos, diasHasta } = require('./stock');

const router = express.Router();
router.use(exigir('reportes'));

// GET /api/erp/reportes/resumen?desde&hasta
// Ventas, utilidad, gastos, productos más vendidos, deudas e inventario.
router.get(
  '/resumen',
  ruta(async (req, res) => {
    const negocioId = req.ctx.negocioId;
    const { desde, hasta } = rangoFechas(req.query, 30);
    const enRango = [q.equal('negocioId', negocioId), q.gte('fecha', desde), q.lte('fecha', hasta)];

    const [ventasTodas, gastos, compras, productos, clientes, proveedores, costos] = await Promise.all([
      listarFilas('ventas', enRango),
      listarFilas('gastos', enRango),
      listarFilas('compras', enRango),
      listarFilas('productos', [q.equal('negocioId', negocioId)]),
      listarFilas('clientes', [q.equal('negocioId', negocioId)]),
      listarFilas('proveedores', [q.equal('negocioId', negocioId)]),
      costosDelNegocio(negocioId),
    ]);

    const ventas = ventasTodas.filter((v) => v.estado === 'completada').map(aVenta);
    const anuladas = ventasTodas.length - ventas.length;

    const porMetodo = {};
    const porVendedor = {};
    const porSucursal = {};
    const nombresSucursal = Object.fromEntries((await listarFilas('sucursales', [q.equal('negocioId', negocioId)], 100)).map((s) => [s.$id, s.nombre]));
    const porDia = {};
    const porProducto = {};
    let totalVentas = 0;
    let costoVentas = 0;
    let descuentos = 0;

    for (const v of ventas) {
      const total = Number(v.total) || 0;
      totalVentas += total;
      costoVentas += Number(v.costoTotal) || 0;
      descuentos += Number(v.descuento) || 0;

      porMetodo[v.metodoPago] = r2((porMetodo[v.metodoPago] || 0) + total);

      const vendedor = v.vendedorNombre || 'Sin nombre';
      const pv = (porVendedor[vendedor] ||= { nombre: vendedor, ventas: 0, total: 0 });
      pv.ventas += 1;
      pv.total = r2(pv.total + total);

      const sucId = v.sucursalId || '-';
      const ps = (porSucursal[sucId] ||= { id: sucId, nombre: nombresSucursal[sucId] || 'Sin sucursal', ventas: 0, total: 0 });
      ps.ventas += 1;
      ps.total = r2(ps.total + total);

      const dia = String(v.fecha).slice(0, 10);
      porDia[dia] = r2((porDia[dia] || 0) + total);

      for (const it of v.items) {
        const pp = (porProducto[it.productoId] ||= { productoId: it.productoId, nombre: it.nombre, cantidad: 0, total: 0, utilidad: 0 });
        pp.cantidad += it.cantidad;
        pp.total = r2(pp.total + (Number(it.subtotal) || 0));
        pp.utilidad = r2(pp.utilidad + (Number(it.subtotal) || 0) - (Number(it.costo) || 0) * it.cantidad);
      }
    }

    const totalGastos = gastos.reduce((s, g) => s + (Number(g.monto) || 0), 0);
    const totalCompras = compras.reduce((s, c) => s + (Number(c.total) || 0), 0);
    const utilidadBruta = totalVentas - costoVentas;

    const stockBajo = productos
      .filter((p) => Number(p.stockMinimo) > 0 && (Number(p.stock) || 0) <= Number(p.stockMinimo))
      .sort((a, b) => (Number(a.stock) || 0) - (Number(b.stock) || 0))
      .slice(0, 30)
      .map((p) => ({ id: p.$id, nombre: p.nombre, stock: Number(p.stock) || 0, stockMinimo: Number(p.stockMinimo) || 0 }));

    // Lotes que ya vencieron o vencen en los próximos 30 días (solo si tienen unidades).
    const porVencer = (await lotesActivos(negocioId))
      .map((l) => ({ id: l.$id, productoId: l.productoId, nombre: l.productoNombre, codigo: l.codigo, vencimiento: l.vencimiento, cantidad: Number(l.cantidad) || 0, dias: diasHasta(l.vencimiento) }))
      .filter((l) => l.dias <= 30)
      .slice(0, 30);

    res.json({
      desde,
      hasta,
      porVencer,
      ventas: {
        cantidad: ventas.length,
        anuladas,
        total: r2(totalVentas),
        ticketPromedio: ventas.length ? r2(totalVentas / ventas.length) : 0,
        descuentos: r2(descuentos),
        porMetodo,
        porDia: Object.entries(porDia).sort().map(([dia, total]) => ({ dia, total })),
        porVendedor: Object.values(porVendedor).sort((a, b) => b.total - a.total),
        porSucursal: Object.values(porSucursal).sort((a, b) => b.total - a.total),
      },
      utilidadBruta: r2(utilidadBruta),
      margenBruto: totalVentas > 0 ? r2((utilidadBruta / totalVentas) * 100) : 0,
      gastos: r2(totalGastos),
      compras: r2(totalCompras),
      utilidadNeta: r2(utilidadBruta - totalGastos),
      topProductos: Object.values(porProducto).sort((a, b) => b.total - a.total).slice(0, 10),
      inventario: {
        productos: productos.length,
        valorAlCosto: r2(productos.reduce((s, p) => s + Math.max(Number(p.stock) || 0, 0) * (costos[p.$id] || 0), 0)),
        valorAlPrecio: r2(productos.reduce((s, p) => s + Math.max(Number(p.stock) || 0, 0) * (Number(p.precio) || 0), 0)),
        stockBajo,
      },
      porCobrar: r2(clientes.reduce((s, c) => s + (Number(c.saldo) || 0), 0)),
      porPagar: r2(proveedores.reduce((s, p) => s + (Number(p.saldo) || 0), 0)),
    });
  })
);

module.exports = router;
