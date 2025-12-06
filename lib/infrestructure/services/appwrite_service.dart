import 'package:appwrite/appwrite.dart';
import '../../config/appwrite_config.dart';

class AppwriteService {
  static final Client _client = Client();
  static late final Account account;
  static late final Databases databases;
  static late final Storage storage;
  static bool _initialized = false;

  /// Inicializar el cliente de Appwrite
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      _client
          .setEndpoint(AppwriteConfig.endpoint)
          .setProject(AppwriteConfig.projectId)
          .setSelfSigned(status: false); // Cambiar a true solo si usas self-hosted con certificado self-signed

      account = Account(_client);
      databases = Databases(_client);
      storage = Storage(_client);

      _initialized = true;
      print('✅ Appwrite inicializado correctamente');
    } catch (e) {
      print('❌ Error inicializando Appwrite: $e');
      rethrow;
    }
  }

  /// Establecer sesión JWT (después de login)
  static void setSession(String jwt) {
    _client.setJWT(jwt);
  }

  /// Limpiar sesión (logout)
  static void clearSession() {
    _client.setJWT('');
  }

  /// Verificar si está inicializado
  static bool get isInitialized => _initialized;
}

