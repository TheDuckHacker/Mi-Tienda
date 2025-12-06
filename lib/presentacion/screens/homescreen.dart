import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../provides/productos_provider.dart';
import '../../provides/carrito_provider.dart';
import '../../provides/auth_provider.dart';
import '../../widtges/producto_card.dart';
import 'carrito_screen.dart';
import 'chatbot_recetas_screen.dart';
import 'chatbot_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'cliente/cliente_profile_screen.dart';
import 'login_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productosAsync = ref.watch(productosProvider);
    final carrito = ref.watch(carritoProvider);
    final usuario = ref.watch(authProvider);

    return productosAsync.when(
      data: (productos) {
        // Debug: verificar cantidad de productos
        print('🏪 HomeScreen: Recibidos ${productos.length} productos');

        final categorias = [
          'Todos',
          ...productos.map((p) => p.categoria).toSet(),
        ];

        final productosFiltrados = _selectedCategory == 'Todos'
            ? productos
            : productos.where((p) => p.categoria == _selectedCategory).toList();

        final productosBuscados = _searchController.text.isEmpty
            ? productosFiltrados
            : productos
                  .where(
                    (p) =>
                        p.nombre.toLowerCase().contains(
                          _searchController.text.toLowerCase(),
                        ) ||
                        p.descripcion.toLowerCase().contains(
                          _searchController.text.toLowerCase(),
                        ) ||
                        p.categoria.toLowerCase().contains(
                          _searchController.text.toLowerCase(),
                        ),
                  )
                  .toList();

        return _buildHomeScreen(
          context,
          productosBuscados,
          categorias,
          carrito,
          usuario,
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(
          flexibleSpace: Container(
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient),
          ),
          title: const Text('Mi Tienda'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(
          flexibleSpace: Container(
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient),
          ),
          title: const Text('Mi Tienda'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: AppTheme.darkRed),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(productosProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeScreen(
    BuildContext context,
    List<dynamic> productos,
    List<String> categorias,
    List<dynamic> carrito,
    dynamic usuario,
  ) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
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
                Icons.storefront_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Mi Tienda',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  letterSpacing: -0.5,
                  color: AppTheme.textDark,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          // Carrito con badge - diseño moderno
          Stack(
            children: [
              Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.shopping_bag_outlined, size: 22),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CarritoScreen(),
                      ),
                    );
                  },
                  tooltip: 'Carrito',
                  color: AppTheme.textDark,
                ),
              ),
              if (carrito.isNotEmpty)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.cardShadow,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      '${carrito.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Menú de opciones
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'chatbot':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ChatbotScreen(),
                    ),
                  );
                  break;
                case 'recetas':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ChatbotRecetasScreen(),
                    ),
                  );
                  break;
                case 'admin':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AdminDashboardScreen(),
                    ),
                  );
                  break;
                case 'profile':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ClienteProfileScreen(),
                    ),
                  );
                  break;
                case 'login':
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                  break;
                case 'logout':
                  ref.read(authProvider.notifier).cerrarSesion();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                  break;
              }
            },
            itemBuilder: (context) {
              // Determinar qué mostrar en el menú
              String nombreAMostrar = 'Invitado';
              if (usuario != null) {
                if (usuario.nombre != null && usuario.nombre!.isNotEmpty) {
                  nombreAMostrar = usuario.nombre!;
                } else if (usuario.email.isNotEmpty) {
                  // Si no tiene nombre pero tiene email, mostrar email o parte del email
                  nombreAMostrar = usuario.email.split('@')[0];
                } else {
                  nombreAMostrar = 'Invitado';
                }
              }

              return [
                PopupMenuItem(
                  value: 'user',
                  enabled: false,
                  child: Text(
                    nombreAMostrar,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'recetas',
                  child: Row(
                    children: [
                      Icon(Icons.restaurant_menu_rounded, size: 22),
                      SizedBox(width: 12),
                      Text('Recetas con IA'),
                    ],
                  ),
                ),
                if (usuario?.esAdmin == true)
                  const PopupMenuItem(
                    value: 'admin',
                    child: Row(
                      children: [
                        Icon(Icons.admin_panel_settings_rounded, size: 22),
                        SizedBox(width: 12),
                        Text('Administración'),
                      ],
                    ),
                  ),
                const PopupMenuDivider(),
                // Solo mostrar "Mi Perfil" si el usuario está registrado (no es invitado)
                // Los invitados no tienen perfil
                if (usuario != null && usuario.email.isNotEmpty) ...[
                  PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        Icon(Icons.person_outline_rounded, size: 22),
                        SizedBox(width: 12),
                        Text('Mi Perfil'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  // Solo mostrar "Cerrar Sesión" si el usuario está registrado
                  const PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          size: 22,
                          color: AppTheme.darkRed,
                        ),
                        SizedBox(width: 12),
                        Text('Cerrar Sesión'),
                      ],
                    ),
                  ),
                ] else ...[
                  // Si es invitado, solo mostrar "Iniciar Sesión"
                  PopupMenuItem(
                    value: 'login',
                    child: Row(
                      children: [
                        Icon(Icons.login_rounded, size: 22),
                        SizedBox(width: 12),
                        Text('Iniciar Sesión'),
                      ],
                    ),
                  ),
                ],
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Header moderno y minimalista
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            decoration: const BoxDecoration(color: Colors.white),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Barra de búsqueda moderna y minimalista
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.elevatedShadow,
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Buscar productos...',
                        hintStyle: const TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 15,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppTheme.textLight,
                          size: 22,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 20),
                                color: AppTheme.textLight,
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textDark,
                      ),
                      onChanged: (value) {
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Categorías modernas y minimalistas
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppTheme.borderColor, width: 1),
              ),
            ),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categorias.length,
              itemBuilder: (context, index) {
                final categoria = categorias[index];
                final isSelected = categoria == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCategory = categoria;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppTheme.primaryGradient : null,
                        color: isSelected ? null : AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : AppTheme.borderColor,
                          width: 1,
                        ),
                        boxShadow: isSelected ? AppTheme.cardShadow : null,
                      ),
                      child: Center(
                        child: Text(
                          categoria,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textDark,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 14,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Lista de productos
          Expanded(
            child: productos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay productos en esta categoría',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.58,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: productos.length,
                    itemBuilder: (context, index) {
                      return ProductoCard(producto: productos[index]);
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: carrito.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CarritoScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_cart_rounded),
                  label: Text(
                    'Ver Carrito - Bs. ${ref.watch(carritoTotalProvider).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            )
          : null,
      floatingActionButton: Container(
        margin: EdgeInsets.only(
          bottom: carrito.isNotEmpty ? 80 : 20,
          right: 20,
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChatbotScreen()),
            );
          },
          backgroundColor: AppTheme.primaryRed,
          elevation: 0,
          shape: const CircleBorder(),
          tooltip: 'Caserita',
          child: const Icon(
            Icons.chat_bubble_outline_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
