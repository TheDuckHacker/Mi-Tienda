import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Equipo: el dueño invita empleados con un código de un solo uso, les asigna
/// un rol (gerente, cajero, almacén) y revisa qué hizo cada uno.
class EquipoScreen extends StatefulWidget {
  const EquipoScreen({super.key});

  @override
  State<EquipoScreen> createState() => _EquipoScreenState();
}

class _EquipoScreenState extends State<EquipoScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late Future<List<Empleado>> _empleados = ErpApi.empleados();
  late Future<List<Actividad>> _actividad = ErpApi.actividad();

  static const _roles = {
    'gerente': 'Gerente · casi todo menos el equipo',
    'cajero': 'Cajero · vende, cobra, caja y gastos',
    'almacen': 'Almacén · inventario, compras y proveedores',
  };

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _recargar() => setState(() {
    _empleados = ErpApi.empleados();
    _actividad = ErpApi.actividad();
  });

  Future<void> _invitar() async {
    final nombre = TextEditingController();
    var rol = 'cajero';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Invitar empleado'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nombre, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: rol,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: [for (final e in _roles.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setD(() => rol = v ?? rol),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear invitación')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (nombre.text.trim().length < 2) {
      if (mounted) avisar(context, 'Escribe el nombre del empleado', error: true);
      return;
    }
    try {
      final e = await ErpApi.invitarEmpleado(nombre.text.trim(), rol);
      _recargar();
      if (mounted) await _mostrarCodigo(e);
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _mostrarCodigo(Empleado e) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Invitación para ${e.nombre}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pídele que cree su cuenta, elija "Soy empleado" e ingrese este código (se usa una sola vez):', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            SelectableText(e.codigoInvitacion, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Clipboard.setData(ClipboardData(text: e.codigoInvitacion)).then((_) {
              if (ctx.mounted) avisar(ctx, 'Código copiado');
            }),
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copiar'),
          ),
          TextButton.icon(
            onPressed: () => Share.share('Tu código de invitación como ${nombreRol(e.rol).toLowerCase()} es: ${e.codigoInvitacion}\nCrea tu cuenta en la app, elige "Soy empleado" e ingrésalo.'),
            icon: const Icon(Icons.share_rounded),
            label: const Text('Compartir'),
          ),
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo')),
        ],
      ),
    );
  }

  Future<void> _cambiarRol(Empleado e) async {
    final nuevo = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Rol de ${e.nombre}'),
        children: [for (final r in _roles.entries) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, r.key), child: Text(r.value))],
      ),
    );
    if (nuevo == null || nuevo == e.rol) return;
    try {
      await ErpApi.editarEmpleado(e.id, rol: nuevo);
      _recargar();
    } catch (er) {
      if (mounted) avisar(context, mensajeDeError(er), error: true);
    }
  }

  Future<void> _alternar(Empleado e) async {
    try {
      await ErpApi.editarEmpleado(e.id, activo: !e.activo);
      _recargar();
    } catch (er) {
      if (mounted) avisar(context, mensajeDeError(er), error: true);
    }
  }

  Future<void> _quitar(Empleado e) async {
    final ok = await confirmar(
      context,
      titulo: 'Quitar a ${e.nombre}',
      mensaje: 'Perderá el acceso a la tienda. Su historial de ventas se conserva.',
      accion: 'Quitar',
    );
    if (!ok) return;
    try {
      await ErpApi.eliminarEmpleado(e.id);
      _recargar();
    } catch (er) {
      if (mounted) avisar(context, mensajeDeError(er), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipo'),
        actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))],
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Empleados'), Tab(text: 'Actividad')]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _invitar,
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Invitar'),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          VistaAsincrona<List<Empleado>>(
            futuro: _empleados,
            alReintentar: _recargar,
            construir: (context, lista) {
              if (lista.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Todavía no tienes empleados.\nInvita a alguien para que venda desde su propio teléfono.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textLight)),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 90),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final e = lista[i];
                  return ListTile(
                    title: Text(e.nombre, style: TextStyle(fontWeight: FontWeight.w700, color: e.activo ? null : AppTheme.textLight)),
                    subtitle: Text(
                      '${nombreRol(e.rol)}${e.pendiente ? ' · invitación pendiente' : ''}${e.activo ? '' : ' · desactivado'}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (a) {
                        switch (a) {
                          case 'codigo': _mostrarCodigo(e);
                          case 'rol': _cambiarRol(e);
                          case 'activo': _alternar(e);
                          case 'quitar': _quitar(e);
                        }
                      },
                      itemBuilder: (_) => [
                        if (e.pendiente) const PopupMenuItem(value: 'codigo', child: Text('Ver código')),
                        const PopupMenuItem(value: 'rol', child: Text('Cambiar rol')),
                        PopupMenuItem(value: 'activo', child: Text(e.activo ? 'Desactivar' : 'Activar')),
                        const PopupMenuItem(value: 'quitar', child: Text('Quitar')),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          VistaAsincrona<List<Actividad>>(
            futuro: _actividad,
            alReintentar: _recargar,
            construir: (context, lista) {
              if (lista.isEmpty) return const Center(child: Text('Sin actividad todavía', style: TextStyle(color: AppTheme.textLight)));
              return ListView.separated(
                itemCount: lista.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final a = lista[i];
                  return ListTile(
                    dense: true,
                    title: Text('${a.usuarioNombre.isEmpty ? 'Alguien' : a.usuarioNombre} · ${a.accion}'),
                    subtitle: Text('${fechaHora(a.fecha)}${a.detalle.isEmpty ? '' : ' · ${a.detalle}'}'),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
