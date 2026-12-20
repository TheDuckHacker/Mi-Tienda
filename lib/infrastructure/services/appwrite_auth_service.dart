import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/negocio.dart';
import '../../config/models/usuario.dart';
import 'appwrite_negocios_service.dart';
import 'appwrite_sesiones_service.dart';

class AppwriteAuthService {
  static Future<Usuario?> obtenerUsuarioActual() async {
    try {
      final user = await AppwriteService.account.get();

      try {
        return await _conNegocio(await _cargarUsuarioDesdeDB(user.$id));
      } catch (e) {
        return await _conNegocio(await _crearUsuarioEnDB(user));
      }
    } catch (e) {
      // 401 (sin sesión) u otro error: no hay usuario.
      return null;
    }
  }

  static Future<Usuario> iniciarSesionConEmail({
    required String email,
    required String password,
  }) async {
    int intentos = 0;
    const maxIntentos = 3;

    while (intentos < maxIntentos) {
      try {
        await _cerrarSesionPrevia();

        final session = await AppwriteService.account
            .createEmailPasswordSession(email: email, password: password)
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () {
                throw Exception(
                  'Tiempo de espera agotado. Verifica tu conexión a internet.',
                );
              },
            );

        AppwriteService.setSession(session.secret);

        final user = await AppwriteService.account.get().timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw Exception(
              'Tiempo de espera agotado al obtener información del usuario.',
            );
          },
        );

