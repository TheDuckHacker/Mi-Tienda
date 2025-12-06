import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../config/models/receta.dart';
import '../../provides/recetas_provider.dart';
import '../../provides/productos_provider.dart';
import '../../provides/carrito_provider.dart';
import '../../config/models/producto.dart';

class ChatbotRecetasScreen extends ConsumerWidget {
  const ChatbotRecetasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recetasAsync = ref.watch(recetasProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Chef IA - Recetas',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                letterSpacing: -0.5,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: recetasAsync.when(
        data: (recetas) => recetas.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.restaurant, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No hay recetas disponibles',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: recetas.length,
                itemBuilder: (context, index) {
                  return _RecetaCard(receta: recetas[index]);
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: AppTheme.darkRed),
              const SizedBox(height: 16),
              Text('Error: $error', style: TextStyle(color: AppTheme.darkRed)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(recetasProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecetaCard extends ConsumerWidget {
  final Receta receta;

  const _RecetaCard({required this.receta});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con gradiente mejorado
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryRed.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.restaurant,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      receta.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Descripción
            Text(
              receta.descripcion,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            // Ingredientes
            Text(
              'Ingredientes:',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryRed,
              ),
            ),
            const SizedBox(height: 8),
            ...receta.ingredientes.map(
              (ing) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AppTheme.greenSuccess,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${ing.cantidad} ${ing.unidad} de ${ing.nombreProducto}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Instrucciones
            ExpansionTile(
              title: Text(
                'Instrucciones (${receta.porciones} porciones)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(receta.instrucciones),
                ),
              ],
            ),
            const Divider(),
            // Botón agregar al carrito
            Center(
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryRed.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () => _agregarRecetaAlCarrito(context, ref),
                  icon: const Icon(Icons.shopping_cart, color: Colors.white),
                  label: const Text(
                    'Agregar Ingredientes al Carrito',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _agregarRecetaAlCarrito(BuildContext context, WidgetRef ref) {
    final productosAsync = ref.read(productosProvider);
    final productos = productosAsync.value ?? [];
    final carritoNotifier = ref.read(carritoProvider.notifier);

    // Buscar productos y agregarlos al carrito
    for (var ingrediente in receta.ingredientes) {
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

      if (producto.id.isNotEmpty) {
        carritoNotifier.agregarProducto(
          producto,
          cantidad: ingrediente.cantidad.toInt(),
        );
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('¡${receta.nombre} agregada al carrito!'),
        backgroundColor: AppTheme.greenSuccess,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
