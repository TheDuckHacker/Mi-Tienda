import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../provides/carrito_provider.dart';
import '../../provides/auth_provider.dart';
import '../../config/models/pedido.dart';
import '../../infrestructure/services/appwrite_service.dart';
import '../../infrestructure/services/appwrite_pedidos_service.dart';
import 'factura_screen.dart';

class CarritoScreen extends ConsumerStatefulWidget {
  const CarritoScreen({super.key});

  @override
  ConsumerState<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends ConsumerState<CarritoScreen> {
  MetodoPago _metodoPago = MetodoPago.efectivo;
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  bool _appwriteInicializado = false;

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
          _appwriteInicializado = true;
        });
      }
    } catch (e) {
      print('⚠️ Error inicializando Appwrite: $e');
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _telefonoController.dispose();
    super.dispose();
  }

  Future<void> _realizarPedido() async {
    final carrito = ref.read(carritoProvider);
    final usuario = ref.read(authProvider);
    final esInvitado = usuario == null || usuario.email.isEmpty;

    if (carrito.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El carrito está vacío'),
          backgroundColor: AppTheme.darkRed,
        ),
      );
      return;
    }

    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingresa tu nombre'),
          backgroundColor: AppTheme.darkRed,
        ),
      );
      return;
    }

    if (esInvitado) {
      final continuar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.primaryYellow,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '⚠️ Advertencia',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estás comprando como invitado. Ten en cuenta:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text('• No se guardarán tus comprobantes de pago'),
              SizedBox(height: 8),
              Text('• No se guardará el historial de tus pedidos'),
              SizedBox(height: 8),
              Text('• No podrás ver tus pedidos cancelados'),
              SizedBox(height: 16),
              Text(
                '💡 Recomendación: Toma una captura de pantalla de tu pedido antes de continuar.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryRed,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Para guardar tus pedidos, inicia sesión o regístrate.',
                style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                foregroundColor: Colors.white,
              ),
              child: const Text('Continuar de todas formas'),
            ),
          ],
        ),
      );

      if (continuar != true) {
        return; // El usuario canceló
      }
    }

    final total = ref.read(carritoTotalProvider);
    final ahora = DateTime.now();

    // TODOS los pedidos inician como RESERVADOS
    // - Pago en efectivo: se mantiene RESERVADO hasta que el admin lo marque como COMPLETADO
    // - Pago por QR: se mantiene RESERVADO hasta que:
    //   1. El cliente confirme el pago (pagoConfirmado = true)
    //   2. El administrador verifique el pago (pagoVerificadoPorAdmin = true)
    //   3. El administrador lo marque como COMPLETADO
    // Solo el administrador puede cambiar el estado a COMPLETADO
    final estado = EstadoPedido.reservado;

    // Solo los pagos en efectivo tienen fecha límite de recogida
    final fechaLimiteRecogida = _metodoPago == MetodoPago.efectivo
        ? ahora.add(const Duration(hours: 1, minutes: 30)) // 1.5 horas
        : null;

    final pedido = Pedido(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      items: carrito,
      total: total,
      metodoPago: _metodoPago,
      estado: estado,
      fechaCreacion: ahora,
      fechaLimiteRecogida: fechaLimiteRecogida,
      clienteNombre: nombre,
      clienteTelefono: _telefonoController.text.trim().isEmpty
          ? null
          : _telefonoController.text.trim(),
      clienteId: usuario?.id, // Guardar ID del usuario si está registrado
    );

    Pedido pedidoFinal = pedido;
    
    if (_appwriteInicializado) {
      try {
        // Crear el pedido en Appwrite y obtener el pedido con el ID real
        pedidoFinal = await AppwritePedidosService.crearPedido(pedido);
        print('✅ Pedido creado en Appwrite con ID: ${pedidoFinal.id}');
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al guardar el pedido: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
        return; // No continuar si no se pudo guardar
      }
    }

    ref.read(carritoProvider.notifier).limpiarCarrito();

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => FacturaScreen(pedido: pedidoFinal)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = ref.watch(carritoProvider);
    final total = ref.watch(carritoTotalProvider);
    final usuario = ref.watch(authProvider);

    if (usuario?.nombre != null &&
        usuario!.nombre!.isNotEmpty &&
        _nombreController.text.isEmpty &&
        mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _nombreController.text = usuario.nombre!;
        }
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        title: const Text(
          'Carrito de Compras',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: AppTheme.textDark,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppTheme.textDark,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: carrito.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tu carrito está vacío',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '¡Agrega algunos productos para empezar!',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resumen del Pedido',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          ...carrito.map(
                            (item) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.producto.nombre} x${item.cantidad}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    'Bs. ${item.subtotal.toStringAsFixed(2)}',
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(
                            height: 30,
                            color: AppTheme.borderColor,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                'Bs. ${total.toStringAsFixed(2)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: AppTheme.primaryRed,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Información de Contacto',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nombreController,
                            decoration: InputDecoration(
                              labelText: 'Nombre *',
                              hintText: 'Tu nombre',
                              prefixIcon: const Icon(
                                Icons.person_outline_rounded,
                              ),
                              filled: true,
                              fillColor:
                                  usuario?.nombre != null &&
                                      usuario!.nombre!.isNotEmpty
                                  ? AppTheme.primaryYellow.withValues(
                                      alpha: 0.1,
                                    )
                                  : AppTheme.backgroundColor,
                            ),
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _telefonoController,
                            decoration: const InputDecoration(
                              labelText: 'Teléfono',
                              hintText: 'Tu número de teléfono (opcional)',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Método de Pago',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          RadioListTile<MetodoPago>(
                            title: const Row(
                              children: [
                                Icon(
                                  Icons.money_rounded,
                                  color: AppTheme.greenSuccess,
                                ),
                                SizedBox(width: 8),
                                Expanded(child: Text('Efectivo en Tienda')),
                              ],
                            ),
                            subtitle: const Padding(
                              padding: EdgeInsets.only(left: 32, top: 4),
                              child: Text(
                                'Tu pedido quedará RESERVADO. Debes recogerlo en máximo 1 hora y media (productos perecederos).',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            value: MetodoPago.efectivo,
                            groupValue: _metodoPago,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _metodoPago = value;
                                });
                              }
                            },
                            activeColor: AppTheme.primaryRed,
                            contentPadding: EdgeInsets.zero,
                          ),
                          const Divider(color: AppTheme.borderColor),
                          RadioListTile<MetodoPago>(
                            title: const Row(
                              children: [
                                Icon(
                                  Icons.qr_code_rounded,
                                  color: AppTheme.primaryYellow,
                                ),
                                SizedBox(width: 8),
                                Expanded(child: Text('Pago por QR')),
                              ],
                            ),
                            subtitle: const Padding(
                              padding: EdgeInsets.only(left: 32, top: 4),
                              child: Text(
                                'Tu pedido quedará COMPLETADO al instante. Puedes recogerlo en cualquier momento.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            value: MetodoPago.qr,
                            groupValue: _metodoPago,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _metodoPago = value;
                                });
                              }
                            },
                            activeColor: AppTheme.primaryRed,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _realizarPedido,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 22,
                      ),
                      label: Text(
                        'Confirmar Pedido - Bs. ${total.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        shadowColor: AppTheme.primaryRed.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
