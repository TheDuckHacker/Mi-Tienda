import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/carrito_item.dart';
import '../config/models/producto.dart';

part 'carrito_provider.g.dart';

@riverpod
class Carrito extends _$Carrito {
  @override
  List<CarritoItem> build() => [];

  void agregarProducto(Producto producto, {int cantidad = 1}) {
    final index = state.indexWhere((item) => item.producto.id == producto.id);

    if (index != -1) {
      // Si el producto ya está en el carrito, aumentar cantidad
      final item = state[index];
      if (item.cantidad + cantidad <= producto.stock) {
        state = [
          ...state.sublist(0, index),
          item.copyWith(cantidad: item.cantidad + cantidad),
          ...state.sublist(index + 1),
        ];
      }
    } else {
      // Agregar nuevo producto al carrito
      if (cantidad <= producto.stock) {
        state = [...state, CarritoItem(producto: producto, cantidad: cantidad)];
      }
    }
  }

  void removerProducto(String productoId) {
    state = state.where((item) => item.producto.id != productoId).toList();
  }

  void actualizarCantidad(String productoId, int nuevaCantidad) {
    if (nuevaCantidad <= 0) {
      removerProducto(productoId);
      return;
    }

    final index = state.indexWhere((item) => item.producto.id == productoId);
    if (index != -1) {
      final item = state[index];
      if (nuevaCantidad <= item.producto.stock) {
        state = [
          ...state.sublist(0, index),
          item.copyWith(cantidad: nuevaCantidad),
          ...state.sublist(index + 1),
        ];
      }
    }
  }

  void limpiarCarrito() {
    state = [];
  }
}

@riverpod
double carritoTotal(Ref ref) {
  final carrito = ref.watch(carritoProvider);
  return carrito.fold(0.0, (sum, item) => sum + item.subtotal);
}

@riverpod
int carritoCantidadItems(Ref ref) {
  final carrito = ref.watch(carritoProvider);
  return carrito.fold(0, (sum, item) => sum + item.cantidad);
}