        final usuario = await _conNegocio(await _cargarUsuarioDesdeDB(user.$id));
        await _registrarSesion(usuario.id, 'email');
        return usuario;
      } on AppwriteException catch (e) {
        if (e.message?.contains('Connection') == true ||
            e.message?.contains('connection') == true ||
            e.code == 0) {
          intentos++;
          if (intentos < maxIntentos) {
            await Future.delayed(Duration(seconds: intentos));
            continue;
          }
        }
        throw _traducirError(e);
      } catch (e) {
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('connection') ||
            errorStr.contains('timeout') ||
            errorStr.contains('closed')) {
          intentos++;
          if (intentos < maxIntentos) {
            await Future.delayed(Duration(seconds: intentos));
            continue;
          }
        }
        throw Exception('Error al iniciar sesión: $e');
      }
    }

    throw Exception(
      'No se pudo conectar con Appwrite después de $maxIntentos intentos. Verifica tu conexión a internet.',
    );
  }

  /// Crea una cuenta nueva. La cuenta nace como 'cliente' sin negocio: el
  /// siguiente paso (pantalla de onboarding) es crear un negocio o entrar
  /// a uno con su código.
  static Future<Usuario> registrarConEmail({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      await _cerrarSesionPrevia();

      try {
        final user = await AppwriteService.account.create(
          userId: ID.unique(),
          email: email,
          password: password,
          name: nombre,
        );

        try {
          await AppwriteService.tablesDB.createRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.usuariosCollectionId,
            rowId: user.$id,
            data: {
              'email': email,
              'nombre': nombre,
              'rol': 'cliente',
              'fechaCreacion': DateTime.now().toIso8601String(),
            },
            permissions: [
              Permission.read(Role.user(user.$id)),
              Permission.write(Role.user(user.$id)),
            ],
          );
        } on AppwriteException catch (e) {
          if (e.code == 404) {
            throw Exception(
              'Error: La colección de usuarios no existe en Appwrite. Verifica el ID de la colección en appwrite_config.dart.',
            );
          }
          // Otros errores (p. ej. 409): _cargarUsuarioDesdeDB lo repara al iniciar sesión.
        }

        return await iniciarSesionConEmail(email: email, password: password);
      } on AppwriteException catch (e) {
        if (e.code == 409 ||
            (e.message?.toLowerCase().contains('already exists') == true) ||
            (e.message?.toLowerCase().contains('duplicate') == true)) {
          throw Exception(
            'Ya existe una cuenta con este email. Por favor, usa "Iniciar Sesión" con tu contraseña.',
          );
        }
        throw _traducirError(e);
      }
    } on AppwriteException catch (e) {
      throw _traducirError(e);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Error al registrar: $e');
    }
  }

  static Future<Usuario> iniciarSesionAnonimo() async {
    try {
      await _cerrarSesionPrevia();

      final session = await AppwriteService.account.createAnonymousSession();
      AppwriteService.setSession(session.secret);

      final user = await AppwriteService.account.get();

      Usuario usuario;
      try {
        usuario = await _cargarUsuarioDesdeDB(user.$id);
      } catch (e) {
        usuario = await _crearInvitadoEnDB(user.$id);
      }

      usuario = await _conNegocio(usuario);
      await _registrarSesion(usuario.id, 'anonimo');
      return usuario;
    } on AppwriteException catch (e) {
      if (e.code == 429) {
        throw Exception(
          'Demasiadas solicitudes. Por favor, espera 1-2 minutos antes de intentar de nuevo.',
        );
      }
      throw Exception(
        'Error al crear sesión: ${e.message ?? "Error desconocido"}',
      );
    } catch (e) {
      throw Exception('Error al crear invitado: $e');
    }
  }

  static Future<void> cerrarSesion() async {
    try {
      try {
        final user = await AppwriteService.account.get();

        final sesionesActivas =
            await AppwriteSesionesService.obtenerSesionesActivas();
        for (var sesion in sesionesActivas) {
          if (sesion.usuarioId == user.$id && sesion.activa) {
            await AppwriteSesionesService.cerrarSesion(sesion.id);
          }
        }
      } catch (e) {
        // ignorar errores al cerrar sesiones
      }

      await AppwriteService.account.deleteSession(sessionId: 'current');
      AppwriteService.clearSession();
    } on AppwriteException catch (e) {
      AppwriteService.clearSession();
      if (e.code != 401) {
        throw _traducirError(e);
      }
    } catch (e) {
      AppwriteService.clearSession();
      throw Exception('Error al cerrar sesión: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Multi-negocio
  // ---------------------------------------------------------------------

  /// Crea un negocio nuevo cuyo dueño es [usuario], que pasa a ser 'admin'.
  /// Con [importarDatosPrevios] se asignan al negocio los productos y
  /// pedidos creados antes del modo multi-negocio.
  static Future<Usuario> crearNegocio({
    required Usuario usuario,
    required String nombre,
    bool importarDatosPrevios = false,
  }) async {
    if (!usuario.puedeCrearNegocio) {
      throw Exception('Crea una cuenta con email para abrir tu negocio.');
    }
    final nombreLimpio = nombre.trim();
    if (nombreLimpio.length < 2) {
      throw Exception('Escribe el nombre de tu negocio.');
    }

    final negocio = await AppwriteNegociosService.crear(
      nombre: nombreLimpio,
      duenoId: usuario.id,
    );

    await _guardarNegocioDelUsuario(usuario.id, negocio.id, rol: 'admin');

    if (importarDatosPrevios) {
      await AppwriteNegociosService.adoptarDatosPrevios(negocio);
    }

    return usuario.copyWith(
      rol: 'admin',
      negocioId: negocio.id,
      negocio: negocio,
    );
  }

  /// Entra a la tienda identificada por [codigo] como cliente.
  static Future<Usuario> unirseANegocio({
    required Usuario usuario,
    required String codigo,
  }) async {
    final negocio = await AppwriteNegociosService.buscarPorCodigo(codigo);
    if (negocio == null) {
      throw Exception(
        'No encontramos ninguna tienda con ese código. Revísalo e intenta de nuevo.',
      );
    }

    // El dueño no puede "cambiarse" a otra tienda sin perder la suya.
    if (usuario.esAdmin && usuario.negocioId != null) {
      throw Exception('Eres el dueño de tu tienda; no puedes entrar a otra.');
    }

    await _guardarNegocioDelUsuario(
      usuario.id,
      negocio.id,
      rol: usuario.esInvitado ? 'invitado' : 'cliente',
    );

    return usuario.copyWith(negocioId: negocio.id, negocio: negocio);
  }

  /// Un empleado entra a la tienda cuyo código de invitación canjeó.
  /// (El permiso real lo valida el servidor en cada operación.)
  static Future<Usuario> unirseComoEmpleado({
    required Usuario usuario,
    required String negocioId,
  }) async {
    final negocio = await AppwriteNegociosService.obtenerPorId(negocioId);
    if (negocio == null) {
      throw Exception('No encontramos la tienda de tu invitación.');
    }

    await _guardarNegocioDelUsuario(usuario.id, negocio.id, rol: 'empleado');
    return usuario.copyWith(
      rol: 'empleado',
      negocioId: negocio.id,
      negocio: negocio,
    );
  }

  // ---------------------------------------------------------------------
  // Internos
  // ---------------------------------------------------------------------

  static Future<void> _guardarNegocioDelUsuario(
    String usuarioId,
    String negocioId, {
    required String rol,
  }) async {
    try {
      await AppwriteService.tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.usuariosCollectionId,
        rowId: usuarioId,
        data: {'negocioId': negocioId, 'rol': rol},
      );
    } on AppwriteException catch (e) {
      throw Exception('No se pudo guardar tu tienda: ${e.message}');
    }
  }

  static Future<Usuario> _conNegocio(Usuario usuario) async {
    final negocioId = usuario.negocioId;
    if (negocioId == null) return usuario;

    try {
      final Negocio? negocio = await AppwriteNegociosService.obtenerPorId(
        negocioId,
      );
      return negocio == null ? usuario : usuario.copyWith(negocio: negocio);
    } catch (e) {
      // Sin red o tabla ausente: el usuario queda sin negocio cargado y la
      // app le pedirá elegir uno.
      return usuario;
    }
  }

  static Future<void> _cerrarSesionPrevia() async {
    try {
      await AppwriteService.account.deleteSession(sessionId: 'current');
    } catch (e) {
      // sin sesión previa
    }
    AppwriteService.clearSession();
  }

  static Future<void> _registrarSesion(String usuarioId, String tipo) async {
    try {
      await AppwriteSesionesService.registrarSesion(
        usuarioId: usuarioId,
        tipoSesion: tipo,
      );
    } catch (e) {
      // registro de sesión opcional, no bloquear el login
    }
  }

  static Future<Usuario> _crearInvitadoEnDB(String userId) async {
    final invitado = Usuario(
      id: userId,
      email: '',
      nombre: 'Invitado',
      rol: 'invitado',
      fechaCreacion: DateTime.now(),
    );

    try {
      await AppwriteService.tablesDB.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.usuariosCollectionId,
        rowId: userId,
        data: {
          'email': '',
          'nombre': 'Invitado',
          'rol': 'invitado',
          'fechaCreacion': invitado.fechaCreacion.toIso8601String(),
        },
        permissions: [
          Permission.read(Role.user(userId)),
          Permission.write(Role.user(userId)),
        ],
      );
    } catch (e) {
      // Si no se pudo guardar, seguimos con un invitado local.
    }

    return invitado;
  }

  static Future<Usuario> _cargarUsuarioDesdeDB(String userId) async {
    try {
      final document = await AppwriteService.tablesDB.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.usuariosCollectionId,
        rowId: userId,
      );
      final data = Map<String, dynamic>.from(document.data);
      data['id'] = document.$id;

      final email = data['email'] as String? ?? '';
      final rolActual = data['rol'] as String? ?? 'invitado';

      // Un invitado que ya tiene email es un cliente registrado.
      if (email.isNotEmpty && rolActual == 'invitado') {
        data['rol'] = 'cliente';
        try {
          await AppwriteService.tablesDB.updateRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.usuariosCollectionId,
            rowId: userId,
            data: {'rol': 'cliente'},
          );
        } catch (e) {
          // Si falla la sincronización, seguimos con los datos ya cargados.
        }
      }

      return Usuario.fromJson(data);
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        final user = await AppwriteService.account.get();
        return await _crearUsuarioEnDB(user);
      }
      throw _traducirError(e);
    } catch (e) {
      throw Exception('Error al cargar usuario desde DB: $e');
    }
  }

  static Future<Usuario> _crearUsuarioEnDB(models.User user) async {
    final email = user.email;
    final userName = user.name;
    final name = userName.isNotEmpty
        ? userName
        : (email.isNotEmpty ? email.split('@').first : 'Invitado');
    final rol = email.isNotEmpty ? 'cliente' : 'invitado';

    try {
      await AppwriteService.tablesDB.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.usuariosCollectionId,
        rowId: user.$id,
        data: {
          'email': email,
          'nombre': name,
          'rol': rol,
          'fechaCreacion': DateTime.now().toIso8601String(),
        },
        permissions: [
          Permission.read(Role.user(user.$id)),
          Permission.write(Role.user(user.$id)),
        ],
      );
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        throw Exception(
          'La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección.',
        );
      }
      // 409 (ya existe) u otro: devolvemos el usuario local igualmente.
    } catch (e) {
      // ignorar errores inesperados al crear usuario
    }

    return Usuario(
      id: user.$id,
      email: email,
      nombre: name,
      rol: rol,
      fechaCreacion: DateTime.now(),
    );
  }

  static Exception _traducirError(AppwriteException e) {
    final message = e.message?.toLowerCase() ?? '';

    switch (e.code) {
      case 400:
        if (message.contains('user not found') ||
            message.contains('user does not exist') ||
            message.contains('no user found')) {
          return Exception(
            'Usuario no encontrado. Por favor, regístrate primero.',
          );
        }

        if (message.contains('invalid credentials') == true ||
            message.contains('password') == true ||
            message.contains('incorrect')) {
          return Exception('Email o contraseña incorrectos.');
        }
        return Exception('Solicitud inválida: ${e.message}');
      case 401:
        if (message.contains('user not found') ||
            message.contains('user does not exist') ||
            message.contains('invalid credentials')) {
          return Exception(
            'Usuario no encontrado. Por favor, regístrate primero.',
          );
        }
        return Exception('Email o contraseña incorrectos.');
      case 404:
        return Exception(
          'Usuario no encontrado. Por favor, regístrate primero.',
        );
      case 409:
        if (message.contains('already exists') == true ||
            message.contains('duplicate') == true) {
          return Exception('Ya existe una cuenta con este email.');
        }
        return Exception('Conflicto: ${e.message}');
      case 429:
        return Exception(
          'Demasiadas solicitudes. Appwrite está bloqueando las solicitudes.\n\nPor favor, espera 1-2 minutos antes de intentar de nuevo.\n\nEsto sucede cuando intentas registrarte o iniciar sesión muchas veces en poco tiempo.',
        );
      default:
        if (message.contains('user not found') ||
            message.contains('user does not exist') ||
            message.contains('no user found')) {
          return Exception(
            'Usuario no encontrado. Por favor, regístrate primero.',
          );
        }
        return Exception('Error de Appwrite: ${e.message ?? 'Desconocido'}');
    }
  }
}
