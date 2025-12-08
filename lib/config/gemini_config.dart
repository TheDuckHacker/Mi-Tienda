library;

class GeminiConfig {
  // ⚠️ IMPORTANTE: Para producción, configura GEMINI_API_KEY como variable de entorno
  // En desarrollo local, puedes usar el valor por defecto
  // Para compilar con API key: flutter run --dart-define=GEMINI_API_KEY=tu_api_key
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue:
        'AIzaSyDn2kRpdSX4LVJhFPJswD3WoZgwp8lCtbk', // Solo para desarrollo local
  );
  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
}
