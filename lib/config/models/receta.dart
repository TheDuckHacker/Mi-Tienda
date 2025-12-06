import 'producto.dart';

class Receta {
  final String nombre;
  final String descripcion;
  final List<IngredienteReceta> ingredientes;
  final String instrucciones;
  final int porciones;
  final String? imagen;

  Receta({
    required this.nombre,
    required this.descripcion,
    required this.ingredientes,
    required this.instrucciones,
    required this.porciones,
    this.imagen,
  });

  double calcularTotal(List<Producto> productos) {
    double total = 0.0;
    for (var ingrediente in ingredientes) {
      final producto = productos.firstWhere(
        (p) =>
            p.nombre.toLowerCase().contains(
              ingrediente.nombreProducto.toLowerCase(),
            ) ||
            ingrediente.nombreProducto.toLowerCase().contains(
              p.nombre.toLowerCase(),
            ),
        orElse: () => Producto(
          id: '',
          nombre: ingrediente.nombreProducto,
          descripcion: '',
          precio: 0,
          imagen: '',
          categoria: '',
          stock: 0,
          unidad: '',
        ),
      );
      total += producto.precio * ingrediente.cantidad;
    }
    return total;
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'ingredientes': ingredientes.map((i) => i.toJson()).toList(),
      'instrucciones': instrucciones,
      'porciones': porciones,
      'imagen': imagen,
    };
  }

  factory Receta.fromJson(Map<String, dynamic> json) {
    return Receta(
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String,
      ingredientes: (json['ingredientes'] as List)
          .map((i) => IngredienteReceta.fromJson(i as Map<String, dynamic>))
          .toList(),
      instrucciones: json['instrucciones'] as String,
      porciones: json['porciones'] as int,
      imagen: json['imagen'] as String?,
    );
  }
}

class IngredienteReceta {
  final String nombreProducto;
  final double cantidad;
  final String unidad;

  IngredienteReceta({
    required this.nombreProducto,
    required this.cantidad,
    required this.unidad,
  });

  Map<String, dynamic> toJson() {
    return {
      'nombreProducto': nombreProducto,
      'cantidad': cantidad,
      'unidad': unidad,
    };
  }

  factory IngredienteReceta.fromJson(Map<String, dynamic> json) {
    return IngredienteReceta(
      nombreProducto: json['nombreProducto'] as String,
      cantidad: (json['cantidad'] as num).toDouble(),
      unidad: json['unidad'] as String,
    );
  }
}
