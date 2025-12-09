import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/usuario.dart';
import 'appwrite_sesiones_service.dart';

class AppwriteAuthService {
  static Future<Usuario?> obtenerUsuarioActual() async {
    try {
      final user = await AppwriteService.account.get();

      try {
        final usuario = await _cargarUsuarioDesdeDB(user.$id);
        return usuario;
      } catch (e) {
        return await _crearUsuarioEnDB(user);
      }
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        return null;
      }
      return null;
    } catch (e) {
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
        try {
          await AppwriteService.account.deleteSession(sessionId: 'current');
          AppwriteService.clearSession();
        } catch (e) {
          if (e is AppwriteException && e.code == 401) {
            AppwriteService.clearSession();
          } else {}
        }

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

        final usuario = await _cargarUsuarioDesdeDB(user.$id);

        final emailUsuario = usuario.email.toLowerCase();
        String rolFinal = usuario.rol;

        if (emailUsuario == 'admin@jichi.com' && usuario.rol != 'admin') {
          print(
            '⚠️ Usuario admin detectado pero rol incorrecto, corrigiendo...',
          );
          rolFinal = 'admin';
        } else if (emailUsuario.isNotEmpty && usuario.rol == 'invitado') {
          print(
            '⚠️ Usuario con email tiene rol "invitado", corrigiendo a "cliente"...',
          );
          rolFinal = 'cliente';
        }

        if (rolFinal != usuario.rol) {
          final usuarioActualizado = Usuario(
            id: usuario.id,
            email: usuario.email,
            nombre: usuario.nombre,
            rol: rolFinal,
            fechaCreacion: usuario.fechaCreacion,
          );
          
          // Registrar sesión
          try {
            await AppwriteSesionesService.registrarSesion(
              usuarioId: usuarioActualizado.id,
              tipoSesion: 'email',
            );
          } catch (e) {
            // No fallar si no se puede registrar la sesión
            print('⚠️ No se pudo registrar sesión: $e');
          }
          
          return usuarioActualizado;
        }

        // Registrar sesión
        try {
          await AppwriteSesionesService.registrarSesion(
            usuarioId: usuario.id,
            tipoSesion: 'email',
          );
        } catch (e) {
          // No fallar si no se puede registrar la sesión
          print('⚠️ No se pudo registrar sesión: $e');
        }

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
            print(
              '⚠️ Error de conexión (intento $intentos/$maxIntentos), reintentando...',
            );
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

  static Future<Usuario> registrarConEmail({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      try {
        await AppwriteService.account.deleteSession(sessionId: 'current');
        AppwriteService.clearSession();
      } catch (e) {
        if (e is AppwriteException && e.code == 401) {
          AppwriteService.clearSession();
        } else {}
      }

      try {
        final user = await AppwriteService.account.create(
          userId: ID.unique(),
          email: email,
          password: password,
          name: nombre,
        );

        final esAdmin = email.toLowerCase() == 'admin@jichi.com';
        final rolFinal = esAdmin ? 'admin' : 'cliente';

        try {
          await AppwriteService.databases.createDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.usuariosCollectionId,
            documentId: user.$id,
            data: {
              'email': email,
              'nombre': nombre,
              'rol': rolFinal,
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
              'Error: La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección en Appwrite Console y actualiza appwrite_config.dart. Revisa los logs para más detalles.',
            );
          }

          // Si el documento ya existe (409), intentar actualizarlo
          if (e.code == 409) {
            try {
              print('⚠️ Usuario ya existe en DB, actualizando datos...');
              await AppwriteService.databases.updateDocument(
                databaseId: AppwriteConfig.databaseId,
                collectionId: AppwriteConfig.usuariosCollectionId,
                documentId: user.$id,
                data: {
                  'email': email,
                  'nombre': nombre,
                  'rol': rolFinal,
                },
              );
              print('✅ Usuario actualizado correctamente');
            } catch (updateError) {
              print('⚠️ Error al actualizar usuario existente: $updateError');
              // Continuar, el usuario se cargará correctamente en iniciarSesionConEmail
            }
          } else {
            // Para otros errores, lanzar excepción
            print('⚠️ Error al crear documento de usuario: ${e.message}');
            // No lanzar excepción aquí, dejar que iniciarSesionConEmail intente cargar el usuario
          }
        } catch (e) {
          print('⚠️ Error inesperado al crear documento: $e');
          // Continuar, el usuario se cargará correctamente en iniciarSesionConEmail
        }

        return await iniciarSesionConEmail(email: email, password: password);
      } on AppwriteException catch (e) {
        if (e.code == 409 ||
            (e.message?.toLowerCase().contains('already exists') == true) ||
            (e.message?.toLowerCase().contains('duplicate') == true)) {
          try {
            final usuario = await iniciarSesionConEmail(
              email: email,
              password: password,
            );
            return usuario;
          } on AppwriteException catch (loginError) {
            if (loginError.code == 401 ||
                loginError.message?.toLowerCase().contains(
                      'invalid credentials',
                    ) ==
                    true ||
                loginError.message?.toLowerCase().contains('password') ==
                    true) {
              throw Exception(
                'Ya existe una cuenta con este email. Por favor, usa "Iniciar Sesión" con tu contraseña correcta.',
              );
            }
            throw Exception(
              'Ya existe una cuenta con este email. Si es tu cuenta, usa "Iniciar Sesión" en lugar de "Registrarse".',
            );
          } catch (loginError) {
            throw Exception(
              'Ya existe una cuenta con este email. Por favor, usa "Iniciar Sesión" con tu contraseña correcta.',
            );
          }
        }

        final errorTraducido = _traducirError(e);
        throw errorTraducido;
      } catch (e) {
        rethrow;
      }
    } on AppwriteException catch (e) {
      throw _traducirError(e);
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Error al registrar: $e');
    }
  }

