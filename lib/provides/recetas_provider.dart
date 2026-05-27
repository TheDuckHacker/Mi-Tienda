import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/receta.dart';
import '../infrastructure/services/recetas_service.dart';
import 'productos_provider.dart';

part 'recetas_provider.g.dart';

@riverpod
Future<List<Receta>> recetas(Ref ref) async {
  final productosAsync = ref.watch(productosProvider);
  final productos = productosAsync.value ?? [];
  final service = RecetasService();
  return await service.obtenerRecetas(productos);
}
