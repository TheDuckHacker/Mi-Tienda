library;

class GeminiConfig {
  // ⚠️ IMPORTANTE: La API key debe configurarse como variable de entorno
  // En desarrollo local, usa: String.fromEnvironment('GEMINI_API_KEY')
  // En producción (Render), se configura en las variables de entorno del servidor
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '', // Vacío por defecto - debe configurarse en variables de entorno
  );
  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
}
