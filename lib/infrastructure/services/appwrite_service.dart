import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../../config/appwrite_config.dart';

class AppwriteService {
  static final Client _client = Client();
  static late final Account account;
  static late final TablesDB tablesDB;
  static late final Storage storage;
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    _client
        .setEndpoint(AppwriteConfig.endpoint)
        .setProject(AppwriteConfig.projectId)
        .setSelfSigned(status: false);

    account = Account(_client);
    tablesDB = TablesDB(_client);
    storage = Storage(_client);

    _initialized = true;
  }

  static void setSession(String jwt) {
    _client.setJWT(jwt);
  }

  static void clearSession() {
    _client.setJWT('');
  }

  static bool get isInitialized => _initialized;

  /// Lista todas las filas que cumplan [queries], paginando de 100 en 100.
  /// (Appwrite devuelve solo 25 filas por defecto, lo que dejaba
  /// incompletos los listados y las estadísticas.)
  static Future<List<models.Row>> listarTodasLasFilas({
    required String tableId,
    List<String> queries = const [],
    int maxFilas = 5000,
  }) async {
    const tamanoPagina = 100;
    final filas = <models.Row>[];
    String? cursor;

    while (filas.length < maxFilas) {
      final respuesta = await tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: tableId,
        queries: [
          ...queries,
          Query.limit(tamanoPagina),
          if (cursor != null) Query.cursorAfter(cursor),
        ],
      );
      filas.addAll(respuesta.rows);
      if (respuesta.rows.length < tamanoPagina) break;
      cursor = respuesta.rows.last.$id;
    }

    return filas;
  }
}
