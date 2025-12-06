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
      print('⚠️ Error inicializando Appwrite: $e');
    }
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
        body: const Center(
          child: CircularProgressIndicator(),
        ),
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
          _buildPedidosList(EstadoPedido.reservado),
          _buildPedidosList(EstadoPedido.completado),
          _buildPedidosList(EstadoPedido.cancelado),
        ],
      ),
    );
  }

  Widget _buildPedidosList(EstadoPedido estado) {
    return FutureBuilder<List<Pedido>>(
      future: AppwritePedidosService.obtenerPedidos(),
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
                  'Error al cargar pedidos: ${snapshot.error}',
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

        // Filtrar pedidos por estado
        final pedidos = snapshot.data!
            .where((p) => p.estado == estado)
            .toList()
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
                // Información del pedido
                _buildInfoRow(
                  'Método de Pago',
                  pedido.metodoPago == MetodoPago.efectivo
                      ? 'Efectivo en Tienda'
                      : 'Pago por QR',
                ),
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

                // Items del pedido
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

                // Acciones
                Row(
                  children: [
                    if (pedido.estado == EstadoPedido.reservado) ...[
                      Expanded(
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
                      const SizedBox(width: 8),
                    ],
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    // Botón para eliminar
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
}
