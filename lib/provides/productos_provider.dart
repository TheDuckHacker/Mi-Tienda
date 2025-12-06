import 'dart:async';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/producto.dart';
import '../infrestructure/services/gemini_service.dart';
import '../infrestructure/services/appwrite_service.dart';
import '../infrestructure/services/appwrite_productos_service.dart';

part 'productos_provider.g.dart';

@riverpod
class Productos extends _$Productos {
  bool _appwriteInicializado = false;

  @override
  Future<List<Producto>> build() async {
    // Inicializar Appwrite solo una vez
    if (!_appwriteInicializado) {
      _appwriteInicializado = true;
      try {
        await AppwriteService.initialize();
      } catch (e) {
        print('⚠️ Error inicializando Appwrite: $e');
        // Continuar con productos locales
      }
    }

    // Intentar cargar desde Appwrite
    try {
      final productos = await AppwriteProductosService.cargarProductos();
      if (productos.isNotEmpty) {
        print('📦 Cargados ${productos.length} productos desde Appwrite');
        return productos;
      }
    } catch (e) {
      print('⚠️ Error cargando productos desde Appwrite: $e');
    }

    // Si no hay productos en Appwrite o hay error, retornar lista vacía
    print('📦 No hay productos disponibles en Appwrite');
    return [];
  }

  Future<void> agregarProducto(Producto producto, {String? imagenLocal}) async {
    try {
      await AppwriteProductosService.agregarProducto(
        producto,
        imagenLocal: imagenLocal,
      );
      // Refrescar el estado
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al agregar producto: $e');
    }
  }

  Future<void> actualizarProducto(
    Producto producto, {
    String? imagenLocal,
  }) async {
    try {
      await AppwriteProductosService.actualizarProducto(
        producto,
        imagenLocal: imagenLocal,
      );
      // Refrescar el estado
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al actualizar producto: $e');
    }
  }

  Future<void> eliminarProducto(String productoId) async {
    try {
      await AppwriteProductosService.eliminarProducto(productoId);
      // Refrescar el estado
      ref.invalidateSelf();
    } catch (e) {
      throw Exception('Error al eliminar producto: $e');
    }
  }

  List<Producto> buscarProductos(String query, List<Producto> productos) {
    if (query.isEmpty) return productos;
    final queryLower = query.toLowerCase();
    return productos.where((producto) {
      return producto.nombre.toLowerCase().contains(queryLower) ||
          producto.descripcion.toLowerCase().contains(queryLower) ||
          producto.categoria.toLowerCase().contains(queryLower);
    }).toList();
  }

  List<Producto> productosPorCategoria(
    String categoria,
    List<Producto> productos,
  ) {
    return productos
        .where((producto) => producto.categoria == categoria)
        .toList();
  }

  List<String> categorias(List<Producto> productos) {
    return productos.map((p) => p.categoria).toSet().toList();
  }
}

@riverpod
Future<Map<String, dynamic>> precioGemini(
  Ref ref,
  String nombreProducto,
) async {
  // Usa la configuración de Gemini
  final service = GeminiService();
  return await service.consultarPrecio(nombreProducto);
}
