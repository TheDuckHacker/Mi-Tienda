import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../presentacion/screens/login_screen.dart';
import '../../provides/auth_provider.dart';
import '../erp_models.dart';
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

typedef _Modulo = ({
  String clave,
  IconData icono,
  String titulo,
  String sub,
  Widget Function() pantalla,
});

/// Menú principal del ERP. Muestra solo los módulos que el rol del usuario
/// puede usar (lo decide el servidor), agrupados por tarea.
class ErpHubScreen extends ConsumerStatefulWidget {
  const ErpHubScreen({super.key});

  @override
  ConsumerState<ErpHubScreen> createState() => _ErpHubScreenState();
}

class _ErpHubScreenState extends ConsumerState<ErpHubScreen> {
  int _pendientes = 0;
  Timer? _timer;

  static final List<_Modulo> _modulos = [
    (
      clave: 'ventas_historial',
      icono: Icons.receipt_long_rounded,
      titulo: 'Ventas',
      sub: 'Historial y recibos',
      pantalla: () => const VentasScreen(),
    ),
    (
      clave: 'caja',
      icono: Icons.account_balance_wallet_rounded,
      titulo: 'Caja',
      sub: 'Apertura y arqueo',
      pantalla: () => const CajaScreen(),
    ),
    (
      clave: 'gastos',
      icono: Icons.payments_rounded,
      titulo: 'Gastos',
      sub: 'Luz, alquiler, sueldos',
      pantalla: () => const GastosScreen(),
    ),
    (
      clave: 'inventario',
      icono: Icons.inventory_2_rounded,
      titulo: 'Inventario',
      sub: 'Stock y movimientos',
      pantalla: () => const InventarioScreen(),
    ),
    (
      clave: 'compras',
      icono: Icons.shopping_cart_checkout_rounded,
      titulo: 'Compras',
      sub: 'Reponer mercadería',
      pantalla: () => const ComprasScreen(),
    ),
    (
      clave: 'proveedores',
      icono: Icons.local_shipping_rounded,
      titulo: 'Proveedores',
      sub: 'Deudas y pagos',
      pantalla: () => const TercerosScreen(esCliente: false),
    ),
    (
      clave: 'clientes',
      icono: Icons.groups_rounded,
      titulo: 'Clientes',
      sub: 'Fiados y cobros',
      pantalla: () => const TercerosScreen(esCliente: true),
    ),
    (
      clave: 'reportes',
      icono: Icons.bar_chart_rounded,
      titulo: 'Reportes',
      sub: 'Ventas y utilidad',
      pantalla: () => const ReportesScreen(),
    ),
    (
      clave: 'equipo',
      icono: Icons.badge_rounded,
      titulo: 'Equipo',
      sub: 'Empleados y roles',
      pantalla: () => const EquipoScreen(),
    ),
  ];

  // Grupos del menú, en el orden en que se usan durante el día.
  static const _grupos = <(String, List<String>)>[
    ('Día a día', ['ventas_historial', 'caja', 'gastos']),
    ('Mercadería', ['inventario', 'compras', 'proveedores']),
    ('Mi negocio', ['clientes', 'reportes', 'equipo']),
  ];

  @override
  void initState() {
    super.initState();
    _revisarPendientes();
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _revisarPendientes(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _revisarPendientes() async {
    try {
      await VentaOutbox.sincronizar();
      final l = await VentaOutbox.pendientes();
      if (mounted) setState(() => _pendientes = l.length);
    } catch (_) {
      // sin conexión o sin tienda cargada: se reintenta en el próximo ciclo
    }
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    _revisarPendientes();
  }

  Future<void> _cerrarSesion() async {
    final nav = Navigator.of(context);
    await ref.read(authProvider.notifier).cerrarSesion();
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider);
    final acceso = ref.watch(accesoProvider);
    final puedeVolver = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: puedeVolver,
        title: Text(usuario?.negocio?.nombre ?? 'Mi negocio'),
        actions: [
          if (!puedeVolver)
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: acceso.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorAcceso(
          mensaje: mensajeDeError(e),
          alReintentar: () => ref.invalidate(accesoProvider),
          alCerrarSesion: puedeVolver ? null : _cerrarSesion,
        ),
        data: (a) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(accesoProvider);
            await _revisarPendientes();
          },
          child: _contenido(a, usuario?.nombre),
        ),
      ),
    );
  }

  Widget _contenido(Acceso a, String? nombreUsuario) {
    // En teléfono: 2 columnas. En tablet o web el contenido no pasa de 720 px.
    final columnas = MediaQuery.of(context).size.width >= 600 ? 3 : 2;
    final puedeVender = a.tiene('ventas');
    final primerNombre = (nombreUsuario ?? '').trim().split(' ').first;

    final secciones = <Widget>[];
    for (final (titulo, claves) in _grupos) {
      final items = [
        for (final m in _modulos)
          if (claves.contains(m.clave) &&
              a.tiene(m.clave == 'ventas_historial' ? 'ventas' : m.clave))
            m,
      ];
      if (items.isEmpty) continue;
      secciones
        ..add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
            child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          ),
        )
        ..add(
          GridView.count(
            crossAxisCount: columnas,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              for (final m in items)
                _Tarjeta(
                  icono: m.icono,
                  titulo: m.titulo,
                  sub: m.sub,
                  onTap: () => _abrir(m.pantalla()),
                ),
            ],
          ),
        );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    primerNombre.isEmpty ? '¡Hola!' : '¡Hola, $primerNombre!',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.redTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    nombreRol(a.rol),
                    style: const TextStyle(
                      color: AppTheme.primaryRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (_pendientes > 0)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.yellowTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primaryYellow),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_upload_outlined,
                      color: AppTheme.textDark,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$_pendientes venta(s) guardadas sin conexión. Se enviarán solas cuando vuelva la señal.',
                        style: const TextStyle(
                          color: AppTheme.textDark,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (puedeVender) ...[
              const SizedBox(height: 16),
              _TarjetaVender(onTap: () => _abrir(const PosScreen())),
            ],
            ...secciones,
            if (!puedeVender && secciones.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'Tu rol no tiene módulos habilitados. Habla con el dueño.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La acción principal del día: vender. Va grande, arriba y en el color de la marca.
class _TarjetaVender extends StatelessWidget {
  final VoidCallback onTap;
  const _TarjetaVender({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Vender. Punto de venta',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppTheme.elevatedShadow,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.point_of_sale_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vender',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Abrir el punto de venta',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String sub;
  final VoidCallback onTap;

  const _Tarjeta({
    required this.icono,
    required this.titulo,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$titulo. $sub',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppTheme.redTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icono, color: AppTheme.primaryRed, size: 24),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorAcceso extends StatelessWidget {
  final String mensaje;
  final VoidCallback alReintentar;
  final VoidCallback? alCerrarSesion;

  const _ErrorAcceso({
    required this.mensaje,
    required this.alReintentar,
    this.alCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppTheme.textLight,
            ),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textLight),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
            if (alCerrarSesion != null)
              TextButton(
                onPressed: alCerrarSesion,
                child: const Text('Cerrar sesión'),
              ),
          ],
        ),
      ),
    );
  }
}
