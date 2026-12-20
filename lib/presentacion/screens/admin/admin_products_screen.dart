import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../config/theme.dart';
import '../../../provides/productos_provider.dart';
import '../../../provides/auth_provider.dart';
import '../../../config/models/producto.dart';
import '../../../erp/erp_api.dart';
import '../login_screen.dart';

class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() =>
      _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _precioController = TextEditingController();
  final _stockController = TextEditingController();
  final _costoController = TextEditingController();
  final _stockMinimoController = TextEditingController();
  final _codigoBarrasController = TextEditingController();
  final _precioMayorController = TextEditingController();
  final _cantidadMayorController = TextEditingController();
  final _unidadController = TextEditingController();
  final _categoriaController = TextEditingController();
  final _imagenController = TextEditingController();
  final _nuevaCategoriaController = TextEditingController();
  Uint8List? _imagenBytes;
  final ImagePicker _picker = ImagePicker();
  Producto? _productoEditando;
  double? _costoOriginal; // costo privado que tenía el producto al abrirlo
  String? _categoriaSeleccionada;
  final Set<String> _categoriasExistentes = {};

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _stockController.dispose();
    _costoController.dispose();
    _stockMinimoController.dispose();
    _codigoBarrasController.dispose();
    _precioMayorController.dispose();
    _cantidadMayorController.dispose();
    _unidadController.dispose();
    _categoriaController.dispose();
    _imagenController.dispose();
    _nuevaCategoriaController.dispose();
    super.dispose();
  }

  Map<String, List<Producto>> _agruparPorCategoria(List<Producto> productos) {

    productos.sort((a, b) => a.nombre.compareTo(b.nombre));

    final Map<String, List<Producto>> agrupados = {};
    for (var producto in productos) {
      final categoria = producto.categoria.isNotEmpty
          ? producto.categoria
          : 'Sin categoría';
      agrupados.putIfAbsent(categoria, () => []).add(producto);
    }

    final categoriasOrdenadas = agrupados.keys.toList()..sort();
    final Map<String, List<Producto>> resultado = {};
    for (var categoria in categoriasOrdenadas) {
      resultado[categoria] = agrupados[categoria]!;
    }

    return resultado;
  }

  void _actualizarCategorias(List<Producto> productos) {
    _categoriasExistentes.clear();
    for (var producto in productos) {
      if (producto.categoria.isNotEmpty) {
        _categoriasExistentes.add(producto.categoria);
      }
    }
  }

  Future<void> _seleccionarImagen() async {
    final XFile? imagen = await _picker.pickImage(source: ImageSource.gallery);
    if (imagen != null) {
      final bytes = await imagen.readAsBytes();
      setState(() {
        _imagenBytes = bytes;
      });
    }
  }

  void _limpiarFormulario() {
    _nombreController.clear();
    _descripcionController.clear();
    _precioController.clear();
    _stockController.clear();
    _costoController.clear();
    _costoOriginal = null;
    _stockMinimoController.clear();
    _codigoBarrasController.clear();
    _precioMayorController.clear();
    _cantidadMayorController.clear();
    _unidadController.clear();
    _categoriaController.clear();
    _nuevaCategoriaController.clear();
    _imagenController.clear();
    _imagenBytes = null;
    _productoEditando = null;
    _categoriaSeleccionada = null;
  }

  void _editarProducto(Producto producto) {
    setState(() {
      _productoEditando = producto;
      _nombreController.text = producto.nombre;
      _descripcionController.text = producto.descripcion;
      _precioController.text = producto.precio.toString();
      _stockController.text = producto.stock.toString();
      _costoOriginal = null;
      _stockMinimoController.text = producto.stockMinimo == 0 ? '' : producto.stockMinimo.toString();
      _codigoBarrasController.text = producto.codigoBarras;
      _precioMayorController.text = producto.tienePrecioMayor ? producto.precioMayor.toString() : '';
      _cantidadMayorController.text = producto.tienePrecioMayor ? producto.cantidadMayor.toString() : '';
      _unidadController.text = producto.unidad;
      _categoriaController.text = producto.categoria;
      _categoriaSeleccionada = producto.categoria;
      _imagenController.text = producto.imagen;
    });
    _mostrarFormulario();
    _cargarCosto(producto.id);
  }

  // El costo es privado: no viaja en el producto, se pide aparte al servidor.
  Future<void> _cargarCosto(String productoId) async {
    try {
      final costos = await ErpApi.costos();
      final costo = costos[productoId];
      if (!mounted || costo == null || _productoEditando?.id != productoId) return;
      _costoOriginal = costo;
      // No pisar lo que el usuario ya haya escrito mientras tanto.
      if (_costoController.text.isEmpty) {
        _costoController.text = costo == 0 ? '' : costo.toString();
      }
    } catch (_) {
      // Sin conexión con el servidor: el campo queda vacío y no se modifica.
    }
  }

  void _mostrarFormulario() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.95,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              children: [

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _productoEditando == null
                                  ? 'Agregar Producto'
                                  : 'Editar Producto',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _productoEditando == null
                                  ? 'Completa los datos del producto'
                                  : 'Modifica la información del producto',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _limpiarFormulario();
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Center(
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: _seleccionarImagen,
                                child: Container(
                                  height: 180,
                                  width: 180,
                                  decoration: BoxDecoration(
                                    color: AppTheme.backgroundColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppTheme.borderColor,
                                      width: 2,
                                    ),
                                    boxShadow: AppTheme.cardShadow,
                                  ),
                                  child: _imagenBytes != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          child: Image.memory(
                                            _imagenBytes!,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : _imagenController.text.isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          child: Image.network(
                                            _imagenController.text,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                                  Icons.image,
                                                  size: 60,
                                                ),
                                          ),
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_photo_alternate_rounded,
                                              size: 60,
                                              color: AppTheme.textLight,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              'Toca para agregar imagen',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.textLight,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              SizedBox(
                                width: double.infinity,
                                child: TextFormField(
                                  controller: _imagenController,
                                  decoration: InputDecoration(
                                    labelText: 'O ingresa URL de imagen',
                                    prefixIcon: const Icon(Icons.link_rounded),
                                    hintText: 'https://...',
                                    filled: true,
                                    fillColor: AppTheme.backgroundColor,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(
                                        color: AppTheme.borderColor,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(
                                        color: AppTheme.borderColor,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(
                                        color: AppTheme.primaryRed,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        Text(
                          'Información del Producto',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildModernTextField(
                          controller: _nombreController,
                          label: 'Nombre del Producto',
                          icon: Icons.shopping_bag_rounded,
                          validator: (value) => value?.isEmpty ?? true
                              ? 'Este campo es requerido'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        _buildModernTextField(
                          controller: _descripcionController,
                          label: 'Descripción',
                          icon: Icons.description_rounded,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 16),

                        _buildModernTextField(
                          controller: _categoriaController,
                          label: 'Categoría',
                          icon: Icons.category_rounded,
                          validator: (value) => value?.isEmpty ?? true
                              ? 'Este campo es requerido'
                              : null,
                        ),
                        const SizedBox(height: 24),

                        Text(
                          'Precio e Inventario',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: _buildModernTextField(
                                controller: _precioController,
                                label: 'Precio (Bs)',
                                icon: Icons.attach_money_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: (value) {
                                  if (value?.isEmpty ?? true) {
                                    return 'Requerido';
                                  }
                                  if (double.tryParse(value!) == null) {
                                    return 'Número inválido';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildModernTextField(
                                controller: _stockController,
                                label: 'Stock',
                                icon: Icons.inventory_2_rounded,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value?.isEmpty ?? true) {
                                    return 'Requerido';
                                  }
                                  if (int.tryParse(value!) == null) {
                                    return 'Número inválido';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _buildModernTextField(
                          controller: _unidadController,
                          label: 'Unidad (kg, litro, botella, etc.)',
                          icon: Icons.straighten_rounded,
                          validator: (value) => value?.isEmpty ?? true
                              ? 'Este campo es requerido'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: _buildModernTextField(
                                controller: _costoController,
                                label: 'Costo (Bs)',
                                icon: Icons.price_change_outlined,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: (value) {
                                  if ((value ?? '').trim().isEmpty) return null;
                                  return double.tryParse(value!.trim()) == null
                                      ? 'Número inválido'
                                      : null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildModernTextField(
                                controller: _stockMinimoController,
                                label: 'Stock mínimo',
                                icon: Icons.notification_important_outlined,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if ((value ?? '').trim().isEmpty) return null;
                                  return int.tryParse(value!.trim()) == null
                                      ? 'Número inválido'
                                      : null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildModernTextField(
                                controller: _precioMayorController,
                                label: 'Precio por mayor',
                                icon: Icons.sell_outlined,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                validator: (value) {
                                  final t = (value ?? '').trim();
                                  if (t.isEmpty) return null;
                                  final n = double.tryParse(t);
                                  if (n == null || n <= 0) {
                                    return 'Número inválido';
                                  }
                                  final normal = double.tryParse(
                                    _precioController.text.trim(),
                                  );
                                  if (normal != null && n >= normal) {
                                    return 'Menor al precio normal';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildModernTextField(
                                controller: _cantidadMayorController,
                                label: 'Desde cuántas',
                                icon: Icons.inventory_2_outlined,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  final t = (value ?? '').trim();
                                  final conPrecio = _precioMayorController.text
                                      .trim()
                                      .isNotEmpty;
                                  if (t.isEmpty) {
                                    return conPrecio ? 'Pon la cantidad' : null;
                                  }
                                  final n = int.tryParse(t);
                                  return n == null || n < 2 ? 'Mínimo 2' : null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _buildModernTextField(
                          controller: _codigoBarrasController,
                          label: 'Código de barras (opcional)',
                          icon: Icons.qr_code_scanner_rounded,
                        ),
                        const SizedBox(height: 32),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _limpiarFormulario();
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  side: const BorderSide(
                                    color: AppTheme.borderColor,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  'Cancelar',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: _guardarProducto,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryRed,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_rounded, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      _productoEditando == null
                                          ? 'Agregar Producto'
                                          : 'Guardar Cambios',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _guardarProducto() async {
    if (!_formKey.currentState!.validate()) return;

    final imagenUrl = _imagenBytes != null
        ? '' // Se subirá a Storage y se obtendrá la URL
        : _imagenController.text.trim();

    final producto = Producto(
      id:
          _productoEditando?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: _nombreController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      precio: double.parse(_precioController.text),
      stock: int.parse(_stockController.text),
      stockMinimo: int.tryParse(_stockMinimoController.text.trim()) ?? 0,
      codigoBarras: _codigoBarrasController.text.trim(),
      precioMayor: _precioMayorController.text.trim().isEmpty
          ? 0
          : double.parse(_precioMayorController.text.trim()),
      cantidadMayor: _precioMayorController.text.trim().isEmpty
          ? 0
          : int.parse(_cantidadMayorController.text.trim()),
      unidad: _unidadController.text.trim(),
      categoria: _categoriaSeleccionada ?? _categoriaController.text.trim(),
      imagen: imagenUrl,
    );

    final esEdicion = _productoEditando != null;
    bool dialogoAbierto = false;

    try {
      if (mounted) {
        dialogoAbierto = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );
      }

      final productosNotifier = ref.read(productosProvider.notifier);
      final Producto guardado;
      if (!esEdicion) {
        guardado = await productosNotifier.agregarProducto(
          producto,
          imagenBytes: _imagenBytes,
        );
      } else {
        guardado = await productosNotifier.actualizarProducto(
          producto,
          imagenBytes: _imagenBytes,
        );
      }

      // El costo se guarda aparte, en el servidor, para que los clientes no
      // puedan leerlo. Si falla, el producto ya quedó guardado.
      String? avisoCosto;
      final costoNuevo = double.tryParse(
        _costoController.text.trim().replaceAll(',', '.'),
      );
      if (costoNuevo != null && costoNuevo != _costoOriginal) {
        try {
          await ErpApi.fijarCosto(guardado.id, costoNuevo);
        } catch (e) {
          avisoCosto =
              'No se pudo guardar el costo (${e.toString().replaceAll('Exception: ', '')}). Edítalo de nuevo cuando haya conexión.';
        }
      }

      if (mounted) {
        Navigator.pop(context); // Cerrar diálogo de carga
        Navigator.pop(context); // Cerrar formulario
        _limpiarFormulario();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${esEdicion ? 'Producto actualizado correctamente' : 'Producto agregado correctamente'}'
                    '${avisoCosto == null ? '' : '\n$avisoCosto'}',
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
      if (mounted && dialogoAbierto) {
        Navigator.pop(context); // Cerrar diálogo de carga

        String mensajeError = e.toString();
        if (mensajeError.contains('permisos') || mensajeError.contains('autenticado')) {
          mensajeError = 'No tienes permisos para subir imágenes.\n'
              'Verifica que estés autenticado como administrador.';
        } else if (mensajeError.contains('401') || mensajeError.contains('unauthorized')) {
          mensajeError = 'Error de autorización.\n'
              'Por favor, cierra sesión y vuelve a iniciar sesión como administrador.';
        } else if (mensajeError.contains('bucket') || mensajeError.contains('Storage')) {
          mensajeError = 'Error de configuración del almacenamiento.\n'
              'Contacta al administrador del sistema.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    mensajeError.replaceAll('Exception: ', ''),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 22),
        filled: true,
        fillColor: AppTheme.backgroundColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.primaryRed, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.darkRed, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.darkRed, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }

  Future<void> _eliminarProducto(Producto producto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Producto'),
        content: Text('¿Estás seguro de eliminar "${producto.nombre}"?'),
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

    if (confirmar == true) {
      try {
        await ref
            .read(productosProvider.notifier)
            .eliminarProducto(producto.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Producto eliminado'),
              backgroundColor: AppTheme.primaryYellow,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productos = ref.watch(productosProvider);
    final usuario = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Administración de Productos',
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
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: productos.when(
        data: (listaProductos) => Column(
          children: [

            Container(
              padding: const EdgeInsets.all(16),
              color: AppTheme.primaryYellow.withValues(alpha: 0.2),
              child: Row(
                children: [
                  const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppTheme.primaryRed,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Administrador: ${usuario?.nombre ?? usuario?.email ?? "Invitado"}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            Expanded(
              child: listaProductos.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2,
                            size: 64,
                            color: AppTheme.iconMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No hay productos',
                            style: TextStyle(color: AppTheme.textLight),
                          ),
                          const SizedBox(height: 8),
                          const Text('Agrega tu primer producto'),
                        ],
                      ),
                    )
                  : Builder(
                      builder: (context) {
                        _actualizarCategorias(listaProductos);
                        final productosAgrupados = _agruparPorCategoria(
                          listaProductos,
                        );
                        final categorias = productosAgrupados.keys.toList();

                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: categorias.length,
                          itemBuilder: (context, categoriaIndex) {
                            final categoria = categorias[categoriaIndex];
                            final productos = productosAgrupados[categoria]!;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                Padding(
                                  padding: EdgeInsets.only(
                                    top: categoriaIndex > 0 ? 24 : 0,
                                    bottom: 12,
                                    left: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.category_rounded,
                                        size: 20,
                                        color: AppTheme.primaryRed,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        categoria,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textDark,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryRed.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          '${productos.length}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryRed,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                ...productos.map(
                                  (producto) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    elevation: 1,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                      leading: CircleAvatar(
                                        radius: 28,
                                        backgroundImage:
                                            producto.imagen.isNotEmpty &&
                                                producto.imagen.startsWith(
                                                  'http',
                                                )
                                            ? NetworkImage(producto.imagen)
                                            : null,
                                        backgroundColor:
                                            AppTheme.backgroundColor,
                                        child:
                                            producto.imagen.isEmpty ||
                                                !producto.imagen.startsWith(
                                                  'http',
                                                )
                                            ? Icon(
                                                Icons.shopping_bag_rounded,
                                                color: AppTheme.primaryRed,
                                              )
                                            : null,
                                      ),
                                      title: Text(
                                        producto.nombre,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${producto.precio.toStringAsFixed(1)} Bs/${producto.unidad} - Stock: ${producto.stock}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textLight,
                                        ),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.edit_rounded,
                                            ),
                                            color: AppTheme.primaryYellow,
                                            iconSize: 22,
                                            onPressed: () =>
                                                _editarProducto(producto),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_rounded,
                                            ),
                                            color: AppTheme.darkRed,
                                            iconSize: 22,
                                            onPressed: () =>
                                                _eliminarProducto(producto),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: AppTheme.darkRed),
              const SizedBox(height: 16),
              Text('Error: $error'),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _limpiarFormulario();
          _mostrarFormulario();
        },
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        elevation: 4,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
