import 'dart:io';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/producto.dart';

/// Servicio para gestionar productos en Appwrite
class AppwriteProductosService {
  /// Cargar todos los productos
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
        // La colección no existe o está vacía
        return [];
      }
      throw Exception('Error cargando productos: ${e.message}');
    } catch (e) {
      throw Exception('Error cargando productos: $e');
    }
  }

  /// Agregar un nuevo producto
  static Future<Producto> agregarProducto(
    Producto producto, {
    String? imagenLocal,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      // Si hay imagen local, subirla a Appwrite Storage
      if (imagenLocal != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenLocal);
          print('✅ Imagen subida correctamente: $imagenUrl');
        } catch (e) {
          print('⚠️ No se pudo subir imagen a Storage: $e');
          // Si es un error de autorización, lanzar el error para que se muestre al usuario
          if (e.toString().contains('permisos') ||
              e.toString().contains('autenticado')) {
            rethrow;
          }
          // Para otros errores, continuar con la URL original o placeholder
          imagenUrl = producto.imagen.isNotEmpty
              ? producto.imagen
              : 'https://via.placeholder.com/400';
        }
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id'); // Appwrite genera el ID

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

  /// Actualizar un producto existente
  static Future<Producto> actualizarProducto(
    Producto producto, {
    String? imagenLocal,
  }) async {
    try {
      String imagenUrl = producto.imagen;

      // Si hay imagen local, subirla a Appwrite Storage
      if (imagenLocal != null) {
        try {
          imagenUrl = await _subirImagen(producto.id, imagenLocal);
        } catch (e) {
          print('⚠️ No se pudo subir imagen a Storage: $e');
        }
      }

      final productoConImagen = producto.copyWith(imagen: imagenUrl);
      final productoJson = productoConImagen.toJson();
      productoJson.remove('id'); // No incluir ID en el update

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

  /// Eliminar un producto
  static Future<void> eliminarProducto(String productoId) async {
    try {
      await AppwriteService.databases.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        documentId: productoId,
      );

      // Intentar eliminar imagen de Storage
      try {
        await _eliminarImagen(productoId);
      } catch (e) {
        // Ignorar si no existe la imagen
        print('⚠️ No se pudo eliminar imagen: $e');
      }
    } on AppwriteException catch (e) {
      throw Exception('Error eliminando producto: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando producto: $e');
    }
  }

  /// Subir imagen a Appwrite Storage
  static Future<String> _subirImagen(
    String productoId,
    String rutaLocal,
  ) async {
    try {
      // Verificar que el usuario esté autenticado
      try {
        await AppwriteService.account.get();
      } catch (e) {
        throw Exception(
          'Debes estar autenticado para subir imágenes. Por favor, inicia sesión.',
        );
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
          Permission.write(
            Role.users(),
          ), // Permitir escritura a usuarios autenticados
        ],
      );

      // Obtener URL de la imagen
      return _obtenerUrlImagen(response.$id);
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw Exception(
          'No tienes permisos para subir imágenes. Verifica que estés autenticado como administrador.',
        );
      } else if (e.code == 404) {
        throw Exception(
          'El bucket de almacenamiento no existe. Verifica la configuración.',
        );
      } else {
        throw Exception('Error de Appwrite al subir imagen: ${e.message}');
      }
    } catch (e) {
      if (e.toString().contains('autenticado')) {
        rethrow; // Re-lanzar errores de autenticación sin modificar
      }
      throw Exception('Error subiendo imagen: $e');
    }
  }

  /// Obtener URL de una imagen
  static String _obtenerUrlImagen(String fileId) {
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.storageBucketId}/files/$fileId/view?project=${AppwriteConfig.projectId}';
  }

  /// Eliminar imagen de Appwrite Storage
  static Future<void> _eliminarImagen(String productoId) async {
    try {
      // Listar archivos en el bucket para encontrar el archivo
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
      // Ignorar errores al eliminar imágenes
      print('⚠️ Error eliminando imagen: $e');
    }
  }
}
