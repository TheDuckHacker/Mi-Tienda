// IMPORTANTE: La API Key de Gemini NO debe estar hardcodeada aquí.
// Para compilar con la API Key, usa:
//   flutter run --dart-define=GEMINI_API_KEY=tu_api_key
//   flutter build apk --dart-define=GEMINI_API_KEY=tu_api_key
class GeminiConfig {
  static const String apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  static bool get isConfigured => apiKey.isNotEmpty;
}
