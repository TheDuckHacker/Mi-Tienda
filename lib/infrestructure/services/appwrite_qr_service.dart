import 'dart:io';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';

class AppwriteQrService {
  static const String qrFileName = 'admin_qr.jpg';
  static const String qrFileId = 'admin_qr_payment';

  static Future<String> subirQr(String rutaLocal) async {
    final file = File(rutaLocal);

    try {
      if (!await file.exists()) {
        throw Exception('El archivo no existe: $rutaLocal');
      }

      final bytes = await file.readAsBytes();

      // Eliminar archivo previo si existe antes de subir
      await eliminarQr();

      await AppwriteService.storage.createFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: qrFileId,
        file: InputFile.fromBytes(bytes: bytes, filename: qrFileName),
        permissions: [Permission.read(Role.any())],
      );

      return obtenerUrlQr();
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        // Si aún hay conflicto, forzar borrado directo y resubir sin recursión
        try {
          await AppwriteService.storage.deleteFile(
            bucketId: AppwriteConfig.storageBucketId,
            fileId: qrFileId,
          );
          final bytes = await file.readAsBytes();
          await AppwriteService.storage.createFile(
            bucketId: AppwriteConfig.storageBucketId,
            fileId: qrFileId,
            file: InputFile.fromBytes(bytes: bytes, filename: qrFileName),
            permissions: [Permission.read(Role.any())],
          );
          return obtenerUrlQr();
        } catch (deleteError) {
          throw Exception('Error actualizando QR: ${deleteError.toString()}');
        }
      }
      throw Exception('Error subiendo QR: ${e.message}');
    } catch (e) {
      throw Exception('Error subiendo QR: $e');
    }
  }

  static String obtenerUrlQr() {
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.storageBucketId}/files/$qrFileId/view?project=${AppwriteConfig.projectId}';
  }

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

  static Future<void> eliminarQr() async {
    try {
      await AppwriteService.storage.deleteFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: qrFileId,
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        return;
      }
      throw Exception('Error eliminando QR: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando QR: $e');
    }
  }
}
