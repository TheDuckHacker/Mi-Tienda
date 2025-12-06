import 'dart:convert';
import 'package:dio/dio.dart';
import '../../config/gemini_config.dart';
import '../../config/models/receta.dart';
import '../../config/models/producto.dart';

class RecetasService {
  final Dio _dio = Dio();
  final String apiKey;

  RecetasService({String? apiKey}) : apiKey = apiKey ?? GeminiConfig.apiKey;

  /// Consulta recetas que se pueden hacer con los productos disponibles
  Future<List<Receta>> obtenerRecetas(
    List<Producto> productosDisponibles,
  ) async {
    try {
      // Crear lista de productos sin precios (solo nombres y unidades)
      final productosDetalle = productosDisponibles
          .map((p) => '${p.nombre} (Stock: ${p.stock} ${p.unidad})')
          .join('\n');

      final prompt =
          '''Eres un chef experto de "Mi Tienda". 

PRODUCTOS BÁSICOS DISPONIBLES EN INVENTARIO (INGREDIENTES):
$productosDetalle

REGLAS MUY IMPORTANTES:
1. Los ingredientes DEBEN ser productos básicos de la lista de arriba. Usa el NOMBRE EXACTO del producto.
2. NO uses nombres de platos preparados como ingredientes. Por ejemplo:
   - ✅ CORRECTO: "Pollo Entero" (producto del inventario)
   - ❌ INCORRECTO: "pollo asado", "pollo cocido", "pollo frito"
   - ✅ CORRECTO: "Arroz Premium" (producto del inventario)
   - ❌ INCORRECTO: "arroz cocido", "arroz frito"
3. Los ingredientes son productos crudos/básicos que el cliente comprará en la tienda.
4. NO incluyas precios ni costos.

Sugiere 3-5 recetas deliciosas que se puedan hacer EXCLUSIVAMENTE con estos productos básicos del inventario.

Para cada receta:
1. Nombre de la receta (puede ser un plato como "Pollo Guisado", "Arroz Frito", etc.)
2. Descripción breve
3. Lista de ingredientes: USA SOLO los nombres EXACTOS de los productos de la lista de arriba
   - Ejemplo: Si la receta necesita pollo, usa "Pollo Entero" (el nombre exacto del inventario)
   - Ejemplo: Si la receta necesita arroz, usa "Arroz Premium" (el nombre exacto del inventario)
4. Cantidad de cada ingrediente (usar la unidad correcta del producto)
5. Instrucciones de preparación paso a paso
6. Número de porciones

Responde SOLO en formato JSON válido, sin texto adicional:
{
  "recetas": [
    {
      "nombre": "Nombre del plato (ej: Pollo Guisado)",
      "descripcion": "Descripción breve",
      "ingredientes": [
        {
          "nombreProducto": "NOMBRE EXACTO del producto del inventario (ej: Pollo Entero, Arroz Premium)",
          "cantidad": 1.0,
          "unidad": "kg/litro/botella/paquete/docena/frasco/unidad"
        }
      ],
      "instrucciones": "Paso 1... Paso 2... Paso 3...",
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

            // Extraer JSON de la respuesta
            try {
              // Limpiar el texto para extraer solo el JSON
              String jsonText = text.trim();
              // Buscar el JSON en el texto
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

                // Validar que los ingredientes existan en el inventario
                return _validarRecetas(recetasList, productosDisponibles);
              }
            } catch (e) {
              print('Error parseando JSON de Gemini: $e');
              print('Texto recibido: $text');
            }
          }
        }
      }

      // Si falla, usar recetas por defecto
      return _obtenerRecetasPorDefecto(productosDisponibles);
    } catch (e) {
      print('Error obteniendo recetas de Gemini: $e');
      // En caso de error, retornar recetas por defecto
      return _obtenerRecetasPorDefecto(productosDisponibles);
    }
  }

  /// Valida que los ingredientes de las recetas existan en el inventario
  List<Receta> _validarRecetas(List<Receta> recetas, List<Producto> productos) {
    final recetasValidas = <Receta>[];

    for (var receta in recetas) {
      bool esValida = true;
      final ingredientesValidos = <IngredienteReceta>[];

      for (var ingrediente in receta.ingredientes) {
        // Buscar el producto en el inventario con búsqueda más estricta
        // Primero intentar coincidencia exacta (ignorando mayúsculas)
        Producto? producto = productos.firstWhere(
          (p) =>
              p.nombre.toLowerCase() ==
              ingrediente.nombreProducto.toLowerCase(),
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
        );

        // Si no hay coincidencia exacta, buscar si el nombre del ingrediente contiene
        // una palabra clave del producto (ej: "pollo" en "Pollo Entero")
        if (producto.nombre.isEmpty) {
          final palabrasIngrediente = ingrediente.nombreProducto
              .toLowerCase()
              .split(' ');
          producto = productos.firstWhere(
            (p) {
              final nombreProductoLower = p.nombre.toLowerCase();
              // Verificar si alguna palabra del ingrediente está en el nombre del producto
              return palabrasIngrediente.any(
                    (palabra) =>
                        nombreProductoLower.contains(palabra) &&
                        palabra.length > 2,
                  ) ||
                  nombreProductoLower.contains(
                    ingrediente.nombreProducto.toLowerCase(),
                  );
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
          );
        }

        // Si aún no se encuentra, buscar de forma más flexible pero solo para productos básicos
        if (producto.nombre.isEmpty) {
          producto = productos.firstWhere(
            (p) {
              final nombreProductoLower = p.nombre.toLowerCase();
              final nombreIngredienteLower = ingrediente.nombreProducto
                  .toLowerCase();

              // Buscar coincidencias parciales pero evitar platos preparados
              final palabrasExcluidas = [
                'asado',
                'cocido',
                'frito',
                'guisado',
                'preparado',
                'listo',
              ];
              final tienePalabraExcluida = palabrasExcluidas.any(
                (palabra) => nombreIngredienteLower.contains(palabra),
              );

              if (tienePalabraExcluida) return false;

              return nombreProductoLower.contains(nombreIngredienteLower) ||
                  nombreIngredienteLower.contains(
                    nombreProductoLower.split(' ').first,
                  );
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
          );
        }

        if (producto.nombre.isNotEmpty) {
          // Usar el nombre exacto del producto del inventario
          ingredientesValidos.add(
            IngredienteReceta(
              nombreProducto: producto.nombre,
              cantidad: ingrediente.cantidad,
              unidad: producto.unidad,
            ),
          );
        } else {
          // Si no se encuentra el producto, la receta no es válida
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

    return recetasValidas.isNotEmpty
        ? recetasValidas
        : _obtenerRecetasPorDefecto(productos);
  }

  List<Receta> _obtenerRecetasPorDefecto(List<Producto> productos) {
    final recetas = <Receta>[];

    // Buscar productos específicos
    final arroz = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('arroz'),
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
    );
    final huevos = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('huevo'),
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
    );
    final aceite = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('aceite'),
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
    );
    final fideos = productos.firstWhere(
      (p) =>
          p.nombre.toLowerCase().contains('fideo') ||
          p.nombre.toLowerCase().contains('spaghetti'),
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
    );
    final tomates = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('tomate'),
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
    );
    final cebollas = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('cebolla'),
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
    );
    final pollo = productos.firstWhere(
      (p) => p.nombre.toLowerCase().contains('pollo'),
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
    );

    // Receta 1: Arroz con huevo
    if (arroz.nombre.isNotEmpty &&
        huevos.nombre.isNotEmpty &&
        aceite.nombre.isNotEmpty) {
      recetas.add(
        Receta(
          nombre: 'Arroz Frito con Huevo',
          descripcion: 'Delicioso arroz frito con huevo revuelto',
          ingredientes: [
            IngredienteReceta(
              nombreProducto: arroz.nombre,
              cantidad: 0.5,
              unidad: arroz.unidad,
            ),
            IngredienteReceta(
              nombreProducto: huevos.nombre,
              cantidad: 0.5,
              unidad: huevos.unidad,
            ),
            IngredienteReceta(
              nombreProducto: aceite.nombre,
              cantidad: 0.1,
              unidad: aceite.unidad,
            ),
          ],
          instrucciones:
              '1. Cocina el arroz y déjalo enfriar. 2. Revuelve los huevos en un sartén. 3. Agrega el arroz frío y fríe con aceite. 4. Mezcla todo y sirve caliente.',
          porciones: 4,
        ),
      );
    }

    // Receta 2: Pasta simple
    if (fideos.nombre.isNotEmpty && aceite.nombre.isNotEmpty) {
      recetas.add(
        Receta(
          nombre: 'Spaghetti con Aceite',
          descripcion: 'Pasta italiana simple con aceite',
          ingredientes: [
            IngredienteReceta(
              nombreProducto: fideos.nombre,
              cantidad: 2,
              unidad: fideos.unidad,
            ),
            IngredienteReceta(
              nombreProducto: aceite.nombre,
              cantidad: 0.2,
              unidad: aceite.unidad,
            ),
          ],
          instrucciones:
              '1. Hierve agua con sal. 2. Cocina la pasta según las instrucciones. 3. Escurre y agrega aceite. 4. Mezcla bien y sirve.',
          porciones: 4,
        ),
      );
    }

    // Receta 3: Pollo con tomate y cebolla
    if (pollo.nombre.isNotEmpty &&
        tomates.nombre.isNotEmpty &&
        cebollas.nombre.isNotEmpty &&
        aceite.nombre.isNotEmpty) {
      recetas.add(
        Receta(
          nombre: 'Pollo Guisado',
          descripcion: 'Pollo cocido con tomate y cebolla',
          ingredientes: [
            IngredienteReceta(
              nombreProducto: pollo.nombre,
              cantidad: 1,
              unidad: pollo.unidad,
            ),
            IngredienteReceta(
              nombreProducto: tomates.nombre,
              cantidad: 0.5,
              unidad: tomates.unidad,
            ),
            IngredienteReceta(
              nombreProducto: cebollas.nombre,
              cantidad: 0.25,
              unidad: cebollas.unidad,
            ),
            IngredienteReceta(
              nombreProducto: aceite.nombre,
              cantidad: 0.1,
              unidad: aceite.unidad,
            ),
          ],
          instrucciones:
              '1. Corta el pollo en trozos. 2. Sofríe la cebolla en aceite. 3. Agrega el pollo y cocina. 4. Agrega los tomates y cocina hasta que el pollo esté tierno.',
          porciones: 4,
        ),
      );
    }

    return recetas;
  }
}
