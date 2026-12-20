import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';
import '../../provides/auth_provider.dart';
import '../../provides/productos_provider.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Historial de ventas con detalle, recibo para compartir y anulación.
class VentasScreen extends ConsumerStatefulWidget {
  const VentasScreen({super.key});

  @override
  ConsumerState<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends ConsumerState<VentasScreen> {
  static const _periodos = ['Hoy', '7 días', '30 días'];
  String _periodo = 'Hoy';
  late Future<List<VentaErp>> _futuro = _cargar();

  Future<List<VentaErp>> _cargar() {
    final ahora = DateTime.now();
    final inicioHoy = DateTime(ahora.year, ahora.month, ahora.day);
    final desde = switch (_periodo) {
      'Hoy' => inicioHoy,
      '7 días' => inicioHoy.subtract(const Duration(days: 6)),
      _ => inicioHoy.subtract(const Duration(days: 29)),
    };
    return ErpApi.ventas(desde: desde, hasta: ahora.add(const Duration(minutes: 5)));
  }

  void _recargar() => setState(() => _futuro = _cargar());

  Future<void> _detalle(VentaErp v, bool puedeAnular) async {
    final negocio = ref.read(authProvider)?.negocio?.nombre ?? 'Mi Tienda';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Venta #${v.numero}${v.anulada ? ' (ANULADA)' : ''}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text('${fechaHora(v.fecha)} · ${v.vendedorNombre}', style: const TextStyle(color: AppTheme.textLight)),
              if (v.clienteNombre.isNotEmpty) Text('Cliente: ${v.clienteNombre}'),
              const Divider(height: 24),
              for (final i in v.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text('${i.cantidad} × ${i.nombre}')),
                      Text(bs(i.subtotal)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              if (v.descuento > 0) Text('Descuento: -${bs(v.descuento)}'),
              Text('Total: ${bs(v.total)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Pago: ${nombreMetodo(v.metodoPago)}${v.saldo > 0 ? ' · Debe ${bs(v.saldo)}' : ''}'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Share.share(reciboTexto(v, negocio)),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Recibo'),
                    ),
                  ),
                  if (puedeAnular && !v.anulada) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.darkRed, foregroundColor: Colors.white),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _anular(v);
                        },
                        icon: const Icon(Icons.block_rounded),
                        label: const Text('Anular'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _anular(VentaErp v) async {
    final ok = await confirmar(
      context,
      titulo: 'Anular venta #${v.numero}',
      mensaje: 'Se devolverá el stock y se revertirá la deuda del cliente (si la hubo). No se puede deshacer.',
      accion: 'Anular',
    );
    if (!ok) return;
    try {
      await ErpApi.anularVenta(v.id);
      ref.invalidate(productosProvider);
      if (mounted) avisar(context, 'Venta anulada');
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rol = ref.watch(accesoProvider).value?.rol;
    final puedeAnular = rol == 'admin' || rol == 'gerente';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ventas'),
        actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))],
      ),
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
            child: VistaAsincrona<List<VentaErp>>(
              futuro: _futuro,
              alReintentar: _recargar,
              construir: (context, ventas) {
                if (ventas.isEmpty) {
                  return const Center(child: Text('Sin ventas en este período', style: TextStyle(color: AppTheme.textLight)));
                }
                final total = ventas.where((v) => !v.anulada).fold(0.0, (s, v) => s + v.total);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${ventas.where((v) => !v.anulada).length} ventas'),
                          Text(bs(total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: ventas.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final v = ventas[i];
                          return ListTile(
                            onTap: () => _detalle(v, puedeAnular),
                            title: Text(
                              '#${v.numero} · ${bs(v.total)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: v.anulada ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Text(
                              '${fechaHora(v.fecha)} · ${nombreMetodo(v.metodoPago)}'
                              '${v.origen == 'pedido' ? ' · pedido online' : ''}'
                              '${v.vendedorNombre.isEmpty ? '' : ' · ${v.vendedorNombre}'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: v.anulada
                                ? const Chip(label: Text('Anulada'), visualDensity: VisualDensity.compact)
                                : v.saldo > 0
                                ? Text('Debe ${bs(v.saldo)}', style: const TextStyle(color: AppTheme.darkRed, fontSize: 12))
                                : null,
                          );
                        },
                      ),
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
