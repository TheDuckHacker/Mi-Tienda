import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config/theme.dart';
import '../../../provides/auth_provider.dart';
import '../../../infrastructure/services/appwrite_service.dart';
import '../../../infrastructure/services/appwrite_pedidos_service.dart';
import '../../../erp/screens/erp_hub_screen.dart';
import 'admin_products_screen.dart';
import 'admin_pedidos_screen.dart';
import 'admin_estadisticas_screen.dart';
import 'admin_usuarios_screen.dart';
import 'admin_qr_config_screen.dart';
import '../../../widgets/codigo_negocio_tarjeta.dart';
import '../login_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  Future<int>? _futurePagosPendientes;

  @override
  void initState() {
    super.initState();
    _inicializarAppwrite();
  }

  Future<void> _inicializarAppwrite() async {
    try {
      await AppwriteService.initialize();
      if (mounted) {
        setState(() {
          _futurePagosPendientes = _obtenerCantidadPagosPendientes();
        });
      }
    } catch (e) {
      // Si Appwrite no inicializa, el dashboard se muestra sin el contador.
    }
  }

  Future<int> _obtenerCantidadPagosPendientes() async {
    try {
      final pagosPendientes =
          await AppwritePedidosService.obtenerPagosPendientes();
      return pagosPendientes.length;
    } catch (e) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Panel de Administración',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: AppTheme.textDark,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: AppTheme.textDark),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 22),
            tooltip: 'Cerrar Sesión',
            color: AppTheme.textDark,
            onPressed: () async {
              await ref.read(authProvider.notifier).cerrarSesion();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Container(
        decoration: const BoxDecoration(color: AppTheme.backgroundColor),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWeb = kIsWeb;
              final isWideScreen = constraints.maxWidth > 800;

              return SingleChildScrollView(
                padding: EdgeInsets.all(isWeb ? 24 : 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isWeb ? 1200 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: EdgeInsets.all(isWeb ? 32 : 20),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.admin_panel_settings_rounded,
                                    color: Colors.white,
                                    size: isWeb ? 40 : 32,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        usuario?.negocio?.nombre ??
                                            'Bienvenido, Administrador',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: isWeb ? 28 : 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        usuario?.nombre ??
                                            usuario?.email ??
                                            'Admin',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                          fontSize: isWeb ? 16 : 14,
                                        ),
                                      ),
                                      if (isWeb) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.computer_rounded,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Panel Web',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (usuario?.negocio != null) ...[
                          const SizedBox(height: 16),
                          CodigoNegocioTarjeta(negocio: usuario!.negocio!),
                        ],
                        const SizedBox(height: 24),

                        Text(
                          'Gestión de Tienda',
                          style: TextStyle(
                            fontSize: isWeb ? 24 : 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),

                        isWideScreen
                            ? _buildGridLayout(context)
                            : _buildListLayout(context),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGridLayout(BuildContext context) {
    return FutureBuilder<int>(
      future: _futurePagosPendientes,
      builder: (context, snapshot) {
        final cantidadPendientes = snapshot.data ?? 0;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.2,
          children: [
            _buildAdminCard(
              context,
              icon: Icons.storefront_rounded,
              title: 'Mi negocio (ERP)',
              subtitle: 'Vender, inventario, caja, reportes y equipo',
              color: AppTheme.primaryRed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ErpHubScreen()),
                );
              },
            ),
            _buildAdminCard(
              context,
              icon: Icons.inventory_2_outlined,
              title: 'Gestión de Productos',
              subtitle: 'Agregar, editar y eliminar productos',
              color: AppTheme.primaryRed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminProductsScreen(),
                  ),
                );
              },
            ),
            _buildAdminCard(
              context,
              icon: Icons.analytics_outlined,
              title: 'Estadísticas',
              subtitle: 'Ventas, productos más vendidos, etc.',
              color: AppTheme.primaryRed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminEstadisticasScreen(),
                  ),
                );
              },
            ),
            _buildAdminCard(
              context,
              icon: Icons.shopping_bag_outlined,
              title: 'Gestión de Pedidos',
              subtitle: cantidadPendientes > 0
                  ? '⚠️ $cantidadPendientes pago(s) pendiente(s)'
                  : 'Ver y gestionar pedidos de clientes',
              color: cantidadPendientes > 0
                  ? AppTheme.primaryYellow
                  : AppTheme.primaryRed,
              badge: cantidadPendientes > 0 ? cantidadPendientes : null,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPedidosScreen()),
                );
              },
            ),
            _buildAdminCard(
              context,
              icon: Icons.people_outline_rounded,
              title: 'Gestión de Usuarios',
              subtitle: 'Ver Usuarios',
              color: AppTheme.primaryRed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminUsuariosScreen(),
                  ),
                );
              },
            ),
            _buildAdminCard(
              context,
              icon: Icons.qr_code_rounded,
              title: 'Configuración de QR',
              subtitle: 'Subir QR de banco para pagos',
              color: AppTheme.primaryRed,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminQrConfigScreen(),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildListLayout(BuildContext context) {
    return Column(
      children: [
        _buildAdminCard(
          context,
          icon: Icons.storefront_rounded,
          title: 'Mi negocio (ERP)',
          subtitle: 'Vender, inventario, caja, reportes y equipo',
          color: AppTheme.primaryRed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ErpHubScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildAdminCard(
          context,
          icon: Icons.inventory_2_outlined,
          title: 'Gestión de Productos',
          subtitle: 'Agregar, editar y eliminar productos',
          color: AppTheme.primaryRed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminProductsScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildAdminCard(
          context,
          icon: Icons.analytics_outlined,
          title: 'Estadísticas',
          subtitle: 'Ventas, productos más vendidos, etc.',
          color: AppTheme.primaryRed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminEstadisticasScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        FutureBuilder<int>(
          future: _futurePagosPendientes,
          builder: (context, snapshot) {
            final cantidadPendientes = snapshot.data ?? 0;
            return _buildAdminCard(
              context,
              icon: Icons.shopping_bag_outlined,
              title: 'Gestión de Pedidos',
              subtitle: cantidadPendientes > 0
                  ? '⚠️ $cantidadPendientes pago(s) pendiente(s) de verificación'
                  : 'Ver y gestionar pedidos de clientes',
              color: cantidadPendientes > 0
                  ? AppTheme.primaryYellow
                  : AppTheme.primaryRed,
              badge: cantidadPendientes > 0 ? cantidadPendientes : null,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPedidosScreen()),
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),
        _buildAdminCard(
          context,
          icon: Icons.people_outline_rounded,
          title: 'Gestión de Usuarios',
          subtitle: 'Ver Usuarios',
          color: AppTheme.primaryRed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminUsuariosScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildAdminCard(
          context,
          icon: Icons.qr_code_rounded,
          title: 'Configuración de QR',
          subtitle: 'Subir QR de banco para pagos',
          color: AppTheme.primaryRed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminQrConfigScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAdminCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    int? badge,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color == AppTheme.primaryYellow
                      ? AppTheme.yellowTint
                      : AppTheme.redTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color == AppTheme.primaryYellow
                      ? AppTheme.textDark
                      : AppTheme.primaryRed,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppTheme.textLight,
                    size: 18,
                  ),
                  if (badge != null && badge > 0)
                    Positioned(
                      right: -8,
                      top: -8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryYellow,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            color: AppTheme.textDark,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
