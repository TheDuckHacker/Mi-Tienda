import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/models/usuario.dart';
import '../infrastructure/services/appwrite_auth_service.dart';
import '../infrastructure/services/negocio_contexto.dart';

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

  /// Publica el usuario y, antes que nada, su negocio en [NegocioContexto]
  /// para que los servicios filtren los datos del negocio correcto.
  void _publicar(Usuario? usuario) {
    NegocioContexto.actual = usuario?.negocio;
    if (ref.mounted) {
      state = usuario;
    }
  }

  Future<void> _cargarUsuario() async {
    try {
      final usuario = await AppwriteAuthService.obtenerUsuarioActual();
      if (usuario != null) {
        _publicar(usuario);
      }
    } catch (e) {
      // Sin sesión activa o sin red: el usuario sigue como invitado.
    }
  }

  Future<Usuario> iniciarSesionConEmail({
    required String email,
    required String password,
  }) async {
    final usuario = await AppwriteAuthService.iniciarSesionConEmail(
      email: email,
      password: password,
    );
    _publicar(usuario);
    return usuario;
  }

  Future<Usuario> registrarConEmail({
    required String email,
    required String password,
    required String nombre,
  }) async {
    final usuario = await AppwriteAuthService.registrarConEmail(
      email: email,
      password: password,
      nombre: nombre,
    );
    _publicar(usuario);
    return usuario;
  }

  Future<Usuario> iniciarSesionInvitado() async {
    final usuario = await AppwriteAuthService.iniciarSesionAnonimo();
    _publicar(usuario);
    return usuario;
  }

  /// Abre un negocio nuevo para el usuario actual (pasa a ser 'admin').
  Future<Usuario> crearNegocio({
    required String nombre,
    bool importarDatosPrevios = false,
  }) async {
    final actual = state;
    if (actual == null) throw Exception('Inicia sesión primero.');

    final usuario = await AppwriteAuthService.crearNegocio(
      usuario: actual,
      nombre: nombre,
      importarDatosPrevios: importarDatosPrevios,
    );
    _publicar(usuario);
    return usuario;
  }

  /// Entra a una tienda existente usando su código.
  Future<Usuario> unirseANegocio(String codigo) async {
    final actual = state;
    if (actual == null) throw Exception('Inicia sesión primero.');

    final usuario = await AppwriteAuthService.unirseANegocio(
      usuario: actual,
      codigo: codigo,
    );
    _publicar(usuario);
    return usuario;
  }

  /// Entra como empleado a la tienda de una invitación ya canjeada.
  Future<Usuario> unirseComoEmpleado(String negocioId) async {
    final actual = state;
    if (actual == null) throw Exception('Inicia sesión primero.');

    final usuario = await AppwriteAuthService.unirseComoEmpleado(
      usuario: actual,
      negocioId: negocioId,
    );
    _publicar(usuario);
    return usuario;
  }

  Future<void> cerrarSesion() async {
    try {
      await AppwriteAuthService.cerrarSesion();
    } catch (e) {
      // Aun si falla el cierre remoto, limpiamos el estado local.
    }
    _publicar(null);
  }
}
