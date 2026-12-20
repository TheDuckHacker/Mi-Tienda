import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';
import '../../provides/auth_provider.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Clientes (fiados: lo que nos deben) o proveedores (lo que les debemos).
/// Es la misma pantalla con textos distintos según el tipo.
class TercerosScreen extends ConsumerStatefulWidget {
  final bool esCliente;
  const TercerosScreen({super.key, required this.esCliente});

  @override
  ConsumerState<TercerosScreen> createState() => _TercerosScreenState();
}

class _TercerosScreenState extends ConsumerState<TercerosScreen> {
  final _buscarCtrl = TextEditingController();
  late Future<List<Tercero>> _futuro = ErpApi.terceros(_ruta);

  String get _ruta => widget.esCliente ? 'clientes' : 'proveedores';
  String get _titulo => widget.esCliente ? 'Clientes' : 'Proveedores';
  String get _singular => widget.esCliente ? 'cliente' : 'proveedor';

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  void _recargar() => setState(() => _futuro = ErpApi.terceros(_ruta));

  Future<void> _formulario([Tercero? t]) async {
    final nombre = TextEditingController(text: t?.nombre ?? '');
    final tel = TextEditingController(text: t?.telefono ?? '');
    final dir = TextEditingController(text: t?.direccion ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t == null ? 'Nuevo $_singular' : 'Editar $_singular'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nombre, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre')),
              const SizedBox(height: 12),
              TextField(controller: tel, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp')),
              const SizedBox(height: 12),
              TextField(controller: dir, decoration: const InputDecoration(labelText: 'Dirección (opcional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok != true) return;
    if (nombre.text.trim().length < 2) {
      if (mounted) avisar(context, 'Escribe el nombre', error: true);
      return;
    }
    try {
      if (t == null) {
        await ErpApi.crearTercero(_ruta, nombre: nombre.text.trim(), telefono: tel.text.trim(), direccion: dir.text.trim());
      } else {
        await ErpApi.editarTercero(_ruta, t.id, nombre: nombre.text.trim(), telefono: tel.text.trim(), direccion: dir.text.trim());
      }
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _registrarPago(Tercero t) async {
    final monto = await pedirMonto(
      context,
      titulo: widget.esCliente ? 'Cobrar a ${t.nombre}' : 'Pagar a ${t.nombre}',
      inicial: t.saldo,
      confirmar: widget.esCliente ? 'Cobrar' : 'Pagar',
    );
    if (monto == null || monto <= 0) return;
    if (!mounted) return;

    final metodo = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('¿Cómo se pagó?'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'efectivo'), child: const Text('Efectivo (entra/sale de la caja)')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'qr'), child: const Text('QR / transferencia')),
        ],
      ),
    );
    if (metodo == null) return;

    try {
      await ErpApi.pagarDeuda(_ruta, t.id, monto, metodo);
      if (mounted) avisar(context, 'Pago registrado ✔');
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _historial(Tercero t) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SizedBox(
        height: 380,
        child: Column(
          children: [
            Text('Pagos de ${t.nombre}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Expanded(
              child: FutureBuilder<List<PagoDeuda>>(
                future: ErpApi.pagosDe(_ruta, t.id),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                  if (snap.hasError) return Center(child: Text(mensajeDeError(snap.error!)));
                  final l = snap.data!;
                  if (l.isEmpty) return const Center(child: Text('Sin pagos registrados'));
                  return ListView(
                    children: [
                      for (final p in l)
                        ListTile(
                          dense: true,
                          title: Text(bs(p.monto), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${fechaHora(p.fecha)} · ${nombreMetodo(p.metodo)}'),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordar(Tercero t) {
    final negocio = ref.read(authProvider)?.negocio?.nombre ?? 'la tienda';
    return Share.share(
      'Hola ${t.nombre}, te recordamos que tienes un saldo pendiente de ${bs(t.saldo)} en $negocio. ¡Gracias!',
    );
  }

  Future<void> _eliminar(Tercero t) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar a ${t.nombre}',
      mensaje: 'Las ventas y compras anteriores se conservan.',
      accion: 'Eliminar',
    );
    if (!ok) return;
    try {
      await ErpApi.eliminarTercero(_ruta, t.id);
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = _buscarCtrl.text.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(title: Text(_titulo), actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _formulario(),
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        child: const Icon(Icons.person_add_alt_1_rounded),
      ),
      body: VistaAsincrona<List<Tercero>>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, todos) {
          final deuda = todos.fold(0.0, (s, t) => s + t.saldo);
          final lista = todos.where((t) => texto.isEmpty || t.nombre.toLowerCase().contains(texto)).toList()
            ..sort((a, b) => b.saldo.compareTo(a.saldo));
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: DatoResumen(
                  titulo: widget.esCliente ? 'Total que te deben' : 'Total que debes',
                  valor: bs(deuda),
                  color: deuda > 0 ? AppTheme.darkRed : null,
                  icono: Icons.account_balance_wallet_outlined,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _buscarCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(hintText: 'Buscar $_singular', prefixIcon: const Icon(Icons.search_rounded)),
                ),
              ),
              Expanded(
                child: lista.isEmpty
                    ? Center(child: Text('Aún no tienes ${_titulo.toLowerCase()}', style: const TextStyle(color: AppTheme.textLight)))
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: lista.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final t = lista[i];
                          return ListTile(
                            title: Text(t.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(t.telefono.isEmpty ? 'Sin teléfono' : t.telefono, style: const TextStyle(fontSize: 12)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (t.saldo > 0)
                                  Text(bs(t.saldo), style: const TextStyle(color: AppTheme.darkRed, fontWeight: FontWeight.w800)),
                                PopupMenuButton<String>(
                                  onSelected: (a) {
                                    switch (a) {
                                      case 'pago': _registrarPago(t);
                                      case 'historial': _historial(t);
                                      case 'recordar': _recordar(t);
                                      case 'editar': _formulario(t);
                                      case 'eliminar': _eliminar(t);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (t.saldo > 0)
                                      PopupMenuItem(value: 'pago', child: Text(widget.esCliente ? 'Registrar cobro' : 'Registrar pago')),
                                    const PopupMenuItem(value: 'historial', child: Text('Ver pagos')),
                                    if (widget.esCliente && t.saldo > 0)
                                      const PopupMenuItem(value: 'recordar', child: Text('Recordar deuda')),
                                    const PopupMenuItem(value: 'editar', child: Text('Editar')),
                                    const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                                  ],
                                ),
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
