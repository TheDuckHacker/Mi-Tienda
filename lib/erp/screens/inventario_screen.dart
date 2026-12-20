import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/models/producto.dart';
import '../../config/theme.dart';
import '../../presentacion/screens/admin/admin_products_screen.dart';
import '../../provides/productos_provider.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';
import 'lotes_screen.dart';

/// Inventario: stock actual, alertas de stock mínimo, valor del inventario,
/// ajustes por conteo físico y kardex (historial de movimientos).
class InventarioScreen extends ConsumerStatefulWidget {
  const InventarioScreen({super.key});

  @override
  ConsumerState<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends ConsumerState<InventarioScreen> {
  final _buscarCtrl = TextEditingController();
  String _filtro = 'Todos';

  // Los costos son privados y llegan aparte del producto. null = aún no cargan.
  Map<String, double>? _costos;

  @override
  void initState() {
    super.initState();
    _cargarCostos();
  }

  Future<void> _cargarCostos() async {
    try {
      final c = await ErpApi.costos();
      if (mounted) setState(() => _costos = c);
    } catch (_) {
      // Sin conexión: se muestran como "—" hasta que se pueda cargar.
    }
  }

  String _textoCosto(String productoId) {
    final c = _costos;
    return c == null ? '—' : bs(c[productoId] ?? 0);
  }

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  Future<void> _ajustar(Producto p) async {
    final stockCtrl = TextEditingController(text: p.stock.toString());
    final notaCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ajustar stock: ${p.nombre}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: stockCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stock contado'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notaCtrl,
              decoration: const InputDecoration(labelText: 'Motivo (merma, conteo…)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok != true) return;

    final nuevo = int.tryParse(stockCtrl.text.trim());
    if (nuevo == null) {
      if (mounted) avisar(context, 'Escribe un número entero', error: true);
      return;
    }
    try {
      await ErpApi.ajustarStock(p.id, nuevo, nota: notaCtrl.text.trim().isEmpty ? null : notaCtrl.text.trim());
      ref.invalidate(productosProvider);
      if (mounted) avisar(context, 'Stock actualizado');
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _movimientos(Producto p) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            Text('Movimientos: ${p.nombre}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<MovimientoStock>>(
                future: ErpApi.movimientos(productoId: p.id),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) return Center(child: Text(mensajeDeError(snap.error!)));
                  final lista = snap.data!;
                  if (lista.isEmpty) return const Center(child: Text('Sin movimientos todavía'));
                  return ListView.separated(
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final m = lista[i];
                      final entra = m.cantidad > 0;
                      return ListTile(
                        dense: true,
                        leading: Icon(entra ? Icons.south_west_rounded : Icons.north_east_rounded, color: entra ? AppTheme.greenSuccess : AppTheme.darkRed),
                        title: Text('${_tipo(m.tipo)}: ${entra ? '+' : ''}${m.cantidad.toStringAsFixed(0)}  →  ${m.stockResultante.toStringAsFixed(0)}'),
                        subtitle: Text('${fechaHora(m.fecha)}${m.nota.isEmpty ? '' : ' · ${m.nota}'}'),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _tipo(String t) => switch (t) {
    'venta' => 'Venta',
    'compra' => 'Compra',
    'ajuste' => 'Ajuste',
    'anulacion' => 'Anulación',
    _ => t,
  };

  @override
  Widget build(BuildContext context) {
    final productosAsync = ref.watch(productosProvider);
    final rol = ref.watch(accesoProvider).value?.rol;
    final texto = _buscarCtrl.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          IconButton(
            tooltip: 'Vencimientos',
            icon: const Icon(Icons.event_busy_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LotesScreen())),
          ),
          if (rol == 'admin')
            IconButton(
              tooltip: 'Editar catálogo',
              icon: const Icon(Icons.edit_note_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductsScreen())).then((_) => _cargarCostos()),
            ),
        ],
      ),
      body: productosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(mensajeDeError(e))),
        data: (productos) {
          final costos = _costos;
          final valorCosto = costos == null
              ? null
              : productos.fold(0.0, (s, p) => s + (p.stock > 0 ? p.stock : 0) * (costos[p.id] ?? 0));
          final valorPrecio = productos.fold(0.0, (s, p) => s + (p.stock > 0 ? p.stock : 0) * p.precio);
          final bajos = productos.where((p) => p.stockBajo).length;
          final agotados = productos.where((p) => p.stock <= 0).length;

          final lista = productos.where((p) {
            if (texto.isNotEmpty && !p.nombre.toLowerCase().contains(texto) && p.codigoBarras != texto) return false;
            return switch (_filtro) {
              'Stock bajo' => p.stockBajo,
              'Agotados' => p.stock <= 0,
              _ => true,
            };
          }).toList()..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: [
                    Expanded(child: DatoResumen(titulo: 'Valor al costo', valor: valorCosto == null ? '—' : bs(valorCosto), icono: Icons.inventory_2_outlined)),
                    const SizedBox(width: 8),
                    Expanded(child: DatoResumen(titulo: 'Valor de venta', valor: bs(valorPrecio), icono: Icons.sell_outlined)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  controller: _buscarCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: 'Buscar producto o código', prefixIcon: Icon(Icons.search_rounded)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final f in ['Todos', 'Stock bajo', 'Agotados'])
                      ChoiceChip(
                        label: Text(switch (f) {
                          'Stock bajo' => 'Stock bajo ($bajos)',
                          'Agotados' => 'Agotados ($agotados)',
                          _ => 'Todos (${productos.length})',
                        }),
                        selected: _filtro == f,
                        onSelected: (_) => setState(() => _filtro = f),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: lista.isEmpty
                    ? const Center(child: Text('Sin productos', style: TextStyle(color: AppTheme.textLight)))
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final p = lista[i];
                          final alerta = p.stock <= 0 || p.stockBajo;
                          return ListTile(
                            onTap: () => _ajustar(p),
                            onLongPress: () => _movimientos(p),
                            title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              'Costo ${_textoCosto(p.id)} · Precio ${bs(p.precio)}'
                              '${p.stockMinimo > 0 ? ' · Mín ${p.stockMinimo}' : ''}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${p.stock}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: alerta ? AppTheme.darkRed : AppTheme.textDark,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Movimientos',
                                  icon: const Icon(Icons.history_rounded),
                                  onPressed: () => _movimientos(p),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Toca un producto para ajustar su stock', style: TextStyle(fontSize: 12, color: AppTheme.textLight)),
              ),
            ],
          );
        },
      ),
    );
  }
}
