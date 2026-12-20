import 'package:appwrite/appwrite.dart' show Query;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../config/theme.dart';
import '../../../config/models/usuario.dart';
import '../../../config/models/sesion_usuario.dart';
import '../../../infrastructure/services/appwrite_service.dart';
import '../../../infrastructure/services/negocio_contexto.dart';
import '../../../config/appwrite_config.dart';
import '../../../infrastructure/services/appwrite_sesiones_service.dart';

class AdminUsuariosScreen extends ConsumerStatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  ConsumerState<AdminUsuariosScreen> createState() =>
      _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends ConsumerState<AdminUsuariosScreen> {
  bool _appwriteInicializado = false;
  String _filtroRol = 'Todos';
  String _filtroConexion = 'Todos'; // Todos, Conectados, Ultimas24h, Ultimos7d
  Future<List<Usuario>>? _futureUsuarios;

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
          _futureUsuarios = _cargarUsuarios();
        });
      }
    } catch (e) {
      // Si Appwrite no inicializa, la pantalla queda en estado de carga vacío.
    }
  }

  void _recargarUsuarios() {
    setState(() {
      _futureUsuarios = _cargarUsuarios();
    });
  }

  Future<List<Usuario>> _cargarUsuarios() async {
    try {
      // Solo los usuarios de este negocio (el dueño y sus clientes).
      final filas = await AppwriteService.listarTodasLasFilas(
        tableId: AppwriteConfig.usuariosCollectionId,
        queries: [Query.equal('negocioId', NegocioContexto.idRequerido)],
      );

      return filas
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data);
            data['id'] = doc.$id;
            return Usuario.fromJson(data);
          })
          .toList();
    } catch (e) {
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
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppTheme.textDark,
            ),
            onSelected: (value) async {
              if (value == 'eliminar_todas_sesiones') {
                await _mostrarDialogoEliminarTodasLasSesiones(context);
              } else if (value == 'eliminar_sesiones_antiguas') {
                await _mostrarDialogoEliminarSesionesAntiguas(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'eliminar_todas_sesiones',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar todas las sesiones'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'eliminar_sesiones_antiguas',
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar sesiones antiguas'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                Row(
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'Filtrar por conexión:',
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
                          children: [
                            'Todos',
                            'Conectados',
                            'Últimas 24h',
                            'Últimos 7d'
                          ].map((conexion) {
                            final isSelected = _filtroConexion == conexion;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(conexion),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    _filtroConexion = conexion;
                                  });
                                },
                                selectedColor: AppTheme.greenSuccess.withValues(alpha: 0.15),
                                checkmarkColor: AppTheme.greenSuccess,
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? AppTheme.greenSuccess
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
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: FutureBuilder<List<Usuario>>(
              future: _futureUsuarios,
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
                          onPressed: _recargarUsuarios,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                final usuarios = snapshot.data ?? [];
                return FutureBuilder<Map<String, dynamic>>(
                  future: _aplicarFiltros(usuarios),
                  builder: (context, filterSnapshot) {
                    if (filterSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final usuariosFiltrados =
                        filterSnapshot.data?['usuarios'] as List<Usuario>? ?? [];
                    final estadisticas =
                        filterSnapshot.data?['estadisticas'] as Map<String, dynamic>? ?? {};
                    final estadisticasPorUsuario =
                        filterSnapshot.data?['estadisticasPorUsuario']
                                as Map<String, Map<String, dynamic>>? ??
                            {};

                if (usuariosFiltrados.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline_rounded,
                            size: 64, color: AppTheme.iconMuted),
                        const SizedBox(height: 16),
                        Text(
                              'No hay usuarios que coincidan con los filtros',
                          style: TextStyle(color: AppTheme.textLight),
                        ),
                      ],
                    ),
                  );
                }

                    return Column(
                      children: [
                        if (estadisticas.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AppTheme.borderColor, width: 1),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStatItem(
                                  'Total',
                                  '${estadisticas['total'] ?? 0}',
                                  Icons.people_rounded,
                                  AppTheme.primaryRed,
                                ),
                                _buildStatItem(
                                  'Conectados',
                                  '${estadisticas['conectados'] ?? 0}',
                                  Icons.wifi_rounded,
                                  AppTheme.greenSuccess,
                                ),
                                _buildStatItem(
                                  'Últimas 24h',
                                  '${estadisticas['ultimas24h'] ?? 0}',
                                  Icons.access_time_rounded,
                                  AppTheme.textDark,
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: RefreshIndicator(
                  onRefresh: () async {
                    _recargarUsuarios();
                    await _futureUsuarios;
                  },
                  child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: usuariosFiltrados.length,
                    itemBuilder: (context, index) {
                      final usuario = usuariosFiltrados[index];
                      return _buildUsuarioCard(
                        usuario,
                        estadisticasPorUsuario[usuario.id],
                      );
                    },
                  ),
                          ),
                        ),
                      ],
                    );
                  },
                );

              },
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _aplicarFiltros(List<Usuario> usuarios) async {
    List<Usuario> filtrados = _filtroRol == 'Todos'
        ? usuarios
        : usuarios.where((u) => u.rol == _filtroRol).toList();

    // Cargamos TODAS las sesiones una sola vez (1 request) y de ahí derivamos
    // todo lo demás en memoria — antes hacíamos 1 request por usuario.
    List<SesionUsuario> todasLasSesiones = [];
    try {
      todasLasSesiones =
          await AppwriteSesionesService.obtenerTodasLasSesiones();
    } catch (e) {
      // Si falla, estadísticas quedan en 0
    }

    final ahora = DateTime.now();
    final hace24h = ahora.subtract(const Duration(hours: 24));
    final hace7d = ahora.subtract(const Duration(days: 7));

    final sesionesActivas = todasLasSesiones.where((s) => s.activa).toList();
    final usuariosIdsConectadosAhora =
        sesionesActivas.map((s) => s.usuarioId).toSet();
    final usuariosConectados24h = todasLasSesiones
        .where((s) => s.fechaInicio.isAfter(hace24h))
        .map((s) => s.usuarioId)
        .toSet();
    final usuariosConectados7d = todasLasSesiones
        .where((s) => s.fechaInicio.isAfter(hace7d))
        .map((s) => s.usuarioId)
        .toSet();

    if (_filtroConexion != 'Todos') {
      Set<String> usuariosIdsConectados = {};
      if (_filtroConexion == 'Conectados') {
        usuariosIdsConectados = usuariosIdsConectadosAhora;
      } else if (_filtroConexion == 'Últimas 24h') {
        usuariosIdsConectados = usuariosConectados24h;
      } else if (_filtroConexion == 'Últimos 7d') {
        usuariosIdsConectados = usuariosConectados7d;
      }

      filtrados = filtrados
          .where((u) => usuariosIdsConectados.contains(u.id))
          .toList();
    }

    // Estadísticas por usuario calculadas en memoria (antes: 1 request c/u).
    final estadisticasPorUsuario = <String, Map<String, dynamic>>{};
    for (final u in filtrados) {
      final sesionesDelUsuario =
          todasLasSesiones.where((s) => s.usuarioId == u.id).toList()
            ..sort((a, b) => b.fechaInicio.compareTo(a.fechaInicio));
      estadisticasPorUsuario[u.id] = {
        'totalSesiones': sesionesDelUsuario.length,
        'sesionesActivas': sesionesDelUsuario.where((s) => s.activa).length,
        'ultimas24Horas': sesionesDelUsuario
            .where((s) => s.fechaInicio.isAfter(hace24h))
            .length,
        'ultimos7Dias': sesionesDelUsuario
            .where((s) => s.fechaInicio.isAfter(hace7d))
            .length,
        'ultimaSesion':
            sesionesDelUsuario.isNotEmpty ? sesionesDelUsuario.first : null,
      };
    }

    final estadisticas = {
      'total': filtrados.length,
      'conectados': usuariosIdsConectadosAhora.length,
      'ultimas24h': usuariosConectados24h.length,
    };

    return {
      'usuarios': filtrados,
      'estadisticas': estadisticas,
      'estadisticasPorUsuario': estadisticasPorUsuario,
    };
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textLight,
          ),
        ),
      ],
    );
  }

  Widget _buildUsuarioCard(Usuario usuario, Map<String, dynamic>? estadisticas) {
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
      case 'empleado':
        rolColor = AppTheme.textDark;
        rolIcon = Icons.badge_rounded;
        break;
      case 'cliente':
        rolColor = AppTheme.textDark;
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
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: rolColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        fechaTexto,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLight,
                        ),
                      ),
                    ],
                  ),
                  if (estadisticas != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (estadisticas['sesionesActivas'] != null &&
                            (estadisticas['sesionesActivas'] as int) > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
              ),
                            decoration: BoxDecoration(
                              color: AppTheme.greenSuccess.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.wifi_rounded,
                                  size: 12,
                                  color: AppTheme.greenSuccess,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Conectado',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.greenSuccess,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (estadisticas['ultimaSesion'] != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            'Última: ${_formatearUltimaConexion(estadisticas['ultimaSesion'])}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textLight,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (estadisticas['totalSesiones'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 12,
                              color: AppTheme.textLight,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${estadisticas['totalSesiones']} sesión${(estadisticas['totalSesiones'] as int) != 1 ? 'es' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textLight,
                              ),
                            ),
                            if (estadisticas['ultimos7Dias'] != null &&
                                (estadisticas['ultimos7Dias'] as int) > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                '• ${estadisticas['ultimos7Dias']} en 7 días',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (estadisticas != null &&
                estadisticas['totalSesiones'] != null &&
                (estadisticas['totalSesiones'] as int) > 0)
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppTheme.textLight,
                ),
                tooltip: 'Eliminar sesiones de este usuario',
                onPressed: () => _eliminarSesionesUsuario(context, usuario),
            ),
          ],
        ),
      ),
    );
  }

  String _formatearUltimaConexion(dynamic ultimaSesion) {
    if (ultimaSesion == null) return 'Nunca';
    
    try {
      DateTime fechaInicio;
      
      if (ultimaSesion is SesionUsuario) {
        fechaInicio = ultimaSesion.fechaInicio;
      } else if (ultimaSesion is Map && ultimaSesion.containsKey('fechaInicio')) {
        final fecha = ultimaSesion['fechaInicio'];
        if (fecha is DateTime) {
          fechaInicio = fecha;
        } else if (fecha is String) {
          fechaInicio = DateTime.parse(fecha);
        } else {
          return 'Reciente';
        }
      } else {
        return 'Reciente';
      }

      final ahora = DateTime.now();
      final diferencia = ahora.difference(fechaInicio);

      if (diferencia.inMinutes < 1) {
        return 'Ahora';
      } else if (diferencia.inHours < 1) {
        return 'Hace ${diferencia.inMinutes} min';
      } else if (diferencia.inDays < 1) {
        return 'Hace ${diferencia.inHours} h';
      } else if (diferencia.inDays < 7) {
        return 'Hace ${diferencia.inDays} d';
      } else {
        return DateFormat('dd/MM/yyyy').format(fechaInicio);
      }
    } catch (e) {
      return 'Reciente';
    }
  }

  Future<void> _mostrarDialogoEliminarTodasLasSesiones(
    BuildContext context,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar todas las sesiones?'),
        content: const Text(
          'Esta acción eliminará TODAS las sesiones de todos los usuarios. Esto reiniciará las estadísticas de conexiones. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar todas'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwriteSesionesService.eliminarTodasLasSesiones();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Todas las sesiones han sido eliminadas'),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          _recargarUsuarios();
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar sesiones: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }

  Future<void> _mostrarDialogoEliminarSesionesAntiguas(
    BuildContext context,
  ) async {
    final ahora = DateTime.now();
    final hace30Dias = ahora.subtract(const Duration(days: 30));

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar sesiones antiguas?'),
        content: Text(
          'Esta acción eliminará todas las sesiones anteriores al ${DateFormat('dd/MM/yyyy').format(hace30Dias)}. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwriteSesionesService.eliminarSesionesAntiguas(hace30Dias);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sesiones antiguas eliminadas'),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          _recargarUsuarios();
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar sesiones: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }

  Future<void> _eliminarSesionesUsuario(
    BuildContext context,
    Usuario usuario,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar sesiones del usuario?'),
        content: Text(
          'Esta acción eliminará todas las sesiones de "${usuario.nombre ?? usuario.email}". Esto reiniciará las estadísticas de conexión de este usuario. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwriteSesionesService.eliminarSesionesUsuario(usuario.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Sesiones de ${usuario.nombre ?? usuario.email} eliminadas',
              ),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          _recargarUsuarios();
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar sesiones: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }
}
