import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../config/theme.dart';
import '../../../config/models/pedido.dart';
import '../../../provides/auth_provider.dart';
import '../../../infrastructure/services/appwrite_service.dart';
import '../../../infrastructure/services/appwrite_pedidos_service.dart';
import '../factura_screen.dart';

class ClientePedidosScreen extends ConsumerStatefulWidget {
  const ClientePedidosScreen({super.key});

  @override
  ConsumerState<ClientePedidosScreen> createState() =>
      _ClientePedidosScreenState();
}

class _ClientePedidosScreenState extends ConsumerState<ClientePedidosScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _appwriteInicializado = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _inicializarAppwrite();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _inicializarAppwrite() async {
    try {
      await AppwriteService.initialize();
      if (mounted) {
        setState(() {
          _appwriteInicializado = true;
        });
      }
    } catch (e) {
      // Si Appwrite no inicializa, la pantalla queda en estado de carga vacío.
    }
  }

  String _formatearMensajeError(String error) {
    final errorLower = error.toLowerCase();

    if (errorLower.contains('connection closed') ||
        errorLower.contains('connection') && errorLower.contains('closed')) {
      return 'Error de conexión con el servidor. Verifica tu conexión a internet e intenta nuevamente.';
    }

    if (errorLower.contains('timeout') || errorLower.contains('timed out')) {
      return 'La solicitud tardó demasiado. Verifica tu conexión a internet e intenta nuevamente.';
    }

    if (errorLower.contains('network') || errorLower.contains('no internet')) {
      return 'Sin conexión a internet. Verifica tu conexión e intenta nuevamente.';
    }

    if (errorLower.contains('clientexception')) {
      return 'Error de conexión. Por favor, verifica tu conexión a internet e intenta nuevamente.';
    }

    if (error.contains('Exception:')) {
      final partes = error.split('Exception:');
      if (partes.length > 1) {
        final mensaje = partes[1].trim();
        if (mensaje.contains('uri=')) {
          return 'Error de conexión con el servidor. Por favor, intenta nuevamente.';
        }
        return mensaje;
      }
    }

    return 'Ocurrió un error al cargar los pedidos. Por favor, intenta nuevamente.';
  }

  @override
  Widget build(BuildContext context) {
    final usuario = ref.watch(authProvider);

    if (usuario == null || usuario.email.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mis Pedidos')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              const Text(
                'Debes iniciar sesión para ver tus pedidos',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Mis Pedidos',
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
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryRed,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primaryRed,
          tabs: const [
            Tab(text: 'Reservados'),
            Tab(text: 'Completados'),
            Tab(text: 'Cancelados'),
          ],
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPedidosReservados(usuario.id),
          _buildPedidosCompletados(usuario.id),
          _buildPedidosCancelados(usuario.id),
        ],
      ),
    );
  }

  Widget _buildPedidosReservados(String clienteId) {
    if (!_appwriteInicializado) {
      return const Center(child: CircularProgressIndicator());
    }

    return FutureBuilder<List<Pedido>>(
      future: AppwritePedidosService.obtenerPedidosCliente(clienteId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final errorMessage = _formatearMensajeError(
            snapshot.error.toString(),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.darkRed),
                  const SizedBox(height: 16),
                  Text(
                    'Error al cargar pedidos',
                    style: TextStyle(
                      color: AppTheme.darkRed,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage,
                    style: TextStyle(color: Colors.grey[700], fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final pedidos = snapshot.data ?? [];
        final pedidosReservados =
            pedidos
                .where((pedido) => pedido.estado == EstadoPedido.reservado)
                .toList()
              ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));

        if (pedidosReservados.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                const Text(
                  'No tienes pedidos reservados',
                  style: TextStyle(fontSize: 16, color: AppTheme.textLight),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pedidosReservados.length,
            itemBuilder: (context, index) {
              final pedido = pedidosReservados[index];
              return _buildPedidoCard(pedido);
            },
          ),
        );
      },
    );
  }

  Widget _buildPedidosCompletados(String clienteId) {
    if (!_appwriteInicializado) {
      return const Center(child: CircularProgressIndicator());
    }

    return FutureBuilder<List<Pedido>>(
      future: AppwritePedidosService.obtenerPedidosCliente(clienteId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final errorMessage = _formatearMensajeError(
            snapshot.error.toString(),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.darkRed),
                  const SizedBox(height: 16),
                  Text(
                    'Error al cargar pedidos',
                    style: TextStyle(
                      color: AppTheme.darkRed,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage,
                    style: TextStyle(color: Colors.grey[700], fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final pedidos = snapshot.data ?? [];
        final pedidosCompletados =
            pedidos
                .where((pedido) => pedido.estado == EstadoPedido.completado)
                .toList()
              ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));

        if (pedidosCompletados.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                const Text(
                  'No tienes pedidos completados',
                  style: TextStyle(fontSize: 16, color: AppTheme.textLight),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pedidosCompletados.length,
            itemBuilder: (context, index) {
              final pedido = pedidosCompletados[index];
              return _buildPedidoCard(pedido);
            },
          ),
        );
      },
    );
  }

  Widget _buildPedidosCancelados(String clienteId) {
    if (!_appwriteInicializado) {
      return const Center(child: CircularProgressIndicator());
    }

    return FutureBuilder<List<Pedido>>(
      future: AppwritePedidosService.obtenerPedidosCliente(clienteId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final errorMessage = _formatearMensajeError(
            snapshot.error.toString(),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.darkRed),
                  const SizedBox(height: 16),
                  Text(
                    'Error al cargar pedidos',
                    style: TextStyle(
                      color: AppTheme.darkRed,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage,
                    style: TextStyle(color: Colors.grey[700], fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.darkRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final pedidos = snapshot.data ?? [];
        final pedidosCancelados =
            pedidos
                .where((pedido) => pedido.estado == EstadoPedido.cancelado)
                .toList()
              ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));

        if (pedidosCancelados.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cancel_outlined, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                const Text(
                  'No tienes pedidos cancelados',
                  style: TextStyle(fontSize: 16, color: AppTheme.textLight),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pedidosCancelados.length,
            itemBuilder: (context, index) {
              final pedido = pedidosCancelados[index];
              return _buildPedidoCard(pedido, esCancelado: true);
            },
          ),
        );
      },
    );
  }

  Widget _buildPedidoCard(Pedido pedido, {bool esCancelado = false}) {
    final fechaFormateada = DateFormat(
      'dd/MM/yyyy HH:mm',
    ).format(pedido.fechaCreacion);
    final metodoPagoTexto = pedido.metodoPago == MetodoPago.efectivo
        ? 'Efectivo'
        : 'QR';
    final estadoTexto = pedido.estado == EstadoPedido.reservado
        ? 'Reservado'
        : pedido.estado == EstadoPedido.completado
        ? 'Completado'
        : 'Cancelado';

    Color estadoColor;
    IconData estadoIcon;
    if (esCancelado) {
      estadoColor = AppTheme.darkRed;
      estadoIcon = Icons.cancel_outlined;
    } else if (pedido.estado == EstadoPedido.completado) {
      estadoColor = AppTheme.greenSuccess;
      estadoIcon = Icons.check_circle_outline;
    } else {
      estadoColor = AppTheme.primaryYellow;
      estadoIcon = Icons.schedule;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FacturaScreen(pedido: pedido),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pedido #${pedido.id.substring(pedido.id.length - 6)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              fechaFormateada,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: estadoColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: estadoColor, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(estadoIcon, size: 16, color: estadoColor),
                            const SizedBox(width: 6),
                            Text(
                              estadoTexto,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: estadoColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: AppTheme.borderColor),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pedido.items.length} ${pedido.items.length == 1 ? 'producto' : 'productos'}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.textLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pago: $metodoPagoTexto',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.textLight,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Bs. ${pedido.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                    ],
                  ),
                  if (pedido.estado == EstadoPedido.reservado &&
                      pedido.fechaLimiteRecogida != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryYellow.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.primaryYellow.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 18,
                            color: AppTheme.primaryYellow,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Recoger antes de: ${DateFormat('dd/MM/yyyy HH:mm').format(pedido.fechaLimiteRecogida!)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryYellow,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (pedido.estado == EstadoPedido.reservado) ...[
            const Divider(color: AppTheme.borderColor),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _cancelarPedido(context, pedido),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Cancelar Pedido'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.darkRed,
                    side: const BorderSide(color: AppTheme.darkRed, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _cancelarPedido(BuildContext context, Pedido pedido) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar pedido?'),
        content: Text(
          '¿Estás seguro de que deseas cancelar el pedido #${pedido.id.substring(pedido.id.length - 6)}? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.darkRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await AppwritePedidosService.actualizarEstadoPedido(
        pedido.id,
        EstadoPedido.cancelado,
      );

      if (context.mounted) {
        Navigator.pop(context); // Cerrar indicador de carga
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(child: Text('Pedido cancelado exitosamente')),
              ],
            ),
            backgroundColor: AppTheme.greenSuccess,
            duration: const Duration(seconds: 2),
          ),
        );
        setState(() {}); // Refrescar la lista
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Cerrar indicador de carga
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cancelar pedido: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }
}
