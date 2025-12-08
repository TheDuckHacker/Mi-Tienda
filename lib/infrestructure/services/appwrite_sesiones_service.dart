import 'package:appwrite/appwrite.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/sesion_usuario.dart';
import 'appwrite_service.dart';

class AppwriteSesionesService {
  /// Registra una nueva sesión de usuario
  static Future<SesionUsuario> registrarSesion({
    required String usuarioId,
    required String tipoSesion,
  }) async {
    try {
      final ahora = DateTime.now();
      final document = await AppwriteService.databases.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        documentId: ID.unique(),
        data: {
          'usuarioId': usuarioId,
          'fechaInicio': ahora.toIso8601String(),
          'tipoSesion': tipoSesion,
          'activa': true,
        },
      );

      final data = Map<String, dynamic>.from(document.data);
      data['id'] = document.$id;
      return SesionUsuario.fromJson(data);
    } catch (e) {
      print('⚠️ Error registrando sesión: $e');
      rethrow;
    }
  }

  /// Cierra una sesión activa
  static Future<void> cerrarSesion(String sesionId) async {
    try {
      await AppwriteService.databases.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        documentId: sesionId,
        data: {
          'fechaFin': DateTime.now().toIso8601String(),
          'activa': false,
        },
      );
    } catch (e) {
      print('⚠️ Error cerrando sesión: $e');
    }
  }

  /// Obtiene todas las sesiones de un usuario
  static Future<List<SesionUsuario>> obtenerSesionesUsuario(
    String usuarioId,
  ) async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        queries: [
          Query.equal('usuarioId', usuarioId),
          Query.orderDesc('fechaInicio'),
        ],
      );

      return response.documents
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            return SesionUsuario.fromJson(data);
          })
          .toList();
    } catch (e) {
      print('⚠️ Error obteniendo sesiones: $e');
      return [];
    }
  }

  /// Obtiene todas las sesiones (para administradores)
  static Future<List<SesionUsuario>> obtenerTodasLasSesiones() async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        queries: [
          Query.orderDesc('fechaInicio'),
          Query.limit(1000), // Límite de sesiones
        ],
      );

      return response.documents
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            return SesionUsuario.fromJson(data);
          })
          .toList();
    } catch (e) {
      print('⚠️ Error obteniendo todas las sesiones: $e');
      return [];
    }
  }

  /// Obtiene sesiones activas
  static Future<List<SesionUsuario>> obtenerSesionesActivas() async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        queries: [
          Query.equal('activa', true),
          Query.orderDesc('fechaInicio'),
        ],
      );

      return response.documents
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            return SesionUsuario.fromJson(data);
          })
          .toList();
    } catch (e) {
      print('⚠️ Error obteniendo sesiones activas: $e');
      return [];
    }
  }

  /// Obtiene estadísticas de sesiones por usuario
  static Future<Map<String, dynamic>> obtenerEstadisticasSesiones(
    String usuarioId,
  ) async {
    try {
      final sesiones = await obtenerSesionesUsuario(usuarioId);
      final sesionesActivas = sesiones.where((s) => s.activa).length;
      final totalSesiones = sesiones.length;
      
      final ahora = DateTime.now();
      final ultimas24Horas = sesiones.where((s) {
        return ahora.difference(s.fechaInicio).inHours < 24;
      }).length;
      
      final ultimos7Dias = sesiones.where((s) {
        return ahora.difference(s.fechaInicio).inDays < 7;
      }).length;

      final ultimaSesion = sesiones.isNotEmpty ? sesiones.first : null;

      return {
        'totalSesiones': totalSesiones,
        'sesionesActivas': sesionesActivas,
        'ultimas24Horas': ultimas24Horas,
        'ultimos7Dias': ultimos7Dias,
        'ultimaSesion': ultimaSesion,
      };
    } catch (e) {
      print('⚠️ Error obteniendo estadísticas: $e');
      return {
        'totalSesiones': 0,
        'sesionesActivas': 0,
        'ultimas24Horas': 0,
        'ultimos7Dias': 0,
        'ultimaSesion': null,
      };
    }
  }

  /// Obtiene usuarios que se han conectado en un período específico
  static Future<List<String>> obtenerUsuariosConectados({
    int? ultimasHoras,
    int? ultimosDias,
  }) async {
    try {
      final ahora = DateTime.now();
      DateTime fechaLimite;

      if (ultimasHoras != null) {
        fechaLimite = ahora.subtract(Duration(hours: ultimasHoras));
      } else if (ultimosDias != null) {
        fechaLimite = ahora.subtract(Duration(days: ultimosDias));
      } else {
        fechaLimite = ahora.subtract(const Duration(days: 7));
      }

      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        queries: [
          Query.greaterThanEqual(
            'fechaInicio',
            fechaLimite.toIso8601String(),
          ),
        ],
      );

      final usuariosIds = <String>{};
      for (var doc in response.documents) {
        final usuarioId = doc.data['usuarioId'] as String?;
        if (usuarioId != null) {
          usuariosIds.add(usuarioId);
        }
      }

      return usuariosIds.toList();
    } catch (e) {
      print('⚠️ Error obteniendo usuarios conectados: $e');
      return [];
    }
  }

  /// Elimina una sesión específica
  static Future<void> eliminarSesion(String sesionId) async {
    try {
      await AppwriteService.databases.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.sesionesCollectionId,
        documentId: sesionId,
      );
    } catch (e) {
      print('⚠️ Error eliminando sesión: $e');
      rethrow;
    }
  }

  /// Elimina todas las sesiones de un usuario
  static Future<void> eliminarSesionesUsuario(String usuarioId) async {
    try {
      final sesiones = await obtenerSesionesUsuario(usuarioId);
      for (var sesion in sesiones) {
        try {
          await eliminarSesion(sesion.id);
        } catch (e) {
          print('⚠️ Error eliminando sesión ${sesion.id}: $e');
        }
      }
    } catch (e) {
      print('⚠️ Error eliminando sesiones del usuario: $e');
      rethrow;
    }
  }

  /// Elimina todas las sesiones (para reiniciar estadísticas)
  static Future<void> eliminarTodasLasSesiones() async {
    try {
      final sesiones = await obtenerTodasLasSesiones();
      for (var sesion in sesiones) {
        try {
          await eliminarSesion(sesion.id);
        } catch (e) {
          print('⚠️ Error eliminando sesión ${sesion.id}: $e');
        }
      }
    } catch (e) {
      print('⚠️ Error eliminando todas las sesiones: $e');
      rethrow;
    }
  }

  /// Elimina sesiones antiguas (anteriores a una fecha)
  static Future<void> eliminarSesionesAntiguas(DateTime fechaLimite) async {
    try {
      final todasLasSesiones = await obtenerTodasLasSesiones();
      final sesionesAntiguas = todasLasSesiones.where((s) {
        return s.fechaInicio.isBefore(fechaLimite);
      }).toList();

      for (var sesion in sesionesAntiguas) {
        try {
          await eliminarSesion(sesion.id);
        } catch (e) {
          print('⚠️ Error eliminando sesión ${sesion.id}: $e');
        }
      }
    } catch (e) {
      print('⚠️ Error eliminando sesiones antiguas: $e');
      rethrow;
    }
  }
}