  static Future<Usuario> iniciarSesionAnonimo() async {
    try {
      try {
        await AppwriteService.account.deleteSession(sessionId: 'current');
        AppwriteService.clearSession();
      } catch (e) {
        if (e is AppwriteException && e.code == 401) {
          AppwriteService.clearSession();
        }
      }

      final session = await AppwriteService.account.createAnonymousSession();
      AppwriteService.setSession(session.secret);

      final user = await AppwriteService.account.get();

      try {
        final usuarioExistente = await _cargarUsuarioDesdeDB(user.$id);
        return usuarioExistente;
      } catch (e) {
        try {
          await AppwriteService.databases.createDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.usuariosCollectionId,
            documentId: user.$id,
            data: {
              'email': '',
              'nombre': 'Invitado',
              'rol': 'invitado',
              'fechaCreacion': DateTime.now().toIso8601String(),
            },
            permissions: [
              Permission.read(Role.user(user.$id)),
              Permission.write(Role.user(user.$id)),
            ],
          );
        } on AppwriteException catch (e) {
          if (e.code == 409) {
            try {
              final usuarioExistente = await _cargarUsuarioDesdeDB(user.$id);
              return usuarioExistente;
            } catch (loadError) {
              return Usuario(
                id: user.$id,
                email: '',
                nombre: 'Invitado',
                rol: 'invitado',
                fechaCreacion: DateTime.now(),
              );
            }
          }
          if (e.code == 404) {
            throw Exception(
              'La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección en Appwrite Console.',
            );
          }
        }
      }

      try {
        final usuarioCreado = await _cargarUsuarioDesdeDB(user.$id);
        
        // Registrar sesión
        try {
          await AppwriteSesionesService.registrarSesion(
            usuarioId: usuarioCreado.id,
            tipoSesion: 'anonimo',
          );
        } catch (e) {
          print('⚠️ No se pudo registrar sesión: $e');
        }
        
        return usuarioCreado;
      } catch (e) {
        final usuarioInvitado = Usuario(
          id: user.$id,
          email: '',
          nombre: 'Invitado',
          rol: 'invitado',
          fechaCreacion: DateTime.now(),
        );
        
        // Registrar sesión
        try {
          await AppwriteSesionesService.registrarSesion(
            usuarioId: usuarioInvitado.id,
            tipoSesion: 'anonimo',
          );
        } catch (e) {
          print('⚠️ No se pudo registrar sesión: $e');
        }
        
        return usuarioInvitado;
      }
    } on AppwriteException catch (e) {
      if (e.code == 429) {
        throw Exception(
          'Demasiadas solicitudes. Por favor, espera 1-2 minutos antes de intentar de nuevo.',
        );
      }
      throw Exception(
        'Error al crear invitado: ${e.message ?? "Error desconocido"}',
      );
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Error al crear invitado: $e');
    }
  }

  static Future<void> cerrarSesion() async {
    try {
      // Obtener usuario actual antes de cerrar sesión
      try {
        final user = await AppwriteService.account.get();
        // Cerrar sesiones activas del usuario
        final sesionesActivas = await AppwriteSesionesService.obtenerSesionesActivas();
        for (var sesion in sesionesActivas) {
          if (sesion.usuarioId == user.$id && sesion.activa) {
            await AppwriteSesionesService.cerrarSesion(sesion.id);
          }
        }
      } catch (e) {
        // Continuar aunque no se puedan cerrar las sesiones
        print('⚠️ No se pudieron cerrar sesiones: $e');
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

  static Future<Usuario> _cargarUsuarioDesdeDB(String userId) async {
    try {
      final document = await AppwriteService.databases.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
        documentId: userId,
      );
      final data = Map<String, dynamic>.from(document.data);
      data['id'] = document.$id;

      final email = data['email'] as String? ?? '';
      final rolActual = data['rol'] as String? ?? 'invitado';
      final esAdmin = email.toLowerCase() == 'admin@jichi.com';

      bool necesitaActualizacion = false;
      String rolCorrecto = rolActual;

      if (esAdmin && rolActual != 'admin') {
        rolCorrecto = 'admin';
        necesitaActualizacion = true;
        print(
          '⚠️ Usuario admin detectado pero rol incorrecto ($rolActual), corrigiendo a admin...',
        );
      } else if (email.isNotEmpty && rolActual == 'invitado') {
        rolCorrecto = 'cliente';
        necesitaActualizacion = true;
        print(
          '⚠️ Usuario con email ($email) tiene rol "invitado", corrigiendo a "cliente"...',
        );
      }

      if (necesitaActualizacion) {
        data['rol'] = rolCorrecto;
        try {
          await AppwriteService.databases.updateDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.usuariosCollectionId,
            documentId: userId,
            data: {
              'email': email,
              'nombre': data['nombre'],
              'rol': rolCorrecto,
              'fechaCreacion': data['fechaCreacion'],
            },
          );
        } catch (e) {}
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
    final esAdmin = email.toLowerCase() == 'admin@jichi.com';
    final rol = esAdmin ? 'admin' : (email.isNotEmpty ? 'cliente' : 'invitado');

    try {
      await AppwriteService.databases.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
        documentId: user.$id,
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
      // Si el documento ya existe (409), actualizarlo
      if (e.code == 409) {
        try {
          print('⚠️ Usuario ya existe en DB (_crearUsuarioEnDB), actualizando de invitado a cliente...');
          await AppwriteService.databases.updateDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.usuariosCollectionId,
            documentId: user.$id,
            data: {
              'email': email,
              'nombre': name,
              'rol': rol, // Actualizar el rol (de 'invitado' a 'cliente' o 'admin')
            },
          );
          print('✅ Usuario actualizado correctamente de invitado a $rol');
        } catch (updateError) {
          print('⚠️ Error al actualizar usuario existente: $updateError');
          // Si es admin, intentar actualizar el rol específicamente
          if (esAdmin) {
            try {
              await AppwriteService.databases.updateDocument(
                databaseId: AppwriteConfig.databaseId,
                collectionId: AppwriteConfig.usuariosCollectionId,
                documentId: user.$id,
                data: {
                  'rol': 'admin',
                },
              );
            } catch (adminUpdateError) {
              print('⚠️ Error al actualizar rol de admin: $adminUpdateError');
            }
          }
        }
      } else if (e.code == 404) {
        throw Exception(
          'La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección.',
        );
      } else {
        // Para otros errores, si es admin intentar actualizar
        if (esAdmin) {
          try {
            await AppwriteService.databases.updateDocument(
              databaseId: AppwriteConfig.databaseId,
              collectionId: AppwriteConfig.usuariosCollectionId,
              documentId: user.$id,
              data: {
                'email': email,
                'nombre': name,
                'rol': 'admin',
              },
            );
          } catch (updateError) {
            print('⚠️ Error al actualizar usuario admin: $updateError');
          }
        }
      }
    } catch (e) {
      // Si no es AppwriteException, solo loguear
      print('⚠️ Error inesperado al crear usuario en DB: $e');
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
