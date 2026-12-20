import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Gastos del negocio (luz, alquiler, sueldos, transporte…). Los gastos del
/// día restan del efectivo esperado en la caja.
class GastosScreen extends ConsumerStatefulWidget {
  const GastosScreen({super.key});

  @override
  ConsumerState<GastosScreen> createState() => _GastosScreenState();
}

class _GastosScreenState extends ConsumerState<GastosScreen> {
  static const _categorias = ['Servicios', 'Alquiler', 'Sueldos', 'Transporte', 'Mantenimiento', 'Impuestos', 'Otros'];
  late Future<List<GastoErp>> _futuro = _cargar();

  Future<List<GastoErp>> _cargar() {
    final ahora = DateTime.now();
    return ErpApi.gastos(
      desde: DateTime(ahora.year, ahora.month, 1),
      hasta: ahora.add(const Duration(minutes: 5)),
    );
  }

  void _recargar() => setState(() => _futuro = _cargar());

  Future<void> _nuevo() async {
    final concepto = TextEditingController();
    final monto = TextEditingController();
    var categoria = _categorias.last;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Nuevo gasto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: concepto, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Concepto')),
                const SizedBox(height: 12),
                TextField(controller: monto, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Monto (Bs)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: categoria,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [for (final c in _categorias) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setD(() => categoria = v ?? categoria),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final m = double.tryParse(monto.text.trim().replaceAll(',', '.'));
    if (concepto.text.trim().isEmpty || m == null || m <= 0) {
      if (mounted) avisar(context, 'Escribe el concepto y un monto válido', error: true);
      return;
    }
    try {
      await ErpApi.crearGasto(concepto: concepto.text.trim(), monto: m, categoria: categoria);
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _eliminar(GastoErp g) async {
    final ok = await confirmar(context, titulo: 'Eliminar gasto', mensaje: '${g.concepto} · ${bs(g.monto)}', accion: 'Eliminar');
    if (!ok) return;
    try {
      await ErpApi.eliminarGasto(g.id);
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final puedeEliminar = ['admin', 'gerente'].contains(ref.watch(accesoProvider).value?.rol);
    return Scaffold(
      appBar: AppBar(title: const Text('Gastos del mes'), actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Gasto'),
      ),
      body: VistaAsincrona<List<GastoErp>>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, lista) {
          if (lista.isEmpty) {
            return const Center(child: Text('Sin gastos este mes', style: TextStyle(color: AppTheme.textLight)));
          }
          final total = lista.fold(0.0, (s, g) => s + g.monto);
          return Column(
            children: [
              Padding(padding: const EdgeInsets.all(12), child: DatoResumen(titulo: 'Total del mes', valor: bs(total), icono: Icons.receipt_long_outlined)),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final g = lista[i];
                    return ListTile(
                      title: Text(g.concepto, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${fechaHora(g.fecha)} · ${g.categoria}', style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(bs(g.monto), style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (puedeEliminar) IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _eliminar(g)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
