import 'dart:typed_data';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/producto.dart';
import '../infrastructure/services/gemini_service.dart';
import '../infrastructure/services/appwrite_productos_service.dart';
import 'auth_provider.dart';

part 'productos_provider.g.dart';

@riverpod
class Productos extends _$Productos {
  @override
  Future<List<Producto>> build() async {
    // El catálogo depende del negocio: se recarga al cambiar de tienda.
    ref.watch(authProvider);
    try {
      final productos = await AppwriteProductosService.cargarProductos();
      return productos;
    } catch (e) {
      return [];
    }
  }

  Future<void> agregarProducto(Producto producto, {Uint8List? imagenBytes}) async {
    try {
      await AppwriteProductosService.agregarProducto(
        producto,
        imagenBytes: imagenBytes,
      );
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al agregar producto: $e');
    }
  }

  Future<void> actualizarProducto(
    Producto producto, {
    Uint8List? imagenBytes,
  }) async {
    try {
      await AppwriteProductosService.actualizarProducto(
        producto,
        imagenBytes: imagenBytes,
      );
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al actualizar producto: $e');
    }
  }

  Future<void> eliminarProducto(String productoId) async {
    try {
      await AppwriteProductosService.eliminarProducto(productoId);
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al eliminar producto: $e');
    }
  }

}

// GeminiService se instancia una vez por ciclo de vida del provider
@riverpod
Future<Map<String, dynamic>> precioGemini(
  Ref ref,
  String nombreProducto,
) async {
  final service = GeminiService();
  return await service.consultarPrecio(nombreProducto);
}
