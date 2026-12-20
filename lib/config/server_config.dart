import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class ServerConfig {
  static const String _cloudUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://mi-tienda-ae2j.onrender.com',
  );

  static const String _androidUrl = String.fromEnvironment(
    'ANDROID_SERVER_URL',
    defaultValue: '',
  );

  static const String _desktopUrl = String.fromEnvironment(
    'DESKTOP_SERVER_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (kIsWeb) return _cloudUrl;

    if (Platform.isAndroid) {
      return _androidUrl.isNotEmpty ? _androidUrl : _cloudUrl;
    }

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return _desktopUrl.isNotEmpty ? _desktopUrl : _cloudUrl;
    }

    return _cloudUrl;
  }

  static String get chatbotUrl => '$baseUrl/api/chatbot';
}
