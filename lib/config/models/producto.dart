class Producto {
  final String id;
  final String nombre;
  final String descripcion;
  final double precio;
  final String imagen;
  final String categoria;
  final int stock;
  final String unidad; // kg, litro, unidad, etc.
  final int stockMinimo; // avisa cuando el stock llega a este nivel
  final String codigoBarras;
  // Precio por mayor: desde `cantidadMayor` unidades se cobra `precioMayor` c/u.
  // 0 = sin precio por mayor. El servidor aplica la misma regla al cobrar.
  final double precioMayor;
  final int cantidadMayor;

  Producto({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.imagen,
    required this.categoria,
    required this.stock,
    required this.unidad,
    this.stockMinimo = 0,
    this.codigoBarras = '',
    this.precioMayor = 0,
    this.cantidadMayor = 0,
  });

  bool get stockBajo => stockMinimo > 0 && stock <= stockMinimo;

  /// Mismas condiciones que el servidor (server/erp/stock.js → precioPara).
  bool get tienePrecioMayor => precioMayor > 0 && cantidadMayor >= 2;

  bool esPorMayor(int cantidad) =>
      tienePrecioMayor && cantidad >= cantidadMayor;

  /// Precio de cada unidad según cuántas se llevan.
  double precioPara(int cantidad) =>
      esPorMayor(cantidad) ? precioMayor : precio;

  Producto copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    double? precio,
    String? imagen,
    String? categoria,
    int? stock,
    String? unidad,
    int? stockMinimo,
    String? codigoBarras,
    double? precioMayor,
    int? cantidadMayor,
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
      stockMinimo: stockMinimo ?? this.stockMinimo,
      codigoBarras: codigoBarras ?? this.codigoBarras,
      precioMayor: precioMayor ?? this.precioMayor,
      cantidadMayor: cantidadMayor ?? this.cantidadMayor,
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
      'stockMinimo': stockMinimo,
      'codigoBarras': codigoBarras,
      'precioMayor': precioMayor,
      'cantidadMayor': cantidadMayor,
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
      stockMinimo: (json['stockMinimo'] as num?)?.toInt() ?? 0,
      codigoBarras: json['codigoBarras'] as String? ?? '',
      precioMayor: (json['precioMayor'] as num?)?.toDouble() ?? 0,
      cantidadMayor: (json['cantidadMayor'] as num?)?.toInt() ?? 0,
    );
  }
}
