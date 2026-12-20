class Producto {
  final String id;
  final String nombre;
  final String descripcion;
  final double precio;
  final String imagen;
  final String categoria;
  final int stock;
  final String unidad; // kg, litro, unidad, etc.
  final double costo; // lo que le cuesta al negocio (para calcular la utilidad)
  final int stockMinimo; // avisa cuando el stock llega a este nivel
  final String codigoBarras;

  Producto({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.imagen,
    required this.categoria,
    required this.stock,
    required this.unidad,
    this.costo = 0,
    this.stockMinimo = 0,
    this.codigoBarras = '',
  });

  bool get stockBajo => stockMinimo > 0 && stock <= stockMinimo;

  Producto copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    double? precio,
    String? imagen,
    String? categoria,
    int? stock,
    String? unidad,
    double? costo,
    int? stockMinimo,
    String? codigoBarras,
  }) {
    return Producto(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      precio: precio ?? this.precio,
      imagen: imagen ?? this.imagen,
      categoria: categoria ?? this.categoria,
      stock: stock ?? this.stock,
      unidad: unidad ?? this.unidad,
      costo: costo ?? this.costo,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      codigoBarras: codigoBarras ?? this.codigoBarras,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'imagen': imagen,
      'categoria': categoria,
      'stock': stock,
      'unidad': unidad,
      'costo': costo,
      'stockMinimo': stockMinimo,
      'codigoBarras': codigoBarras,
    };
  }

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String,
      precio: (json['precio'] as num).toDouble(),
      imagen: json['imagen'] as String,
      categoria: json['categoria'] as String,
      stock: json['stock'] as int,
      unidad: json['unidad'] as String,
      costo: (json['costo'] as num?)?.toDouble() ?? 0,
      stockMinimo: (json['stockMinimo'] as num?)?.toInt() ?? 0,
      codigoBarras: json['codigoBarras'] as String? ?? '',
    );
  }
}
