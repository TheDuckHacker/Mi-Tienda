import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/models/usuario.dart';

class LocalAuthService {
  static const String _keyUsuarios = 'usuarios_locales';
  static const String _keyUsuarioActual = 'usuario_actual';

  /// Obtiene todos los usuarios guardados localmente
  Future<List<Map<String, dynamic>>> _obtenerUsuarios() async {
    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString(_keyUsuarios);
    if (usuariosJson == null) {
      return [];
    }
    final List<dynamic> usuariosList = json.decode(usuariosJson);
    return usuariosList.cast<Map<String, dynamic>>();
  }

  /// Guarda la lista de usuarios
  Future<void> _guardarUsuarios(List<Map<String, dynamic>> usuarios) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsuarios, json.encode(usuarios));
  }

  /// Registra un nuevo usuario localmente7
  Future<Usuario> registrarUsuario({
    required String email,
    required String password,
    required String nombre,
  }) async {
    final usuarios = await _obtenerUsuarios();

    // Verificar si el email ya existe
    if (usuarios.any((u) => u['email'] == email)) {
      throw Exception('Este email ya está registrado');
    }

    // Determinar el rol según el email
    final esAdmin = email.toLowerCase() == 'admin@jichi.com';
    final rolFinal = esAdmin
        ? 'admin'
        : 'cliente'; // Si tiene email y no es admin, es cliente

    final nuevoUsuario = {
      'id': 'local-${DateTime.now().millisecondsSinceEpoch}',
      'email': email,
      'password': password, // En producción, debería estar hasheado
      'nombre': nombre,
      'rol': rolFinal,
      'fechaCreacion': DateTime.now().toIso8601String(),
    };

    usuarios.add(nuevoUsuario);
    await _guardarUsuarios(usuarios);

    return Usuario(
      id: nuevoUsuario['id'] as String,
      email: email,
      nombre: nombre,
      rol: rolFinal,
      fechaCreacion: DateTime.now(),
    );
  }

  /// Inicia sesión con email y contraseña
  Future<Usuario?> iniciarSesion({
    required String email,
    required String password,
  }) async {
    final usuarios = await _obtenerUsuarios();
    final usuarioData = usuarios.firstWhere(
      (u) => u['email'] == email && u['password'] == password,
      orElse: () => {},
    );

    if (usuarioData.isEmpty) {
      return null;
    }

    // Guardar usuario actual
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsuarioActual, json.encode(usuarioData));

    return Usuario(
      id: usuarioData['id'] as String,
      email: usuarioData['email'] as String,
      nombre: usuarioData['nombre'] as String?,
      rol: usuarioData['rol'] as String? ?? 'invitado',
      fechaCreacion: DateTime.parse(usuarioData['fechaCreacion'] as String),
    );
  }

  /// Obtiene el usuario actual guardado
  Future<Usuario?> obtenerUsuarioActual() async {
    final prefs = await SharedPreferences.getInstance();
    final usuarioJson = prefs.getString(_keyUsuarioActual);
    if (usuarioJson == null) {
      return null;
    }

    final usuarioData = json.decode(usuarioJson) as Map<String, dynamic>;
    return Usuario(
      id: usuarioData['id'] as String,
      email: usuarioData['email'] as String,
      nombre: usuarioData['nombre'] as String?,
      rol: usuarioData['rol'] as String? ?? 'invitado',
      fechaCreacion: DateTime.parse(usuarioData['fechaCreacion'] as String),
    );
  }

  /// Cierra sesión
  Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUsuarioActual);
  }

  /// Crea un usuario invitado local
  Future<Usuario> crearInvitado({String? nombre}) async {
    try {
      final nombreInvitado = nombre?.trim() ?? 'Invitado';
      final usuarioInvitado = Usuario(
        id: 'invitado-${DateTime.now().millisecondsSinceEpoch}',
        email: '',
        nombre: nombreInvitado.isEmpty ? 'Invitado' : nombreInvitado,
        rol: 'invitado',
        fechaCreacion: DateTime.now(),
      );

      // Guardar usuario actual
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _keyUsuarioActual,
          json.encode({
            'id': usuarioInvitado.id,
            'email': '',
            'nombre': usuarioInvitado.nombre,
            'rol': 'invitado',
            'fechaCreacion': usuarioInvitado.fechaCreacion.toIso8601String(),
          }),
        );
      } catch (e) {
        // Si falla guardar en SharedPreferences, continuar de todas formas
        print(
          '⚠️ No se pudo guardar usuario invitado en SharedPreferences: $e',
        );
        // Retornar el usuario de todas formas
      }

      return usuarioInvitado;
    } catch (e) {
      print('❌ Error creando usuario invitado: $e');
      // Si todo falla, crear un usuario básico sin guardar
      return Usuario(
        id: 'invitado-${DateTime.now().millisecondsSinceEpoch}',
        email: '',
        nombre: nombre?.trim() ?? 'Invitado',
        rol: 'invitado',
        fechaCreacion: DateTime.now(),
      );
    }
  }
}
