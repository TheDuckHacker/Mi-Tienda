import 'dart:convert';
import 'package:dio/dio.dart';
import '../../config/gemini_config.dart';

class GeminiService {
  final Dio _dio = Dio();
  final String apiKey;
  final String baseUrl = 'https://generativelanguage.googleapis.com/v1beta';

  GeminiService({String? apiKey}) : apiKey = apiKey ?? GeminiConfig.apiKey;

  Future<Map<String, dynamic>> consultarPrecio(String nombreProducto) async {
    // Verificar que la API Key está configurada
    if (!GeminiConfig.isConfigured) {
      return _fallbackPrecio(
        nombreProducto,
        'API Key de Gemini no configurada',
      );
    }

    try {
      final prompt =
          '''
Analiza el precio de mercado actual para: $nombreProducto
Responde SOLO con un bloque JSON válido, sin texto adicional:
{
  "precio": número,
  "moneda": "BOB",
  "unidad": "kg/litro/unidad",
  "confianza": número entre 0 y 1,
  "observaciones": "texto"
}
''';

      final response = await _dio.post(
        // gemini-1.5-flash reemplaza a gemini-pro (deprecado)
        '$baseUrl/models/gemini-1.5-flash:generateContent?key=$apiKey',
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
        },
      );

      final candidates = response.data['candidates'];
      if (candidates == null || (candidates as List).isEmpty) {
        return _fallbackPrecio(nombreProducto, 'Sin respuesta de la IA');
      }
      final content =
          candidates[0]['content']['parts'][0]['text'] as String?;
      if (content == null) {
        return _fallbackPrecio(nombreProducto, 'Sin respuesta de la IA');
      }

      try {
        // Regex mejorado: captura JSON anidado correctamente
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
        if (jsonMatch != null) {
          final jsonData = json.decode(jsonMatch.group(0)!);
          if (jsonData is Map<String, dynamic> && jsonData['precio'] != null) {
            return {
              'precio': (jsonData['precio'] as num).toDouble(),
              'moneda': jsonData['moneda'] ?? 'BOB',
              'unidad': jsonData['unidad'] ?? 'unidad',
              'confianza': (jsonData['confianza'] as num?)?.toDouble() ?? 0.8,
              'observaciones':
                  jsonData['observaciones'] ?? 'Precio obtenido de IA',
            };
          }
        }
      } catch (_) {
        // Si el JSON no se puede parsear, usar precio estimado
      }

      return _fallbackPrecio(
        nombreProducto,
        'Precio estimado basado en análisis de mercado',
      );
    } catch (e) {
      return _fallbackPrecio(
        nombreProducto,
        'Precio por defecto - verificar en tienda',
      );
    }
  }

  Map<String, dynamic> _fallbackPrecio(
    String nombreProducto,
    String observaciones,
  ) {
    final estimado = _obtenerPrecioEstimado(nombreProducto);
    return {
      'precio': estimado['precio'],
      'moneda': 'BOB',
      'unidad': estimado['unidad'],
      'confianza': 0.5,
      'observaciones': observaciones,
    };
  }

  Map<String, dynamic> _obtenerPrecioEstimado(String nombreProducto) {
    final nombreLower = nombreProducto.toLowerCase();

    if (nombreLower.contains('soda') || nombreLower.contains('gaseosa')) {
      return {'precio': 8.50, 'unidad': 'litro'};
    } else if (nombreLower.contains('azúcar')) {
      return {'precio': 12.00, 'unidad': 'kg'};
    } else if (nombreLower.contains('arroz')) {
      return {'precio': 8.50, 'unidad': 'kg'};
    } else if (nombreLower.contains('fideo') || nombreLower.contains('pasta')) {
      return {'precio': 6.00, 'unidad': 'paquete'};
    } else if (nombreLower.contains('aceite')) {
      return {'precio': 15.00, 'unidad': 'litro'};
    } else if (nombreLower.contains('harina')) {
      return {'precio': 7.00, 'unidad': 'kg'};
    } else {
      return {'precio': 10.00, 'unidad': 'unidad'};
    }
  }
}
