import 'dart:convert';
import 'package:dio/dio.dart';
import '../../config/gemini_config.dart';
import '../../config/models/receta.dart';
import '../../config/models/producto.dart';

class RecetasService {
  final Dio _dio = Dio();
  final String apiKey;

  RecetasService({String? apiKey}) : apiKey = apiKey ?? GeminiConfig.apiKey;

  Future<List<Receta>> obtenerRecetas(
    List<Producto> productosDisponibles,
  ) async {
    try {
      final productosDetalle = productosDisponibles
          .map((p) => '${p.nombre} (Stock: ${p.stock} ${p.unidad})')
          .join('\n');

      final prompt =
          '''Eres un chef experto. Sugiere 3-5 recetas usando SOLO estos productos del inventario:

$productosDetalle

REGLAS:
- Usa el NOMBRE EXACTO de cada producto de la lista
- Los ingredientes deben ser productos básicos/crudos, no platos preparados
- No incluyas precios

Responde SOLO en formato JSON:
{
  "recetas": [
    {
      "nombre": "Nombre del plato",
      "descripcion": "Descripción breve",
      "ingredientes": [
        {
          "nombreProducto": "NOMBRE EXACTO del producto",
          "cantidad": 1.0,
          "unidad": "kg/litro/unidad"
        }
      ],
      "instrucciones": "Paso 1... Paso 2...",
      "porciones": 4
    }
  ]
}''';

      _dio.options.connectTimeout = const Duration(seconds: 30);
      _dio.options.receiveTimeout = const Duration(seconds: 30);

      final response = await _dio.post(
        '${GeminiConfig.baseUrl}/models/gemini-2.5-flash:generateContent?key=$apiKey',
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          final candidate = data['candidates'][0];
          if (candidate['content'] != null &&
              candidate['content']['parts'] != null) {
            final text = candidate['content']['parts'][0]['text'] as String;

            try {
              String jsonText = text.trim();
              final jsonStart = jsonText.indexOf('{');
              final jsonEnd = jsonText.lastIndexOf('}') + 1;
              if (jsonStart >= 0 && jsonEnd > jsonStart) {
                jsonText = jsonText.substring(jsonStart, jsonEnd);
              }

              final jsonData = json.decode(jsonText) as Map<String, dynamic>;
              if (jsonData['recetas'] != null) {
                final recetasList = (jsonData['recetas'] as List)
                    .map((r) => Receta.fromJson(r as Map<String, dynamic>))
                    .toList();

                return _validarRecetas(recetasList, productosDisponibles);
              }
            } catch (e) {
              // JSON inválido de la IA: devolvemos lista vacía más abajo.
            }
          }
        }
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  List<Receta> _validarRecetas(List<Receta> recetas, List<Producto> productos) {
    final recetasValidas = <Receta>[];

    for (var receta in recetas) {
      final ingredientesValidos = <IngredienteReceta>[];
      bool esValida = true;

      for (var ingrediente in receta.ingredientes) {
        final producto = productos.firstWhere(
          (p) =>
              p.nombre.toLowerCase() ==
              ingrediente.nombreProducto.toLowerCase(),
          orElse: () => productos.firstWhere(
            (p) {
              final nombreLower = p.nombre.toLowerCase();
              final ingredienteLower = ingrediente.nombreProducto.toLowerCase();
              return nombreLower.contains(ingredienteLower) ||
                  ingredienteLower.contains(nombreLower.split(' ').first);
            },
            orElse: () => Producto(
              id: '',
              nombre: '',
              descripcion: '',
              precio: 0,
              imagen: '',
              categoria: '',
              stock: 0,
              unidad: '',
            ),
          ),
        );

        if (producto.nombre.isNotEmpty) {
          ingredientesValidos.add(
            IngredienteReceta(
              nombreProducto: producto.nombre,
              cantidad: ingrediente.cantidad,
              unidad: producto.unidad,
            ),
          );
        } else {
          esValida = false;
          break;
        }
      }

      if (esValida && ingredientesValidos.isNotEmpty) {
        recetasValidas.add(
          Receta(
            nombre: receta.nombre,
            descripcion: receta.descripcion,
            ingredientes: ingredientesValidos,
            instrucciones: receta.instrucciones,
            porciones: receta.porciones,
            imagen: receta.imagen,
          ),
        );
      }
    }

    return recetasValidas;
  }
}
