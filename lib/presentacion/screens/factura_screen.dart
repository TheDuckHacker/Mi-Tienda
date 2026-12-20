import 'dart:ui' as ui;
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../infrastructure/services/negocio_contexto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/theme.dart';
import '../../config/models/pedido.dart';
import '../../infrastructure/services/appwrite_service.dart';
import '../../infrastructure/services/appwrite_qr_service.dart';
import '../../infrastructure/services/appwrite_pedidos_service.dart';

class FacturaScreen extends StatefulWidget {
  final Pedido pedido;

  const FacturaScreen({super.key, required this.pedido});

  @override
  State<FacturaScreen> createState() => _FacturaScreenState();
}

class _FacturaScreenState extends State<FacturaScreen> {
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  bool _isDownloading = false;
  String? _qrUrl;
  bool _isLoadingQr = false;
  bool _isConfirmandoPago = false;
  Pedido? _pedidoActualizado;

  @override
  void initState() {
    super.initState();
    _pedidoActualizado = widget.pedido;

    if (widget.pedido.metodoPago == MetodoPago.qr &&
        !widget.pedido.pagoConfirmado) {
      _cargarQr();
    }
  }

  Future<void> _confirmarPago() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Pago'),
        content: const Text(
          '¿Ya realizaste el pago escaneando el QR? Al confirmar, el administrador será notificado de tu pago.',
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
            child: const Text('Sí, ya pagué'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() {
      _isConfirmandoPago = true;
    });

    try {
      await AppwriteService.initialize();
      final pedidoConfirmado = await AppwritePedidosService.confirmarPago(
        _pedidoActualizado!.id,
      );

      if (mounted) {
        setState(() {
          _pedidoActualizado = pedidoConfirmado;
          _isConfirmandoPago = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Pago confirmado. El administrador será notificado.',
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.greenSuccess,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConfirmandoPago = false;
        });

        String mensajeError = 'Error al confirmar pago';
        final errorString = e.toString();

        if (errorString.contains('no existe') ||
            errorString.contains('could not be found')) {
          mensajeError =
              'El pedido no se encuentra en la base de datos. '
              'Puede que haya sido eliminado o no se haya creado correctamente.';
        } else if (errorString.contains('ya fue completado')) {
          mensajeError = 'Este pedido ya fue completado anteriormente.';
        } else if (errorString.contains('cancelado')) {
          mensajeError =
              'Este pedido fue cancelado. No se puede confirmar el pago.';
        } else if (errorString.contains('Unknown attribute') ||
            errorString.contains('pagoConfirmado')) {
          mensajeError =
              'Error de configuración: Los campos de pago no están configurados en Appwrite.';
        } else {
          mensajeError = 'Error al confirmar pago: ${e.toString()}';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensajeError),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _cargarQr() async {
    setState(() {
      _isLoadingQr = true;
    });

    try {
      await AppwriteService.initialize();
      final existe = await AppwriteQrService.existeQr();
      if (existe && mounted) {
        setState(() {
          _qrUrl = AppwriteQrService.obtenerUrlQr();
          _isLoadingQr = false;
        });
      } else {
        setState(() {
          _isLoadingQr = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingQr = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Factura de Compra',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: AppTheme.textDark,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, size: 22),
            color: AppTheme.textDark,
            onPressed: _isDownloading ? null : _descargarComprobante,
            tooltip: 'Descargar comprobante',
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded, size: 22),
            color: AppTheme.textDark,
            onPressed: () => _compartirFactura(context),
            tooltip: 'Compartir factura',
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: RepaintBoundary(
          key: _repaintBoundaryKey,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppTheme.elevatedShadow,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        NegocioContexto.actual?.nombre ?? 'Mi Tienda',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Factura #${widget.pedido.id.substring(widget.pedido.id.length - 6)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Información del Pedido',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primaryRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        'Fecha',
                        formatter.format(widget.pedido.fechaCreacion),
                      ),
                      _buildInfoRow(
                        'Método de Pago',
                        widget.pedido.metodoPago == MetodoPago.efectivo
                            ? 'Efectivo'
                            : 'Pago por QR',
                      ),
                      _buildInfoRow(
                        'Estado',
                        _getEstadoText(widget.pedido.estado),
                      ),
                      if (widget.pedido.clienteNombre != null)
                        _buildInfoRow('Cliente', widget.pedido.clienteNombre!),
                      if (widget.pedido.clienteTelefono != null)
                        _buildInfoRow(
                          'Teléfono',
                          widget.pedido.clienteTelefono!,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detalle de Productos',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primaryRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      ...widget.pedido.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.producto.nombre,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${item.cantidad} ${item.producto.unidad} x Bs. ${item.producto.precio.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: AppTheme.textLight,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Bs. ${item.subtotal.toStringAsFixed(2)}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TOTAL',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryYellow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Bs. ${widget.pedido.total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (widget.pedido.esReservado &&
                    widget.pedido.fechaLimiteRecogida != null) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryYellow,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.access_time,
                          color: AppTheme.darkRed,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tu pedido está RESERVADO. Debes recogerlo en la tienda antes de las ${formatter.format(widget.pedido.fechaLimiteRecogida!)} (máximo 1 hora y media - productos perecederos).',
                            style: TextStyle(
                              color: AppTheme.darkRed,
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (widget.pedido.metodoPago == MetodoPago.qr &&
                    !widget.pedido.pagoConfirmado) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primaryRed, width: 2),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.qr_code_rounded,
                              color: AppTheme.primaryRed,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Escanea el QR para pagar',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_isLoadingQr)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppTheme.primaryRed,
                              ),
                            ),
                          )
                        else if (_qrUrl != null)
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.borderColor,
                                width: 2,
                              ),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: CachedNetworkImage(
                              imageUrl: _qrUrl!,
                              width: 250,
                              height: 250,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                width: 250,
                                height: 250,
                                color: AppTheme.backgroundColor,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppTheme.primaryRed,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                width: 250,
                                height: 250,
                                color: AppTheme.backgroundColor,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      size: 48,
                                      color: AppTheme.darkRed,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No se pudo cargar el QR',
                                      style: TextStyle(
                                        color: AppTheme.textLight,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.qr_code_2_outlined,
                                  size: 64,
                                  color: AppTheme.textLight,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'QR no configurado',
                                  style: TextStyle(
                                    color: AppTheme.textLight,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'El administrador debe configurar el QR',
                                  style: TextStyle(
                                    color: AppTheme.textLight,
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          'Total a pagar: Bs. ${_pedidoActualizado!.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (!_pedidoActualizado!.pagoConfirmado)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isConfirmandoPago
                                  ? null
                                  : _confirmarPago,
                              icon: _isConfirmandoPago
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : const Icon(Icons.check_circle_outline),
                              label: Text(
                                _isConfirmandoPago
                                    ? 'Confirmando...'
                                    : 'Confirmar que ya pagué',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.greenSuccess,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.greenSuccess.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.greenSuccess,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: AppTheme.greenSuccess,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pago Confirmado',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.greenSuccess,
                                        ),
                                      ),
                                      if (_pedidoActualizado!
                                              .fechaConfirmacionPago !=
                                          null)
                                        Text(
                                          'Confirmado el ${DateFormat('dd/MM/yyyy HH:mm').format(_pedidoActualizado!.fechaConfirmacionPago!)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textLight,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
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
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  icon: const Icon(Icons.home),
                  label: const Text('Volver al Inicio'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: AppTheme.primaryRed, width: 2),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isDownloading ? null : _descargarComprobante,
                  icon: _isDownloading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(_isDownloading ? 'Descargando...' : 'Descargar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _getEstadoText(EstadoPedido estado) {
    switch (estado) {
      case EstadoPedido.reservado:
        return 'Reservado';
      case EstadoPedido.completado:
        return 'Completado';
      case EstadoPedido.cancelado:
        return 'Cancelado';
    }
  }

  Future<void> _descargarComprobante() async {
    setState(() {
      _isDownloading = true;
    });

    try {
      await Future.delayed(const Duration(milliseconds: 500));

      final RenderRepaintBoundary? repaintBoundary =
          _repaintBoundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;

      if (repaintBoundary == null) {
        throw Exception('No se pudo encontrar el widget para capturar');
      }

      final ui.Image image = await repaintBoundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      final Uint8List? imageBytes = byteData?.buffer.asUint8List();

      if (imageBytes == null) {
        throw Exception('No se pudo convertir la imagen a bytes');
      }

      final fileName =
          'Comprobante_El_Jichi_${widget.pedido.id.substring(widget.pedido.id.length - 6)}_${DateTime.now().millisecondsSinceEpoch}.png';

      final XFile xFile;
      if (kIsWeb) {
        xFile = XFile.fromData(
          imageBytes,
          name: fileName,
          mimeType: 'image/png',
        );
      } else {
        final directory = await getTemporaryDirectory();
        final filePath = '${directory.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(imageBytes);
        xFile = XFile(filePath);
      }

      await Share.shareXFiles(
        [xFile],
        text: 'Comprobante de compra - Mi Tienda',
        subject:
            'Comprobante #${widget.pedido.id.substring(widget.pedido.id.length - 6)}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Comprobante listo para compartir/guardar. Selecciona "Guardar" o "Galería" en el menú.',
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.greenSuccess,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al descargar: ${e.toString()}'),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  void _compartirFactura(BuildContext context) {
    final factura =
        '''
═══════════════════════════════════
    MI TIENDA
═══════════════════════════════════
Factura #${widget.pedido.id.substring(widget.pedido.id.length - 6)}
Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(widget.pedido.fechaCreacion)}
Método de Pago: ${widget.pedido.metodoPago == MetodoPago.efectivo ? 'Efectivo' : 'QR'}
═══════════════════════════════════
PRODUCTOS:
${widget.pedido.items.map((item) => '${item.producto.nombre} x${item.cantidad} - Bs. ${item.subtotal.toStringAsFixed(2)}').join('\n')}
═══════════════════════════════════
TOTAL: Bs. ${widget.pedido.total.toStringAsFixed(2)}
═══════════════════════════════════
''';

    Clipboard.setData(ClipboardData(text: factura));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Factura copiada al portapapeles'),
        backgroundColor: AppTheme.greenSuccess,
      ),
    );
  }
}
