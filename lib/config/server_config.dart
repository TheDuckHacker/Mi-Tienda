import 'dart:io';
import 'package:flutter/foundation.dart';

/// Configuración del servidor Node.js
class ServerConfig {
  // ⚠️ IMPORTANTE: Reemplaza esta URL con la URL de tu servidor desplegado en Render
  // Ejemplo: 'https://mi-tienda-server.onrender.com'
  // Obtén esta URL después de desplegar en Render
  static const String _cloudUrl = 'https://TU-SERVIDOR-AQUI.onrender.com';

  // URL base del servidor Node.js
  // Modo producción: usa la URL de la nube
  // Modo desarrollo: detecta automáticamente según la plataforma
  static String get baseUrl {
    // Si estás en modo debug y quieres probar localmente, descomenta esto:
    // if (kDebugMode) {
    //   if (Platform.isAndroid) {
    //     return 'http://10.0.2.2:3000'; // Para emulador Android
    //   }
    //   return 'http://localhost:3000'; // Para Windows, Web, iOS
    // }

    // Para producción, siempre usar la URL de la nube
    // ⚠️ NO OLVIDES REEMPLAZAR 'TU-SERVIDOR-AQUI' con tu URL real
    if (_cloudUrl.contains('TU-SERVIDOR-AQUI')) {
      if (kDebugMode) {
        print(
          '⚠️ ADVERTENCIA: Configura la URL del servidor en server_config.dart',
        );
        print('⚠️ Usando URL local por defecto');
      }
      // Fallback a local si no está configurado
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:3000';
      }
      return 'http://localhost:3000';
    }

    return _cloudUrl;
  }

  // URL completa del endpoint del chatbot
  static String get chatbotUrl => '$baseUrl/api/chatbot';

  // Método para obtener la URL actual (útil para debugging)
  static void printCurrentConfig() {
    if (kDebugMode) {
      print('📡 ServerConfig - Plataforma: ${Platform.operatingSystem}');
      print('📡 ServerConfig - baseUrl: $baseUrl');
      print('📡 ServerConfig - chatbotUrl: $chatbotUrl');
      print('📡 ServerConfig - Modo: ${kDebugMode ? "DEBUG" : "PRODUCCIÓN"}');
    }
  }
}
