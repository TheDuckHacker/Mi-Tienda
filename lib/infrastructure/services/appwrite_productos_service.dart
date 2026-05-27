import 'dart:typed_data';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/producto.dart';

class AppwriteProductosService {
  static Future<List<Producto>> cargarProductos() async {
    try {
      final response = await AppwriteService.tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.productosCollectionId,
      );

      return response.rows.map((doc) {
        final data = Map<String, dynamic>.from(doc.data);
        data['id'] = doc.$id;
        return Producto.fromJson(data);
      }).toList();
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        return [];
      }
      throw Exception('Error cargando productos: ${e.message}');
    } catch (e) {
      throw Exception('Error cargando productos: $e');
    }
  }

  static Future<Producto> agregarProducto(
    Producto producto, {
    Uint8List? imagenBytes,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      if (imagenBytes != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenBytes);
        } catch (e) {
          if (e.toString().contains('permisos') ||
              e.toString().contains('autenticado')) {
            rethrow;
          }
          imagenUrl = producto.imagen.isNotEmpty ? producto.imagen : '';
        }
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id');

      await AppwriteService.tablesDB.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.productosCollectionId,
        rowId: ID.unique(),
        data: productoJson,
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.users()),
        ],
      );

      return productoConImagen;
    } on AppwriteException catch (e) {
      throw Exception('Error agregando producto: ${e.message}');
    } catch (e) {
      throw Exception('Error agregando producto: $e');
    }
  }

  static Future<Producto> actualizarProducto(
    Producto producto, {
    Uint8List? imagenBytes,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      if (imagenBytes != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenBytes);
        } catch (e) {
          // mantener la imagen actual si falla la subida
        }
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id');

      await AppwriteService.tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.productosCollectionId,
        rowId: producto.id,
        data: productoJson,
      );

      return productoConImagen;
    } on AppwriteException catch (e) {
      throw Exception('Error actualizando producto: ${e.message}');
    } catch (e) {
      throw Exception('Error actualizando producto: $e');
    }
  }

  static Future<void> eliminarProducto(String productoId) async {
    try {
      await AppwriteService.tablesDB.deleteRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.productosCollectionId,
        rowId: productoId,
      );

      try {
        await _eliminarImagen(productoId);
      } catch (e) {
        // La imagen puede no existir; el producto ya quedó eliminado.
      }
    } on AppwriteException catch (e) {
      throw Exception('Error eliminando producto: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando producto: $e');
    }
  }

  static Future<String> _subirImagen(
    String productoId,
    Uint8List bytes,
  ) async {
    try {
      try {
        await AppwriteService.account.get();
      } catch (e) {
        throw Exception('Debes estar autenticado para subir imágenes.');
      }

      final nombreArchivo = 'productos/$productoId.jpg';

      final response = await AppwriteService.storage.createFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: ID.unique(),
        file: InputFile.fromBytes(bytes: bytes, filename: nombreArchivo),
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.users()),
        ],
      );

      return _obtenerUrlImagen(response.$id);
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw Exception('No tienes permisos para subir imágenes.');
      } else if (e.code == 404) {
        throw Exception('El bucket de almacenamiento no existe.');
      } else {
        throw Exception('Error de Appwrite al subir imagen: ${e.message}');
      }
    } catch (e) {
      if (e.toString().contains('autenticado')) {
        rethrow;
      }
      throw Exception('Error subiendo imagen: $e');
    }
  }

  static String _obtenerUrlImagen(String fileId) {
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.storageBucketId}/files/$fileId/view?project=${AppwriteConfig.projectId}';
  }

  static Future<void> _eliminarImagen(String productoId) async {
    try {
      final files = await AppwriteService.storage.listFiles(
        bucketId: AppwriteConfig.storageBucketId,
        queries: [Query.search('name', productoId)],
      );

      for (final file in files.files) {
        await AppwriteService.storage.deleteFile(
          bucketId: AppwriteConfig.storageBucketId,
          fileId: file.$id,
        );
      }
    } catch (e) {
      // Best-effort: ignoramos si algún archivo de imagen ya no existe.
    }
  }
}
