import 'package:appwrite/appwrite.dart';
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
}
