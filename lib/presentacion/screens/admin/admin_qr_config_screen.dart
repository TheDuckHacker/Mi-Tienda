import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../config/theme.dart';
import '../../../infrestructure/services/appwrite_service.dart';
import '../../../infrestructure/services/appwrite_qr_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminQrConfigScreen extends StatefulWidget {
  const AdminQrConfigScreen({super.key});

  @override
  State<AdminQrConfigScreen> createState() => _AdminQrConfigScreenState();
}

class _AdminQrConfigScreenState extends State<AdminQrConfigScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _qrUrl;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _verificarQrExistente();
  }

  Future<void> _verificarQrExistente() async {
    setState(() {
      _isChecking = true;
    });

    try {
      await AppwriteService.initialize();
      final existe = await AppwriteQrService.existeQr();
      if (existe && mounted) {
        setState(() {
          _qrUrl = AppwriteQrService.obtenerUrlQr();
          _isChecking = false;
        });
      } else {
        setState(() {
          _isChecking = false;
        });
      }
    } catch (e) {
      print('⚠️ Error verificando QR: $e');
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  Future<void> _seleccionarImagen() async {
    try {
      final XFile? imagen = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (imagen != null) {
        await _subirQr(imagen.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al seleccionar imagen: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _tomarFoto() async {
    try {
      final XFile? imagen = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (imagen != null) {
        await _subirQr(imagen.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al tomar foto: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _subirQr(String rutaLocal) async {
    setState(() {
      _isUploading = true;
    });

    try {
      await AppwriteService.initialize();
      final url = await AppwriteQrService.subirQr(rutaLocal);

      if (mounted) {
        setState(() {
          _qrUrl = url;
          _isUploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text('✅ QR subido correctamente. Se mostrará automáticamente en los pagos por QR.'),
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
          _isUploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir QR: $e'),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _eliminarQr() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar QR?'),
        content: const Text('¿Estás seguro de que quieres eliminar el QR? Los clientes no podrán pagar por QR hasta que subas uno nuevo.'),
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

    setState(() {
      _isLoading = true;
    });

    try {
      await AppwriteQrService.eliminarQr();
      if (mounted) {
        setState(() {
          _qrUrl = null;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR eliminado correctamente'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al eliminar QR: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Configuración de QR',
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
      backgroundColor: AppTheme.backgroundColor,
      body: _isChecking
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Información
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.primaryYellow,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppTheme.primaryRed,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'QR de Pago',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Sube el QR de tu banco para que los clientes puedan pagar automáticamente cuando seleccionen "Pago por QR". El QR se mostrará automáticamente en la factura cuando el cliente no esté reservando productos.',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textDark,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Vista previa del QR
                  if (_qrUrl != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'QR Actual',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.borderColor,
                                width: 2,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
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
                                  child: const Icon(
                                    Icons.error_outline,
                                    size: 48,
                                    color: AppTheme.darkRed,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _isLoading ? null : _eliminarQr,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Eliminar QR'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.darkRed,
                                side: const BorderSide(
                                  color: AppTheme.darkRed,
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Botones para subir QR
                  if (_qrUrl == null || _isUploading) ...[
                    if (_isUploading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.primaryRed,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: _seleccionarImagen,
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Seleccionar de Galería'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton.icon(
                          onPressed: _tomarFoto,
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Tomar Foto'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                            side: const BorderSide(
                              color: AppTheme.primaryRed,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _isUploading ? null : _seleccionarImagen,
                        icon: const Icon(Icons.update_rounded),
                        label: const Text('Actualizar QR'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryYellow,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

