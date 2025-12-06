import 'dart:io';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';

/// Servicio para gestionar el QR del administrador en Appwrite Storage
class AppwriteQrService {
  static const String qrFileName = 'admin_qr.jpg';
  static const String qrFileId = 'admin_qr_payment'; // ID fijo para el QR

  /// Subir QR del administrador
  static Future<String> subirQr(String rutaLocal) async {
    try {
      final file = File(rutaLocal);
      if (!await file.exists()) {
        throw Exception('El archivo no existe: $rutaLocal');
      }

      final bytes = await file.readAsBytes();

      // Intentar eliminar el QR anterior si existe
      try {
        await eliminarQr();
      } catch (e) {
        // Ignorar si no existe
        print('ℹ️ No hay QR anterior para eliminar');
      }

      // Subir nuevo QR
      final response = await AppwriteService.storage.createFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: qrFileId, // Usar ID fijo para que siempre sea el mismo archivo
        file: InputFile.fromBytes(
          bytes: bytes,
          filename: qrFileName,
        ),
        permissions: [
          Permission.read(Role.any()), // Cualquiera puede leer el QR
        ],
      );

      print('✅ QR subido correctamente: ${response.$id}');
      return obtenerUrlQr();
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        // El archivo ya existe, actualizarlo
        try {
          await AppwriteService.storage.deleteFile(
            bucketId: AppwriteConfig.storageBucketId,
            fileId: qrFileId,
          );
          // Intentar subir de nuevo
          return await subirQr(rutaLocal);
        } catch (deleteError) {
          throw Exception('Error actualizando QR: ${deleteError.toString()}');
        }
      }
      throw Exception('Error subiendo QR: ${e.message}');
    } catch (e) {
      throw Exception('Error subiendo QR: $e');
    }
  }

  /// Obtener URL del QR del administrador
  static String obtenerUrlQr() {
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.storageBucketId}/files/$qrFileId/view?project=${AppwriteConfig.projectId}';
  }

  /// Verificar si existe un QR
  static Future<bool> existeQr() async {
    try {
      await AppwriteService.storage.getFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: qrFileId,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Eliminar QR del administrador
  static Future<void> eliminarQr() async {
    try {
      await AppwriteService.storage.deleteFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: qrFileId,
      );
      print('✅ QR eliminado correctamente');
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        // El archivo no existe, no hay problema
        return;
      }
      throw Exception('Error eliminando QR: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando QR: $e');
    }
  }
}

