import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/usuario.dart';
import '../infrastructure/services/appwrite_auth_service.dart';

part 'auth_provider.g.dart';

@riverpod
class Auth extends _$Auth {
  bool _yaInicializado = false;

  @override
  Usuario? build() {
    if (!_yaInicializado) {
      _yaInicializado = true;
      Future.microtask(() => _cargarUsuario());
    }
    return null;
  }

  Future<void> _cargarUsuario() async {
    try {
      final usuario = await AppwriteAuthService.obtenerUsuarioActual();
      if (usuario != null && ref.mounted) {
        state = usuario;
      }
    } catch (e) {
      // Sin sesión activa o sin red: el usuario sigue como invitado.
    }
  }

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
      rethrow;
    }
  }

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
      rethrow;
    }
  }

  Future<Usuario> iniciarSesionInvitado() async {
    try {
      final usuario = await AppwriteAuthService.iniciarSesionAnonimo();
      if (ref.mounted) {
        state = usuario;
      }
      return usuario;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await AppwriteAuthService.cerrarSesion();
      if (ref.mounted) {
        state = null;
      }
    } catch (e) {
      if (ref.mounted) {
        state = null;
      }
    }
  }
}
