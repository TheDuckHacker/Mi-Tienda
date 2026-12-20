import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';
import 'sucursales_screen.dart';

/// Caja diaria: apertura con monto inicial, resumen en vivo y cierre con
/// arqueo (lo contado vs. lo esperado).
class CajaScreen extends ConsumerStatefulWidget {
  const CajaScreen({super.key});

  @override
  ConsumerState<CajaScreen> createState() => _CajaScreenState();
}

class _CajaScreenState extends ConsumerState<CajaScreen> {
  late Future<({CajaErp? caja, ResumenCaja? resumen})> _futuro = ErpApi.cajaActual();

  // Las demás cajas abiertas: solo las ve el dueño o el gerente (para los demás llega vacío).
  late Future<List<({CajaErp caja, ResumenCaja resumen})>> _otras = _cargarOtras();

  Future<List<({CajaErp caja, ResumenCaja resumen})>> _cargarOtras() =>
      ErpApi.cajasAbiertas().catchError((_) => <({CajaErp caja, ResumenCaja resumen})>[]);

  void _recargar() => setState(() {
    _futuro = ErpApi.cajaActual();
    _otras = _cargarOtras();
  });

  Future<void> _abrir() async {
    List<Sucursal> sucursales = const [];
    try {
      sucursales = (await ErpApi.sucursales()).where((s) => s.activa).toList();
    } catch (_) {
      // sin sucursales también se puede abrir
    }
    if (!mounted) return;
    final montoCtrl = TextEditingController(text: '0');
    Sucursal? elegida = sucursales.length == 1 ? sucursales.first : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Abrir caja'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: montoCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Efectivo inicial (Bs)'),
              ),
              if (sucursales.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<Sucursal>(
                  initialValue: elegida,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Sucursal'),
                  items: [for (final s in sucursales) DropdownMenuItem(value: s, child: Text(s.nombre, overflow: TextOverflow.ellipsis))],
                  onChanged: (s) => setD(() => elegida = s),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Abrir')),
          ],
        ),
      ),
    );
    final monto = double.tryParse(montoCtrl.text.trim().replaceAll(',', '.'));
    if (ok != true || monto == null || monto < 0) return;
    try {
      await ErpApi.abrirCaja(monto, sucursalId: elegida?.id);
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _cerrar({String? cajaId, String? nombre}) async {
    final contado = await pedirMonto(
      context,
      titulo: nombre == null ? 'Cerrar caja' : 'Cerrar $nombre',
      etiqueta: 'Efectivo contado (Bs)',
      confirmar: 'Cerrar caja',
    );
    if (contado == null) return;
    try {
      final caja = await ErpApi.cerrarCaja(contado, cajaId: cajaId);
      if (!mounted) return;
      final dif = caja.diferencia;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Caja cerrada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Esperado: ${bs(caja.montoEsperado)}'),
              Text('Contado: ${bs(caja.montoContado)}'),
              const SizedBox(height: 8),
              Text(
                dif == 0 ? 'Cuadra perfecto ✔' : dif > 0 ? 'Sobran ${bs(dif)}' : 'Faltan ${bs(-dif)}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: dif == 0 ? AppTheme.greenSuccess : AppTheme.darkRed),
              ),
            ],
          ),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo'))],
        ),
      );
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _historial() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            const Text('Cierres anteriores', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Expanded(
              child: FutureBuilder<List<CajaErp>>(
                future: ErpApi.historialCajas(),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                  if (snap.hasError) return Center(child: Text(mensajeDeError(snap.error!)));
                  final l = snap.data!;
                  if (l.isEmpty) return const Center(child: Text('Sin cierres todavía'));
                  return ListView.separated(
                    itemCount: l.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = l[i];
                      return ListTile(
                        title: Text(soloFecha(c.fechaApertura)),
                        subtitle: Text('${c.abiertaPorNombre} · esperado ${bs(c.montoEsperado)}'),
                        trailing: c.abierta
                            ? const Text('Abierta')
                            : Text(
                                c.diferencia == 0 ? 'Cuadra' : c.diferencia > 0 ? '+${bs(c.diferencia)}' : bs(c.diferencia),
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.diferencia == 0 ? AppTheme.greenSuccess : AppTheme.darkRed),
                              ),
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

  /// Cajas abiertas de otras personas (solo llegan para el dueño y el gerente).
  Widget _otrasCajas(String? miId) {
    return FutureBuilder<List<({CajaErp caja, ResumenCaja resumen})>>(
      future: _otras,
      builder: (context, snap) {
        final lista = (snap.data ?? const <({CajaErp caja, ResumenCaja resumen})>[]).where((e) => e.caja.id != miId).toList();
        if (lista.isEmpty) return const SizedBox.shrink();
        return SeccionErp(
          titulo: 'Otras cajas abiertas',
          hijo: Column(
            children: [
              for (final e in lista)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.caja.titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${e.caja.abiertaPorNombre} · debe haber ${bs(e.resumen.esperadoEfectivo)}', style: const TextStyle(fontSize: 12)),
                  trailing: TextButton(onPressed: () => _cerrar(cajaId: e.caja.id, nombre: e.caja.titulo), child: const Text('Cerrar')),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _fila(String t, double v, {bool negativo = false, bool fuerte = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(t, style: TextStyle(fontWeight: fuerte ? FontWeight.w800 : null))),
        Text('${negativo ? '- ' : ''}${bs(v)}', style: TextStyle(fontWeight: fuerte ? FontWeight.w800 : FontWeight.w600, fontSize: fuerte ? 17 : null)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Caja'),
        actions: [
          IconButton(
            tooltip: 'Sucursales',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SucursalesScreen(puedeEditar: ref.read(accesoProvider).value?.rol == 'admin')),
            ),
            icon: const Icon(Icons.storefront_rounded),
          ),
          IconButton(tooltip: 'Cierres anteriores', onPressed: _historial, icon: const Icon(Icons.history_rounded)),
          IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: VistaAsincrona<({CajaErp? caja, ResumenCaja? resumen})>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, datos) {
          final caja = datos.caja;
          final r = datos.resumen;
          if (caja == null || r == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.point_of_sale_rounded, size: 64, color: AppTheme.textLight),
                    const SizedBox(height: 12),
                    const Text('La caja está cerrada', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text('Ábrela con el efectivo con el que empiezas el día.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textLight)),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _abrir,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Abrir caja'),
                    ),
                    const SizedBox(height: 16),
                    _otrasCajas(null),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(caja.titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text('Abierta por ${caja.abiertaPorNombre} · ${fechaHora(caja.fechaApertura)}', style: const TextStyle(color: AppTheme.textLight)),
              const SizedBox(height: 12),
              SeccionErp(
                titulo: 'Efectivo en caja',
                hijo: Column(
                  children: [
                    _fila('Efectivo inicial', r.montoInicial),
                    _fila('Ventas en efectivo', r.ventasEfectivo),
                    _fila('Cobros de deudas', r.cobrosDeudas),
                    _fila('Gastos', r.gastos, negativo: true),
                    _fila('Pagos a proveedores', r.pagosProveedores, negativo: true),
                    _fila('Compras en efectivo', r.comprasEfectivo, negativo: true),
                    const Divider(),
                    _fila('Debe haber en caja', r.esperadoEfectivo, fuerte: true),
                  ],
                ),
              ),
              SeccionErp(
                titulo: 'Otras ventas del turno',
                hijo: Column(
                  children: [
                    _fila('QR', r.ventasQr),
                    _fila('Tarjeta', r.ventasTarjeta),
                    _fila('A crédito', r.ventasCredito),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => _cerrar(),
                  icon: const Icon(Icons.lock_rounded),
                  label: const Text('Cerrar caja y hacer arqueo'),
                ),
              ),
              const SizedBox(height: 12),
              _otrasCajas(caja.id),
            ],
          );
        },
      ),
    );
  }
}
