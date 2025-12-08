import 'dart:io';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/producto.dart';

class AppwriteProductosService {
  static Future<List<Producto>> cargarProductos() async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
      );

      return response.documents.map((doc) {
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
    String? imagenLocal,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      if (imagenLocal != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenLocal);
        } catch (e) {
          if (e.toString().contains('permisos') ||
              e.toString().contains('autenticado')) {
            rethrow;
          }
          imagenUrl = producto.imagen.isNotEmpty
              ? producto.imagen
              : 'https://via.placeholder.com/400';
        }
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id');

      await AppwriteService.databases.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        documentId: ID.unique(),
        data: productoJson,
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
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
    String? imagenLocal,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      if (imagenLocal != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenLocal);
        } catch (e) {}
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id');

      await AppwriteService.databases.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        documentId: producto.id,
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
      await AppwriteService.databases.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        documentId: productoId,
      );

      try {
        await _eliminarImagen(productoId);
      } catch (e) {}
    } on AppwriteException catch (e) {
      throw Exception('Error eliminando producto: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando producto: $e');
    }
  }

  static Future<String> _subirImagen(
    String productoId,
    String rutaLocal,
  ) async {
    try {
      try {
        await AppwriteService.account.get();
      } catch (e) {
        throw Exception('Debes estar autenticado para subir imágenes.');
      }

      final file = File(rutaLocal);
      if (!await file.exists()) {
        throw Exception('El archivo de imagen no existe');
      }

      final bytes = await file.readAsBytes();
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
    } catch (e) {}
  }
}
