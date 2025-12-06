import 'package:dio/dio.dart';
import '../../config/gemini_config.dart';
import '../../config/models/producto.dart';

class ImageDetectionService {
  final Dio _dio = Dio();
  final String apiKey;

  ImageDetectionService({String? apiKey})
    : apiKey = apiKey ?? GeminiConfig.apiKey;

  /// Detecta productos en una imagen usando Gemini Vision
  Future<List<String>> detectarProductosEnImagen(String imageBase64) async {
    try {
      final prompt = '''
Analiza esta imagen y identifica todos los productos alimenticios que ves.
Responde SOLO con una lista de nombres de productos separados por comas.
Ejemplo: "Soda Cola, Azúcar, Arroz, Aceite"
''';

      final response = await _dio.post(
        '${GeminiConfig.baseUrl}/models/gemini-pro-vision:generateContent?key=$apiKey',
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': imageBase64,
                  },
                },
              ],
            },
          ],
        },
      );

      final content =
          response.data['candidates'][0]['content']['parts'][0]['text'];

      // Extraer nombres de productos
      final productos = content
          .split(',')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();

      return productos;
    } catch (e) {
      // En caso de error, retornar lista vacía
      return [];
    }
  }

  /// Busca productos similares en el catálogo
  List<Producto> buscarProductosSimilares(
    List<String> productosDetectados,
    List<Producto> catalogo,
  ) {
    final productosEncontrados = <Producto>[];

    for (var productoDetectado in productosDetectados) {
      final productoLower = productoDetectado.toLowerCase();

      // Buscar coincidencias exactas o parciales
      for (var producto in catalogo) {
        final nombreLower = producto.nombre.toLowerCase();
        if (nombreLower.contains(productoLower) ||
            productoLower.contains(nombreLower) ||
            _esSimilar(productoLower, nombreLower)) {
          if (!productosEncontrados.any((p) => p.id == producto.id)) {
            productosEncontrados.add(producto);
          }
        }
      }
    }

    return productosEncontrados;
  }

  bool _esSimilar(String a, String b) {
    // Algoritmo simple de similitud
    final palabrasA = a.split(' ');
    final palabrasB = b.split(' ');

    for (var palabraA in palabrasA) {
      for (var palabraB in palabrasB) {
        if (palabraA.length > 3 && palabraB.length > 3) {
          if (palabraA.contains(palabraB) || palabraB.contains(palabraA)) {
            return true;
          }
        }
      }
    }
    return false;
  }
}
