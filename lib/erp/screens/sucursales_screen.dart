import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Sucursales del negocio. El inventario es uno solo para todas; cada caja
/// que se abre queda asignada a una sucursal para los reportes.
class SucursalesScreen extends StatefulWidget {
  final bool puedeEditar;
  const SucursalesScreen({super.key, required this.puedeEditar});

  @override
  State<SucursalesScreen> createState() => _SucursalesScreenState();
}

class _SucursalesScreenState extends State<SucursalesScreen> {
  late Future<List<Sucursal>> _futuro = ErpApi.sucursales();

  void _recargar() => setState(() => _futuro = ErpApi.sucursales());

  Future<void> _nueva() async {
    final nombre = TextEditingController();
    final direccion = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nueva sucursal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nombre, autofocus: true, decoration: const InputDecoration(labelText: 'Nombre (ej. Centro)')),
            const SizedBox(height: 12),
            TextField(controller: direccion, decoration: const InputDecoration(labelText: 'Dirección (opcional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
        ],
      ),
    );
    if (ok != true || nombre.text.trim().isEmpty) return;
    try {
      await ErpApi.crearSucursal(nombre.text.trim(), direccion.text.trim());
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _activar(Sucursal s, bool activa) async {
    try {
      await ErpApi.editarSucursal(s.id, activa: activa);
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sucursales')),
      floatingActionButton: widget.puedeEditar
          ? FloatingActionButton.extended(onPressed: _nueva, icon: const Icon(Icons.add_business_rounded), label: const Text('Nueva'))
          : null,
      body: VistaAsincrona<List<Sucursal>>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, lista) {
          if (lista.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aún no hay sucursales.\nCon una sola tienda no necesitas crearlas: úsalas cuando abras otro local.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textLight),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = lista[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.storefront_rounded),
                  title: Text(s.nombre, style: TextStyle(fontWeight: FontWeight.w600, color: s.activa ? null : AppTheme.textLight)),
                  subtitle: Text(s.direccion.isEmpty ? (s.activa ? 'Activa' : 'Desactivada') : '${s.direccion}${s.activa ? '' : ' · Desactivada'}'),
                  trailing: widget.puedeEditar ? Switch(value: s.activa, onChanged: (v) => _activar(s, v)) : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
