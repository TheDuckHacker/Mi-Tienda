import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class ServerConfig {
  // ⚠️ IMPORTANTE: Actualiza esta URL con la URL de tu servidor en Render
  // Ejemplo: https://la-tienda-server.onrender.com
  static const String _cloudUrl = 'https://mi-tienda-ae2j.onrender.com';

  static String get baseUrl {
    // Si la URL de cloud está configurada y no es el placeholder, usarla
    if (!_cloudUrl.contains('TU-SERVIDOR-AQUI')) {
      return _cloudUrl;
    }

    // En web, intentar usar la URL de producción o localhost
    if (kIsWeb) {
      // En producción web, debería usar la URL de Render
      // Puedes configurarlo como variable de entorno en el build
      const webUrl = String.fromEnvironment(
        'SERVER_URL',
        defaultValue: 'http://localhost:3000',
      );
      return webUrl;
    }

    // Para desarrollo local en móvil/desktop
    if (Platform.isAndroid) {
        const androidUrl = String.fromEnvironment(
          'ANDROID_SERVER_URL',
          defaultValue: 'http://10.0.2.2:3000',
        );
        if (androidUrl != 'http://10.0.2.2:3000') {
          return androidUrl;
        }
      // IP local para desarrollo (ajusta según tu red)
        return 'http://192.168.0.131:3000';
      }

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        return 'http://localhost:3000';
      }

    // Default
    return 'http://localhost:3000';
  }

  static String get chatbotUrl => '$baseUrl/api/chatbot';
}
