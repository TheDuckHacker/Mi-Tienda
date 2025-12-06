import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../config/theme.dart';
import '../../../config/models/usuario.dart';
import '../../../infrestructure/services/appwrite_service.dart';
import '../../../config/appwrite_config.dart';

class AdminUsuariosScreen extends ConsumerStatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  ConsumerState<AdminUsuariosScreen> createState() =>
      _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends ConsumerState<AdminUsuariosScreen> {
  bool _appwriteInicializado = false;
  String _filtroRol = 'Todos';

  @override
  void initState() {
    super.initState();
    _inicializarAppwrite();
  }

  Future<void> _inicializarAppwrite() async {
    try {
      await AppwriteService.initialize();
      if (mounted) {
        setState(() {
          _appwriteInicializado = true;
        });
      }
    } catch (e) {
      print('⚠️ Error inicializando Appwrite: $e');
    }
  }

  Future<List<Usuario>> _cargarUsuarios() async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
      );

      return response.documents
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            return Usuario.fromJson(data);
          })
          .toList();
    } catch (e) {
      print('⚠️ Error cargando usuarios: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_appwriteInicializado) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Gestión de Usuarios',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 20,
              letterSpacing: -0.5,
              color: AppTheme.textDark,
            ),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Gestión de Usuarios',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: AppTheme.textDark,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: AppTheme.textDark),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          // Filtros
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: Row(
              children: [
                const Text(
                  'Filtrar por rol:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['Todos', 'admin', 'cliente', 'invitado']
                          .map((rol) {
                        final isSelected = _filtroRol == rol;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(rol.toUpperCase()),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _filtroRol = rol;
                              });
                            },
                            selectedColor: AppTheme.primaryRed.withValues(alpha: 0.2),
                            checkmarkColor: AppTheme.primaryRed,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppTheme.primaryRed
                                  : AppTheme.textDark,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Lista de usuarios
          Expanded(
            child: FutureBuilder<List<Usuario>>(
              future: _cargarUsuarios(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: AppTheme.darkRed),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => setState(() {}),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                final usuarios = snapshot.data ?? [];
                final usuariosFiltrados = _filtroRol == 'Todos'
                    ? usuarios
                    : usuarios.where((u) => u.rol == _filtroRol).toList();

                if (usuariosFiltrados.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline_rounded,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No hay usuarios${_filtroRol != 'Todos' ? ' con rol $_filtroRol' : ''}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {});
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: usuariosFiltrados.length,
                    itemBuilder: (context, index) {
                      final usuario = usuariosFiltrados[index];
                      return _buildUsuarioCard(usuario);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsuarioCard(Usuario usuario) {
    final nombre = usuario.nombre ?? 'Sin nombre';
    final email = usuario.email;
    final rol = usuario.rol;
    final fechaTexto = DateFormat('dd/MM/yyyy').format(usuario.fechaCreacion);

    Color rolColor;
    IconData rolIcon;
    switch (rol) {
      case 'admin':
        rolColor = AppTheme.primaryRed;
        rolIcon = Icons.admin_panel_settings_rounded;
        break;
      case 'cliente':
        rolColor = Colors.blue;
        rolIcon = Icons.person_rounded;
        break;
      default:
        rolColor = AppTheme.textLight;
        rolIcon = Icons.person_outline_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: rolColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(rolIcon, color: rolColor, size: 24),
            ),
            const SizedBox(width: 16),
            // Información
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textLight,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: rolColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          rol.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: rolColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        fechaTexto,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
