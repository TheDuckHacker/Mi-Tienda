import 'dart:typed_data';
import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import 'negocio_contexto.dart';
import '../../config/appwrite_config.dart';

/// QR de pago del negocio. Cada negocio tiene su propio archivo
/// (`qr_<negocioId>`), así que el QR de una tienda nunca se mezcla con otra.
class AppwriteQrService {
  static const String qrFileName = 'negocio_qr.jpg';

  static String _fileId([String? negocioId]) =>
      'qr_${negocioId ?? NegocioContexto.idRequerido}';

  static Future<String> subirQr(Uint8List bytes) async {
    final fileId = _fileId();
    final dueno = NegocioContexto.duenoIdRequerido;

    Future<void> crear() => AppwriteService.storage.createFile(
      bucketId: AppwriteConfig.storageBucketId,
      fileId: fileId,
      file: InputFile.fromBytes(bytes: bytes, filename: qrFileName),
      permissions: [
        Permission.read(Role.any()),
        Permission.update(Role.user(dueno)),
        Permission.delete(Role.user(dueno)),
      ],
    );

    try {
      await eliminarQr();
      await crear();
      return obtenerUrlQr();
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        // Si aún hay conflicto, forzar borrado directo y resubir sin recursión
        try {
          await AppwriteService.storage.deleteFile(
            bucketId: AppwriteConfig.storageBucketId,
            fileId: fileId,
          );
          await crear();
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

  /// URL del QR del negocio actual, o del [negocioId] indicado.
  static String obtenerUrlQr({String? negocioId}) {
    return '${AppwriteConfig.endpoint}/storage/buckets/${AppwriteConfig.storageBucketId}/files/${_fileId(negocioId)}/view?project=${AppwriteConfig.projectId}';
  }

  static Future<bool> existeQr({String? negocioId}) async {
    try {
      await AppwriteService.storage.getFile(
        bucketId: AppwriteConfig.storageBucketId,
        fileId: _fileId(negocioId),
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
        fileId: _fileId(),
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
