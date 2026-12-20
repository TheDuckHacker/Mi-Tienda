import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../presentacion/screens/login_screen.dart';
import '../../provides/auth_provider.dart';
import '../erp_ui.dart';
import '../venta_outbox.dart';
import 'caja_screen.dart';
import 'compras_screen.dart';
import 'equipo_screen.dart';
import 'gastos_screen.dart';
import 'inventario_screen.dart';
import 'pos_screen.dart';
import 'reportes_screen.dart';
import 'terceros_screen.dart';
import 'ventas_screen.dart';

/// Menú principal del ERP. Muestra solo los módulos que el rol del usuario
/// puede usar (lo decide el servidor).
class ErpHubScreen extends ConsumerStatefulWidget {
  const ErpHubScreen({super.key});

  @override
  ConsumerState<ErpHubScreen> createState() => _ErpHubScreenState();
}

class _ErpHubScreenState extends ConsumerState<ErpHubScreen> {
  int _pendientes = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _revisarPendientes();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _revisarPendientes());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _revisarPendientes() async {
    try {
      await VentaOutbox.sincronizar();
    } catch (_) {}
    final l = await VentaOutbox.pendientes();
    if (mounted) setState(() => _pendientes = l.length);
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    _revisarPendientes();
  }

  Future<void> _cerrarSesion() async {
    final nav = Navigator.of(context);
    await ref.read(authProvider.notifier).cerrarSesion();
    nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider);
    final acceso = ref.watch(accesoProvider);
    final puedeVolver = Navigator.of(context).canPop();

    final modulos = <String, ({IconData icono, String titulo, String sub, Color color, Widget Function() pantalla})>{
      'ventas': (icono: Icons.point_of_sale_rounded, titulo: 'Vender', sub: 'Punto de venta', color: AppTheme.primaryRed, pantalla: () => const PosScreen()),
      'ventas_historial': (icono: Icons.receipt_long_rounded, titulo: 'Ventas', sub: 'Historial y recibos', color: Colors.orange, pantalla: () => const VentasScreen()),
      'inventario': (icono: Icons.inventory_2_rounded, titulo: 'Inventario', sub: 'Stock y movimientos', color: Colors.teal, pantalla: () => const InventarioScreen()),
      'compras': (icono: Icons.shopping_cart_checkout_rounded, titulo: 'Compras', sub: 'Reponer mercadería', color: Colors.indigo, pantalla: () => const ComprasScreen()),
      'clientes': (icono: Icons.groups_rounded, titulo: 'Clientes', sub: 'Fiados y cobros', color: Colors.green, pantalla: () => const TercerosScreen(esCliente: true)),
      'proveedores': (icono: Icons.local_shipping_rounded, titulo: 'Proveedores', sub: 'Deudas y pagos', color: Colors.brown, pantalla: () => const TercerosScreen(esCliente: false)),
      'caja': (icono: Icons.account_balance_wallet_rounded, titulo: 'Caja', sub: 'Apertura y arqueo', color: Colors.deepPurple, pantalla: () => const CajaScreen()),
      'gastos': (icono: Icons.money_off_rounded, titulo: 'Gastos', sub: 'Luz, alquiler, sueldos…', color: Colors.redAccent, pantalla: () => const GastosScreen()),
      'reportes': (icono: Icons.bar_chart_rounded, titulo: 'Reportes', sub: 'Ventas y utilidad', color: Colors.blue, pantalla: () => const ReportesScreen()),
      'equipo': (icono: Icons.badge_rounded, titulo: 'Equipo', sub: 'Empleados y roles', color: Colors.pink, pantalla: () => const EquipoScreen()),
    };

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: puedeVolver,
        title: Text(usuario?.negocio?.nombre ?? 'Mi negocio'),
        actions: [
          if (!puedeVolver) IconButton(tooltip: 'Cerrar sesión', onPressed: _cerrarSesion, icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: acceso.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.textLight),
                const SizedBox(height: 12),
                Text(mensajeDeError(e), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textLight)),
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: () => ref.invalidate(accesoProvider), icon: const Icon(Icons.refresh_rounded), label: const Text('Reintentar')),
                if (!puedeVolver) TextButton(onPressed: _cerrarSesion, child: const Text('Cerrar sesión')),
              ],
            ),
          ),
        ),
        data: (a) {
          final visibles = <String>[
            if (a.tiene('ventas')) ...['ventas', 'ventas_historial'],
            for (final m in ['inventario', 'compras', 'clientes', 'proveedores', 'caja', 'gastos', 'reportes', 'equipo'])
              if (a.tiene(m)) m,
          ];
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(accesoProvider);
              await _revisarPendientes();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Tu rol: ${nombreRol(a.rol)}', style: const TextStyle(color: AppTheme.textLight)),
                if (_pendientes > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppTheme.primaryYellow.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_upload_outlined),
                        const SizedBox(width: 10),
                        Expanded(child: Text('$_pendientes venta(s) guardadas sin conexión. Se enviarán solas.')),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.15,
                  children: [
                    for (final k in visibles)
                      _Tarjeta(
                        icono: modulos[k]!.icono,
                        titulo: modulos[k]!.titulo,
                        sub: modulos[k]!.sub,
                        color: modulos[k]!.color,
                        onTap: () => _abrir(modulos[k]!.pantalla()),
                      ),
                  ],
                ),
                if (visibles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('Tu rol no tiene módulos habilitados. Habla con el dueño.', textAlign: TextAlign.center)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  const _Tarjeta({required this.icono, required this.titulo, required this.sub, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.borderColor)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icono, color: color, size: 26),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(sub, style: const TextStyle(fontSize: 12, color: AppTheme.textLight), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
