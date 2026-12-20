import 'dart:math';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/negocio.dart';

class AppwriteNegociosService {
  // Sin 0/O ni 1/I/L para que el código sea fácil de dictar por teléfono.
  static const _alfabetoCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const _largoCodigo = 6;

  static String _generarCodigo() {
    final azar = Random.secure();
    return List.generate(
      _largoCodigo,
      (_) => _alfabetoCodigo[azar.nextInt(_alfabetoCodigo.length)],
    ).join();
  }

  static String normalizarCodigo(String codigo) =>
      codigo.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');

  static Negocio _desdeFila(models.Row fila) {
    final data = Map<String, dynamic>.from(fila.data);
    data['id'] = fila.$id;
    return Negocio.fromJson(data);
  }

  /// Crea un negocio cuyo dueño es [duenoId].
  static Future<Negocio> crear({
    required String nombre,
    required String duenoId,
  }) async {
    const maxIntentos = 5;

    for (var intento = 0; intento < maxIntentos; intento++) {
      try {
        final fila = await AppwriteService.tablesDB.createRow(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.negociosCollectionId,
          rowId: ID.unique(),
          data: {
            'nombre': nombre.trim(),
            'codigo': _generarCodigo(),
            'duenoId': duenoId,
            'fechaCreacion': DateTime.now().toIso8601String(),
          },
          permissions: [
            // Cualquiera puede buscar la tienda por su código.
            Permission.read(Role.any()),
            Permission.update(Role.user(duenoId)),
            Permission.delete(Role.user(duenoId)),
          ],
        );
        return _desdeFila(fila);
      } on AppwriteException catch (e) {
        // 409: el código ya existía (índice único). Probamos otro.
        if (e.code == 409) continue;
        if (e.code == 404) {
          throw Exception(
            'Falta la tabla "${AppwriteConfig.negociosCollectionId}" en Appwrite. '
            'Créala siguiendo los pasos de configuración multi-negocio.',
          );
        }
        throw Exception('Error creando el negocio: ${e.message}');
      }
    }

    throw Exception('No se pudo generar un código único. Intenta de nuevo.');
  }

  static Future<Negocio?> buscarPorCodigo(String codigo) async {
    final codigoNormalizado = normalizarCodigo(codigo);
    if (codigoNormalizado.isEmpty) return null;

    try {
      final respuesta = await AppwriteService.tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.negociosCollectionId,
        queries: [Query.equal('codigo', codigoNormalizado), Query.limit(1)],
      );
      if (respuesta.rows.isEmpty) return null;
      return _desdeFila(respuesta.rows.first);
    } on AppwriteException catch (e) {
      throw Exception('Error buscando la tienda: ${e.message}');
    }
  }

  static Future<Negocio?> obtenerPorId(String id) async {
    try {
      final fila = await AppwriteService.tablesDB.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.negociosCollectionId,
        rowId: id,
      );
      return _desdeFila(fila);
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;
      throw Exception('Error cargando la tienda: ${e.message}');
    }
  }

  /// Asigna a [negocio] los productos y pedidos creados antes del modo
  /// multi-negocio (los que no tienen `negocioId`). Se usa una sola vez,
  /// cuando el administrador original crea su negocio.
  static Future<int> adoptarDatosPrevios(Negocio negocio) async {
    var total = 0;

    for (final tabla in [
      AppwriteConfig.productosCollectionId,
      AppwriteConfig.pedidosCollectionId,
    ]) {
      final esProducto = tabla == AppwriteConfig.productosCollectionId;

      // Tope de páginas por seguridad ante un bucle infinito.
      for (var pagina = 0; pagina < 100; pagina++) {
        final respuesta = await AppwriteService.tablesDB.listRows(
          databaseId: AppwriteConfig.databaseId,
          tableId: tabla,
          queries: [Query.isNull('negocioId'), Query.limit(100)],
        );
        if (respuesta.rows.isEmpty) break;

        for (final fila in respuesta.rows) {
          await AppwriteService.tablesDB.updateRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: tabla,
            rowId: fila.$id,
            data: {'negocioId': negocio.id},
            // Los productos pasan a ser editables solo por su dueño.
            permissions: esProducto
                ? [
                    Permission.read(Role.any()),
                    Permission.update(Role.user(negocio.duenoId)),
                    Permission.delete(Role.user(negocio.duenoId)),
                  ]
                : null,
          );
          total++;
        }
      }
    }

    return total;
  }
}
