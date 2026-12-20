import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Reportes: ventas, utilidad real (con costos), gastos, inventario y
/// deudas. Se puede exportar como CSV para abrir en Excel.
class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  static const _periodos = ['Hoy', '7 días', '30 días', 'Este mes'];
  String _periodo = '7 días';
  late Future<ResumenReporte> _futuro = _cargar();

  (DateTime, DateTime) _rango() {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final desde = switch (_periodo) {
      'Hoy' => hoy,
      '7 días' => hoy.subtract(const Duration(days: 6)),
      '30 días' => hoy.subtract(const Duration(days: 29)),
      _ => DateTime(ahora.year, ahora.month, 1),
    };
    return (desde, ahora.add(const Duration(minutes: 5)));
  }

  Future<ResumenReporte> _cargar() {
    final (d, h) = _rango();
    return ErpApi.resumen(d, h);
  }

  void _recargar() => setState(() => _futuro = _cargar());

  String _csv(ResumenReporte r) {
    String fila(List<Object> c) => c.map((e) => '"${e.toString().replaceAll('"', '""')}"').join(',');
    final b = StringBuffer()
      ..writeln(fila(['Reporte', _periodo]))
      ..writeln(fila(['Ventas', r.totalVentas.toStringAsFixed(2)]))
      ..writeln(fila(['Cantidad de ventas', r.cantidadVentas]))
      ..writeln(fila(['Utilidad bruta', r.utilidadBruta.toStringAsFixed(2)]))
      ..writeln(fila(['Gastos', r.gastos.toStringAsFixed(2)]))
      ..writeln(fila(['Compras', r.compras.toStringAsFixed(2)]))
      ..writeln(fila(['Utilidad neta', r.utilidadNeta.toStringAsFixed(2)]))
      ..writeln()
      ..writeln(fila(['Producto', 'Cantidad', 'Ventas', 'Utilidad']));
    for (final p in r.topProductos) {
      b.writeln(fila([p.nombre, p.cantidad, p.total.toStringAsFixed(2), p.utilidad.toStringAsFixed(2)]));
    }
    b
      ..writeln()
      ..writeln(fila(['Día', 'Ventas']));
    for (final d in r.porDia) {
      b.writeln(fila([d.key, d.value.toStringAsFixed(2)]));
    }
    return b.toString();
  }

  Widget _fila(String t, String v, {Color? color, bool fuerte = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(t, style: TextStyle(fontWeight: fuerte ? FontWeight.w800 : null))),
        Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: fuerte ? 17 : null)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes'), actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final p in _periodos)
                  ChoiceChip(
                    label: Text(p),
                    selected: _periodo == p,
                    onSelected: (_) {
                      _periodo = p;
                      _recargar();
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: VistaAsincrona<ResumenReporte>(
              futuro: _futuro,
              alReintentar: _recargar,
              construir: (context, r) {
                final maxDia = r.porDia.fold(0.0, (m, e) => e.value > m ? e.value : m);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.2,
                      children: [
                        DatoResumen(titulo: 'Ventas', valor: bs(r.totalVentas), icono: Icons.point_of_sale_rounded),
                        DatoResumen(titulo: 'Utilidad neta', valor: bs(r.utilidadNeta), color: r.utilidadNeta < 0 ? AppTheme.darkRed : AppTheme.greenSuccess, icono: Icons.trending_up_rounded),
                        DatoResumen(titulo: 'Nº de ventas', valor: '${r.cantidadVentas}', icono: Icons.receipt_long_outlined),
                        DatoResumen(titulo: 'Ticket promedio', valor: bs(r.ticketPromedio), icono: Icons.shopping_basket_outlined),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SeccionErp(
                      titulo: 'Resultado del período',
                      hijo: Column(
                        children: [
                          _fila('Ventas', bs(r.totalVentas)),
                          _fila('Utilidad bruta (ventas − costo)', bs(r.utilidadBruta)),
                          _fila('Margen bruto', '${r.margenBruto.toStringAsFixed(1)} %'),
                          _fila('Gastos', '- ${bs(r.gastos)}'),
                          const Divider(),
                          _fila('Utilidad neta', bs(r.utilidadNeta), fuerte: true, color: r.utilidadNeta < 0 ? AppTheme.darkRed : AppTheme.greenSuccess),
                          const SizedBox(height: 4),
                          Text('Compras en el período: ${bs(r.compras)} (no se restan: ya están en el costo de lo vendido)', style: const TextStyle(fontSize: 12, color: AppTheme.textLight)),
                          if (r.totalVentas > 0 && r.utilidadBruta == 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text('Tip: carga el costo de tus productos para ver la utilidad real.', style: TextStyle(fontSize: 12, color: AppTheme.darkRed)),
                            ),
                        ],
                      ),
                    ),
                    if (r.porDia.isNotEmpty)
                      SeccionErp(
                        titulo: 'Ventas por día',
                        hijo: Column(
                          children: [
                            for (final d in r.porDia)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    SizedBox(width: 78, child: Text(d.key, style: const TextStyle(fontSize: 12))),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: maxDia == 0 ? 0 : d.value / maxDia,
                                          minHeight: 10,
                                          backgroundColor: AppTheme.borderColor,
                                          color: AppTheme.primaryRed,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(bs(d.value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (r.porMetodo.isNotEmpty)
                      SeccionErp(
                        titulo: 'Por forma de pago',
                        hijo: Column(children: [for (final e in r.porMetodo.entries) _fila(nombreMetodo(e.key), bs(e.value))]),
                      ),
                    if (r.porSucursal.length > 1 || (r.porSucursal.length == 1 && r.porSucursal.first.key != 'Sin sucursal'))
                      SeccionErp(
                        titulo: 'Ventas por sucursal',
                        hijo: Column(children: [for (final e in r.porSucursal) _fila(e.key, bs(e.value))]),
                      ),
                    if (r.porVendedor.isNotEmpty)
                      SeccionErp(
                        titulo: 'Por vendedor',
                        hijo: Column(children: [for (final e in r.porVendedor) _fila(e.key.isEmpty ? 'Sin nombre' : e.key, bs(e.value))]),
                      ),
                    if (r.topProductos.isNotEmpty)
                      SeccionErp(
                        titulo: 'Más vendidos',
                        hijo: Column(
                          children: [
                            for (final p in r.topProductos)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Expanded(child: Text('${p.cantidad} × ${p.nombre}', overflow: TextOverflow.ellipsis)),
                                    Text(bs(p.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 8),
                                    Text('+${bs(p.utilidad)}', style: const TextStyle(fontSize: 12, color: AppTheme.greenSuccess)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    SeccionErp(
                      titulo: 'Inventario y deudas',
                      hijo: Column(
                        children: [
                          _fila('Productos', '${r.productos}'),
                          _fila('Valor al costo', bs(r.valorInventarioCosto)),
                          _fila('Valor de venta', bs(r.valorInventarioPrecio)),
                          _fila('Clientes te deben', bs(r.porCobrar), color: r.porCobrar > 0 ? AppTheme.darkRed : null),
                          _fila('Debes a proveedores', bs(r.porPagar), color: r.porPagar > 0 ? AppTheme.darkRed : null),
                        ],
                      ),
                    ),
                    if (r.porVencer.isNotEmpty)
                      SeccionErp(
                        titulo: 'Por vencer',
                        hijo: Column(
                          children: [
                            for (final l in r.porVencer)
                              _fila('${l.producto} (${l.cantidad})', l.textoDias, color: l.dias <= 7 ? AppTheme.darkRed : null),
                          ],
                        ),
                      ),
                    if (r.stockBajo.isNotEmpty)
                      SeccionErp(
                        titulo: 'Por reponer',
                        hijo: Column(
                          children: [for (final p in r.stockBajo) _fila(p.nombre, '${p.stock} (mín ${p.minimo})', color: AppTheme.darkRed)],
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => Share.share(_csv(r), subject: 'Reporte $_periodo'),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Exportar (CSV para Excel)'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
