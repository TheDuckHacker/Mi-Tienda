import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/usuario.dart';
import '../infrestructure/services/appwrite_auth_service.dart';

part 'auth_provider.g.dart';

@riverpod
class Auth extends _$Auth {
  bool _yaInicializado = false;

  @override
  Usuario? build() {
    // Cargar usuario actual solo una vez (Appwrite ya está inicializado en main.dart)
    // Usar un microtask para no bloquear el hilo principal
    if (!_yaInicializado) {
      _yaInicializado = true;
      // Usar un microtask para cargar el usuario de forma asíncrona sin bloquear
      Future.microtask(() => _cargarUsuario());
    }
    return null;
  }

  Future<void> _cargarUsuario() async {
    try {
      // Cargar usuario actual (Appwrite ya está inicializado)
      final usuario = await AppwriteAuthService.obtenerUsuarioActual();
      if (usuario != null && ref.mounted) {
        state = usuario;
      }
    } catch (e) {
      // Continuar sin usuario - mostrará login
      // No imprimir errores aquí para evitar saturar los logs durante la inicialización
    }
  }

  /// Iniciar sesión con email y contraseña
  Future<Usuario> iniciarSesionConEmail({
    required String email,
    required String password,
  }) async {
    try {
      final usuario = await AppwriteAuthService.iniciarSesionConEmail(
        email: email,
        password: password,
      );
      if (ref.mounted) {
        state = usuario;
      }
      return usuario;
    } catch (e) {
      print('❌ Error al iniciar sesión: $e');
      rethrow;
    }
  }

  /// Registrar nuevo usuario
  Future<Usuario> registrarConEmail({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      final usuario = await AppwriteAuthService.registrarConEmail(
        email: email,
        password: password,
        nombre: nombre,
      );
      if (ref.mounted) {
        state = usuario;
      }
      return usuario;
    } catch (e) {
      print('❌ Error al registrar: $e');
      rethrow;
    }
  }

  /// Iniciar sesión como invitado
  Future<Usuario> iniciarSesionInvitado() async {
    try {
      final usuario = await AppwriteAuthService.iniciarSesionAnonimo();
      if (ref.mounted) {
        state = usuario;
      }
      return usuario;
    } catch (e) {
      print('❌ Error al iniciar sesión como invitado: $e');
      rethrow;
    }
  }

  /// Cerrar sesión
  Future<void> cerrarSesion() async {
    try {
      await AppwriteAuthService.cerrarSesion();
      if (ref.mounted) {
        state = null;
      }
    } catch (e) {
      print('❌ Error al cerrar sesión: $e');
      // Limpiar estado local aunque falle en el servidor
      if (ref.mounted) {
        state = null;
      }
    }
  }
}
