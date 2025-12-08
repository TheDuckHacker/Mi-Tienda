import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/models/usuario.dart';

class LocalAuthService {
  static const String _keyUsuarios = 'usuarios_locales';
  static const String _keyUsuarioActual = 'usuario_actual';

  Future<List<Map<String, dynamic>>> _obtenerUsuarios() async {
    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString(_keyUsuarios);
    if (usuariosJson == null) {
      return [];
    }
    final List<dynamic> usuariosList = json.decode(usuariosJson);
    return usuariosList.cast<Map<String, dynamic>>();
  }

  Future<void> _guardarUsuarios(List<Map<String, dynamic>> usuarios) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsuarios, json.encode(usuarios));
  }

  Future<Usuario> registrarUsuario({
    required String email,
    required String password,
    required String nombre,
  }) async {
    final usuarios = await _obtenerUsuarios();

    if (usuarios.any((u) => u['email'] == email)) {
      throw Exception('Este email ya está registrado');
    }

    final esAdmin = email.toLowerCase() == 'admin@jichi.com';
    final rolFinal = esAdmin
        ? 'admin'
        : 'cliente';

    final nuevoUsuario = {
      'id': 'local-${DateTime.now().millisecondsSinceEpoch}',
      'email': email,
      'password': password,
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

  Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUsuarioActual);
  }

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

        print(
          '⚠️ No se pudo guardar usuario invitado en SharedPreferences: $e',
        );

      }

      return usuarioInvitado;
    } catch (e) {
      print('❌ Error creando usuario invitado: $e');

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
