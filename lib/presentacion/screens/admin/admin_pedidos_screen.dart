import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../config/theme.dart';
import '../../../config/models/pedido.dart';
import '../../../infrestructure/services/appwrite_service.dart';
import '../../../infrestructure/services/appwrite_pedidos_service.dart';

class AdminPedidosScreen extends ConsumerStatefulWidget {
  const AdminPedidosScreen({super.key});

  @override
  ConsumerState<AdminPedidosScreen> createState() => _AdminPedidosScreenState();
}

class _AdminPedidosScreenState extends ConsumerState<AdminPedidosScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _appwriteInicializado = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
      print('⚠️ Error inicializando Appwrite: $e');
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

  /// Obtiene pedidos filtrados según el estado, excluyendo los que deben estar en "Pagos Pendientes"
  Future<List<Pedido>> _obtenerPedidosFiltrados(EstadoPedido estado) async {
    final todosLosPedidos = await AppwritePedidosService.obtenerPedidos();
    
    return todosLosPedidos.where((pedido) {
      // Si el estado no coincide, excluir
      if (pedido.estado != estado) return false;
      
      // Si es estado RESERVADO, excluir los pagos por QR que ya fueron confirmados
      // (esos deben aparecer solo en "Pagos Pendientes")
      if (estado == EstadoPedido.reservado) {
        // Excluir: pago por QR que ya fue confirmado por el cliente
        // (pero aún no verificado por admin, por eso está en Pagos Pendientes)
        if (pedido.metodoPago == MetodoPago.qr && 
            pedido.pagoConfirmado && 
            !pedido.pagoVerificadoPorAdmin) {
          return false; // Este pedido debe estar en "Pagos Pendientes", no en "Reservados"
        }
      }
      
      return true;
    }).toList();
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
    
    // Si el error contiene información técnica, extraer solo la parte relevante
    if (error.contains('Exception:')) {
      final partes = error.split('Exception:');
      if (partes.length > 1) {
        final mensaje = partes[1].trim();
        // Limpiar URLs y detalles técnicos
        if (mensaje.contains('uri=')) {
          return 'Error de conexión con el servidor. Por favor, intenta nuevamente.';
        }
        return mensaje;
      }
    }
    
    // Mensaje genérico si no se puede identificar el tipo de error
    return 'Ocurrió un error al cargar los pedidos. Por favor, intenta nuevamente.';
  }

  @override
  Widget build(BuildContext context) {
    if (!_appwriteInicializado) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Gestión de Pedidos',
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
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Gestión de Pedidos',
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
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: AppTheme.textDark),
            onSelected: (value) {
              if (value == 'vaciar_todos') {
                _vaciarTodosLosPedidos(context);
              } else if (value == 'vaciar_completados') {
                _vaciarPedidosCompletados(context);
              } else if (value == 'vaciar_cancelados') {
                _vaciarPedidosCancelados(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'vaciar_todos',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_rounded,
                      size: 20,
                      color: AppTheme.darkRed,
                    ),
                    SizedBox(width: 8),
                    Text('Vaciar Todos los Pedidos'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'vaciar_completados',
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 20,
                      color: AppTheme.greenSuccess,
                    ),
                    SizedBox(width: 8),
                    Text('Vaciar Completados'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'vaciar_cancelados',
                child: Row(
                  children: [
                    Icon(
                      Icons.cancel_outlined,
                      size: 20,
                      color: AppTheme.darkRed,
                    ),
                    SizedBox(width: 8),
                    Text('Vaciar Cancelados'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryRed,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primaryRed,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            const Tab(text: 'Reservados'),
            const Tab(text: 'Completados'),
            const Tab(text: 'Cancelados'),
            Tab(
              child: FutureBuilder<int>(
                future: _obtenerCantidadPagosPendientes(),
                builder: (context, snapshot) {
                  final cantidad = snapshot.data ?? 0;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Pagos'),
                      if (cantidad > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$cantidad',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPedidosList(EstadoPedido.reservado),
          _buildPedidosList(EstadoPedido.completado),
          _buildPedidosList(EstadoPedido.cancelado),
          _buildPagosPendientesList(),
        ],
      ),
    );
  }

  Widget _buildPedidosList(EstadoPedido estado) {
    return FutureBuilder<List<Pedido>>(
      future: _obtenerPedidosFiltrados(estado),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final errorMessage = _formatearMensajeError(snapshot.error.toString());
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: AppTheme.darkRed,
                  ),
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
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 14,
                    ),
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

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: AppTheme.textLight,
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay pedidos ${estado.name} aún',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 18),
                ),
              ],
            ),
          );
        }

        // Los pedidos ya vienen filtrados desde _obtenerPedidosFiltrados
        final pedidos = snapshot.data!
          ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));

        if (pedidos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: AppTheme.textLight,
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay pedidos ${estado.name} aún',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 18),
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
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              final pedido = pedidos[index];
              return _buildPedidoCard(context, pedido);
            },
          ),
        );
      },
    );
  }

  Widget _buildPedidoCard(BuildContext context, Pedido pedido) {
    final formatter = DateFormat('dd/MM/yyyy HH:mm');
    final timeFormatter = DateFormat('HH:mm');

    Color estadoColor;
    IconData estadoIcon;
    String estadoText;

    switch (pedido.estado) {
      case EstadoPedido.reservado:
        estadoColor = AppTheme.primaryYellow;
        estadoIcon = Icons.access_time_rounded;
        estadoText = 'Reservado';
        break;
      case EstadoPedido.completado:
        estadoColor = AppTheme.greenSuccess;
        estadoIcon = Icons.check_circle_rounded;
        estadoText = 'Completado';
        break;
      case EstadoPedido.cancelado:
        estadoColor = AppTheme.darkRed;
        estadoIcon = Icons.cancel_rounded;
        estadoText = 'Cancelado';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: estadoColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(estadoIcon, color: estadoColor, size: 24),
        ),
        title: Text(
          'Pedido #${pedido.id.substring(pedido.id.length - 6)}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppTheme.textDark,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              formatter.format(pedido.fechaCreacion),
              style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
            ),
            if (pedido.clienteNombre != null) ...[
              const SizedBox(height: 2),
              Text(
                'Cliente: ${pedido.clienteNombre}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (pedido.metodoPago == MetodoPago.qr) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    pedido.pagoConfirmado
                        ? Icons.check_circle
                        : Icons.pending_outlined,
                    size: 14,
                    color: pedido.pagoConfirmado
                        ? AppTheme.greenSuccess
                        : AppTheme.primaryYellow,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    pedido.pagoConfirmado
                        ? 'Pago Confirmado'
                        : 'Pago Pendiente',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pedido.pagoConfirmado
                          ? AppTheme.greenSuccess
                          : AppTheme.primaryYellow,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Bs. ${pedido.total.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryRed,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: estadoColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                estadoText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: estadoColor,
                ),
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow(
                  'Método de Pago',
                  pedido.metodoPago == MetodoPago.efectivo
                      ? 'Efectivo en Tienda'
                      : 'Pago por QR',
                ),
                if (pedido.metodoPago == MetodoPago.qr) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pedido.pagoConfirmado
                          ? AppTheme.greenSuccess.withValues(alpha: 0.1)
                          : AppTheme.primaryYellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: pedido.pagoConfirmado
                            ? AppTheme.greenSuccess
                            : AppTheme.primaryYellow,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          pedido.pagoConfirmado
                              ? Icons.check_circle
                              : Icons.pending_outlined,
                          color: pedido.pagoConfirmado
                              ? AppTheme.greenSuccess
                              : AppTheme.primaryYellow,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pedido.pagoConfirmado
                                    ? 'Pago Confirmado'
                                    : '⚠️ Pago Pendiente',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: pedido.pagoConfirmado
                                      ? AppTheme.greenSuccess
                                      : AppTheme.primaryYellow,
                                ),
                              ),
                              if (pedido.pagoConfirmado &&
                                  pedido.fechaConfirmacionPago != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Confirmado el ${formatter.format(pedido.fechaConfirmacionPago!)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textLight,
                                  ),
                                ),
                              ] else if (!pedido.pagoConfirmado) ...[
                                const SizedBox(height: 4),
                                const Text(
                                  'El cliente aún no ha confirmado el pago',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textLight,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (pedido.clienteTelefono != null)
                  _buildInfoRow('Teléfono', pedido.clienteTelefono!),
                if (pedido.fechaLimiteRecogida != null)
                  _buildInfoRow(
                    'Recoger antes de',
                    timeFormatter.format(pedido.fechaLimiteRecogida!),
                  ),

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                const Text(
                  'Productos:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                ...pedido.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.producto.nombre} x${item.cantidad}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          'Bs. ${item.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                const Divider(),

                Column(
                  children: [
                    if (pedido.estado == EstadoPedido.reservado) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _actualizarEstado(
                            context,
                            pedido.id,
                            EstadoPedido.completado,
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Marcar Completado'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.greenSuccess,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        if (pedido.estado != EstadoPedido.cancelado)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _actualizarEstado(
                                context,
                                pedido.id,
                                EstadoPedido.cancelado,
                              ),
                              icon: const Icon(Icons.cancel_rounded, size: 18),
                              label: const Text('Cancelar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.darkRed,
                                side: const BorderSide(color: AppTheme.darkRed),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => _eliminarPedido(context, pedido.id),
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: AppTheme.darkRed,
                          tooltip: 'Eliminar pedido',
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _actualizarEstado(
    BuildContext context,
    String pedidoId,
    EstadoPedido nuevoEstado,
  ) async {
    try {
      await AppwritePedidosService.actualizarEstadoPedido(
        pedidoId,
        nuevoEstado,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pedido ${nuevoEstado == EstadoPedido.completado ? 'completado' : 'cancelado'}',
            ),
            backgroundColor: nuevoEstado == EstadoPedido.completado
                ? AppTheme.greenSuccess
                : AppTheme.darkRed,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _eliminarPedido(BuildContext context, String pedidoId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar pedido?'),
        content: const Text(
          'Esta acción no se puede deshacer. ¿Estás seguro de que deseas eliminar este pedido?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.darkRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await AppwritePedidosService.eliminarPedido(pedidoId);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedido eliminado correctamente'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al eliminar: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _vaciarTodosLosPedidos(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Vaciar todos los pedidos?'),
        content: const Text(
          'Esta acción eliminará TODOS los pedidos (reservados, completados y cancelados). Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.darkRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Vaciar Todo'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await AppwritePedidosService.eliminarTodosLosPedidos();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Todos los pedidos han sido eliminados'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al vaciar pedidos: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _vaciarPedidosCompletados(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Vaciar pedidos completados?'),
        content: const Text(
          'Esta acción eliminará todos los pedidos completados. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.greenSuccess,
              foregroundColor: Colors.white,
            ),
            child: const Text('Vaciar Completados'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await AppwritePedidosService.eliminarPedidosPorEstado(
        EstadoPedido.completado,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedidos completados eliminados'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al vaciar pedidos: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _vaciarPedidosCancelados(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Vaciar pedidos cancelados?'),
        content: const Text(
          'Esta acción eliminará todos los pedidos cancelados. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.darkRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Vaciar Cancelados'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await AppwritePedidosService.eliminarPedidosPorEstado(
        EstadoPedido.cancelado,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedidos cancelados eliminados'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al vaciar pedidos: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Widget _buildPagosPendientesList() {
    return FutureBuilder<List<Pedido>>(
      future: AppwritePedidosService.obtenerPagosPendientes(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 64,
                  color: AppTheme.darkRed,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error al cargar pagos: ${snapshot.error}',
                  style: TextStyle(color: AppTheme.darkRed),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 64,
                  color: AppTheme.greenSuccess,
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay pagos pendientes de verificación',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 18),
                ),
                const SizedBox(height: 8),
                Text(
                  'Todos los pagos han sido verificados',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 14),
                ),
              ],
            ),
          );
        }

        final pagosPendientes = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pagosPendientes.length,
            itemBuilder: (context, index) {
              final pedido = pagosPendientes[index];
              return _buildPagoPendienteCard(context, pedido);
            },
          ),
        );
      },
    );
  }

  Widget _buildPagoPendienteCard(BuildContext context, Pedido pedido) {
    final formatter = DateFormat('dd/MM/yyyy HH:mm');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryYellow, width: 2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryYellow.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.payment_outlined,
            color: AppTheme.primaryYellow,
            size: 24,
          ),
        ),
        title: Text(
          'Pedido #${pedido.id.substring(pedido.id.length - 6)}',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppTheme.textDark,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              formatter.format(pedido.fechaCreacion),
              style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
            ),
            if (pedido.clienteNombre != null) ...[
              const SizedBox(height: 2),
              Text(
                'Cliente: ${pedido.clienteNombre}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (pedido.fechaConfirmacionPago != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.greenSuccess.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 12,
                      color: AppTheme.greenSuccess,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Confirmó: ${formatter.format(pedido.fechaConfirmacionPago!)}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.greenSuccess,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bs. ${pedido.total.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryRed,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Pendiente',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryYellow,
                ),
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.primaryYellow, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: AppTheme.primaryYellow,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '⚠️ Pago Pendiente de Verificación',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryYellow,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'El cliente confirmó que pagó el ${pedido.fechaConfirmacionPago != null ? formatter.format(pedido.fechaConfirmacionPago!) : "N/A"}. '
                        'Por favor, verifica en tu banco si el pago llegó correctamente.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildInfoRow('Cliente', pedido.clienteNombre ?? 'Invitado'),
                if (pedido.clienteTelefono != null)
                  _buildInfoRow('Teléfono', pedido.clienteTelefono!),
                _buildInfoRow(
                  'Total',
                  'Bs. ${pedido.total.toStringAsFixed(2)}',
                ),
                if (pedido.fechaConfirmacionPago != null)
                  _buildInfoRow(
                    'Cliente confirmó',
                    formatter.format(pedido.fechaConfirmacionPago!),
                  ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Productos:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                ...pedido.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.producto.nombre} x${item.cantidad}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          'Bs. ${item.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _verificarPago(context, pedido.id, true),
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: const Text('Pago Verificado'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.greenSuccess,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _verificarPago(context, pedido.id, false),
                        icon: const Icon(Icons.cancel, size: 18),
                        label: const Text('No Llegó el Pago'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.darkRed,
                          side: const BorderSide(color: AppTheme.darkRed),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _verificarPago(
    BuildContext context,
    String pedidoId,
    bool pagoRecibido,
  ) async {
    String? observaciones;

    if (!pagoRecibido) {
      final observacionesController = TextEditingController();
      final resultado = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Pago No Recibido'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'El cliente confirmó el pago pero no llegó a tu banco. '
                'Puedes agregar observaciones:',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: observacionesController,
                decoration: const InputDecoration(
                  labelText: 'Observaciones (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, observacionesController.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.darkRed,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );

      if (resultado == null) return;
      observaciones = resultado.isEmpty ? null : resultado;
    }

    try {
      await AppwritePedidosService.verificarPagoAdmin(
        pedidoId,
        pagoRecibido,
        observaciones: observaciones,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              pagoRecibido
                  ? 'Pago marcado como verificado'
                  : 'Pago marcado como no recibido',
            ),
            backgroundColor: pagoRecibido
                ? AppTheme.greenSuccess
                : AppTheme.darkRed,
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al verificar pago: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }
}
