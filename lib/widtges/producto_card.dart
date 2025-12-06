import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/models/producto.dart';
import '../config/models/carrito_item.dart';
import '../provides/carrito_provider.dart';
import '../config/theme.dart';

class ProductoCard extends ConsumerWidget {
  final Producto producto;

  const ProductoCard({super.key, required this.producto});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carrito = ref.watch(carritoProvider);
    final itemEnCarrito = carrito.firstWhere(
      (item) => item.producto.id == producto.id,
      orElse: () => CarritoItem(producto: producto, cantidad: 0),
    );

    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: InkWell(
        onTap: () {
          // Navegar a detalle del producto
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Imagen del producto con diseño moderno
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 100,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: producto.imagen.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: producto.imagen,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppTheme.backgroundColor,
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppTheme.primaryRed,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: AppTheme.backgroundColor,
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              size: 32,
                              color: AppTheme.textLight,
                            ),
                          ),
                        )
                      : Container(
                          color: AppTheme.lightYellow,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            size: 32,
                            color: AppTheme.primaryYellow,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              // Nombre del producto - diseño moderno
              Text(
                producto.nombre,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              // Descripción - más sutil
              Text(
                producto.descripcion,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textLight,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              const SizedBox(height: 8),
              // Precio y stock - diseño moderno
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bs. ${producto.precio.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryRed,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Stock: ${producto.stock} ${producto.unidad}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Botón agregar al carrito - diseño moderno minimalista
              if (itemEnCarrito.cantidad > 0)
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: () {
                          ref
                              .read(carritoProvider.notifier)
                              .actualizarCantidad(
                                producto.id,
                                itemEnCarrito.cantidad - 1,
                              );
                        },
                        color: AppTheme.primaryRed,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${itemEnCarrito.cantidad}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: producto.stock > itemEnCarrito.cantidad
                            ? () {
                                ref
                                    .read(carritoProvider.notifier)
                                    .actualizarCantidad(
                                      producto.id,
                                      itemEnCarrito.cantidad + 1,
                                    );
                              }
                            : null,
                        color: AppTheme.primaryRed,
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: producto.stock > 0
                        ? () {
                            ref
                                .read(carritoProvider.notifier)
                                .agregarProducto(producto);
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                    label: const Text(
                      'Agregar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
