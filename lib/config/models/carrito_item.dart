import 'producto.dart';

class CarritoItem {
  final Producto producto;
  final int cantidad; // final: estado inmutable para Riverpod

  const CarritoItem({required this.producto, this.cantidad = 1});

  /// Precio de cada unidad (baja si la cantidad alcanza el precio por mayor).
  double get precioUnitario => producto.precioPara(cantidad);

  double get subtotal => precioUnitario * cantidad;

  CarritoItem copyWith({Producto? producto, int? cantidad}) {
    return CarritoItem(
      producto: producto ?? this.producto,
      cantidad: cantidad ?? this.cantidad,
    );
  }

  Map<String, dynamic> toJson() {
    return {'producto': producto.toJson(), 'cantidad': cantidad};
  }

  factory CarritoItem.fromJson(Map<String, dynamic> json) {
    return CarritoItem(
      producto: Producto.fromJson(json['producto'] as Map<String, dynamic>),
      cantidad: json['cantidad'] as int,
    );
  }
}
