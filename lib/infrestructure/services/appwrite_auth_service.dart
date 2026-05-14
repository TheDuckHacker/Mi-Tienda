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

        if (emailUsuario == AppwriteConfig.adminEmail &&
            usuario.rol != 'admin') {
          rolFinal = 'admin';
        } else if (emailUsuario.isNotEmpty && usuario.rol == 'invitado') {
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

          try {
            await AppwriteSesionesService.registrarSesion(
              usuarioId: usuarioActualizado.id,
              tipoSesion: 'email',
            );
          } catch (e) {
            // registro de sesión opcional, no bloquear login
          }

          return usuarioActualizado;
        }

        try {
          await AppwriteSesionesService.registrarSesion(
            usuarioId: usuario.id,
            tipoSesion: 'email',
          );
        } catch (e) {
          // registro de sesión opcional, no bloquear login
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

        final esAdmin = email.toLowerCase() == AppwriteConfig.adminEmail;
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

          if (e.code == 409) {
            try {
              await AppwriteService.databases.updateDocument(
                databaseId: AppwriteConfig.databaseId,
                collectionId: AppwriteConfig.usuariosCollectionId,
                documentId: user.$id,
                data: {'email': email, 'nombre': nombre, 'rol': rolFinal},
              );
            } catch (updateError) {
              // ignorar error de actualización
            }
          }
        } catch (e) {
          // ignorar errores al crear documento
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
        try {
          await AppwriteSesionesService.registrarSesion(
            usuarioId: usuarioExistente.id,
            tipoSesion: 'anonimo',
          );
        } catch (e) {
          // registro de sesión opcional
        }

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

          try {
            final usuarioCreado = await _cargarUsuarioDesdeDB(user.$id);
            try {
              await AppwriteSesionesService.registrarSesion(
                usuarioId: usuarioCreado.id,
                tipoSesion: 'anonimo',
              );
            } catch (e) {
              // registro de sesión opcional
            }

            return usuarioCreado;
          } catch (loadError) {
            final usuarioLocal = Usuario(
              id: user.$id,
              email: '',
              nombre: 'Invitado',
              rol: 'invitado',
              fechaCreacion: DateTime.now(),
            );

            try {
              await AppwriteSesionesService.registrarSesion(
                usuarioId: usuarioLocal.id,
                tipoSesion: 'anonimo',
              );
            } catch (e) {
              // registro de sesión opcional
            }

            return usuarioLocal;
          }
        } on AppwriteException catch (e) {
          if (e.code == 409) {
            try {
              final usuarioExistente = await _cargarUsuarioDesdeDB(user.$id);

              try {
                await AppwriteSesionesService.registrarSesion(
                  usuarioId: usuarioExistente.id,
                  tipoSesion: 'anonimo',
                );
              } catch (e) {
                // registro de sesión opcional
              }

              return usuarioExistente;
            } catch (loadError) {
              final usuarioLocal = Usuario(
                id: user.$id,
                email: '',
                nombre: 'Invitado',
                rol: 'invitado',
                fechaCreacion: DateTime.now(),
              );

              try {
                await AppwriteSesionesService.registrarSesion(
                  usuarioId: usuarioLocal.id,
                  tipoSesion: 'anonimo',
                );
              } catch (e) {
                // registro de sesión opcional
              }

              return usuarioLocal;
            }
          }

          if (e.code == 404) {
            final usuarioLocal = Usuario(
              id: user.$id,
              email: '',
              nombre: 'Invitado',
              rol: 'invitado',
              fechaCreacion: DateTime.now(),
            );

            try {
              await AppwriteSesionesService.registrarSesion(
                usuarioId: usuarioLocal.id,
                tipoSesion: 'anonimo',
              );
            } catch (e) {
              // registro de sesión opcional
            }

            return usuarioLocal;
          }

          final usuarioLocal = Usuario(
            id: user.$id,
            email: '',
            nombre: 'Invitado',
            rol: 'invitado',
            fechaCreacion: DateTime.now(),
          );

          try {
            await AppwriteSesionesService.registrarSesion(
              usuarioId: usuarioLocal.id,
              tipoSesion: 'anonimo',
            );
          } catch (e) {
            // registro de sesión opcional
          }

          return usuarioLocal;
        } catch (e) {
          final usuarioLocal = Usuario(
            id: user.$id,
            email: '',
            nombre: 'Invitado',
            rol: 'invitado',
            fechaCreacion: DateTime.now(),
          );

          try {
            await AppwriteSesionesService.registrarSesion(
              usuarioId: usuarioLocal.id,
              tipoSesion: 'anonimo',
            );
          } catch (e) {
            // registro de sesión opcional
          }

          return usuarioLocal;
        }
      }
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
      if (e is Exception && e.toString().contains('Error al crear sesión')) {
        rethrow;
      }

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
      final esAdmin = email.toLowerCase() == AppwriteConfig.adminEmail;

      bool necesitaActualizacion = false;
      String rolCorrecto = rolActual;

      if (esAdmin && rolActual != 'admin') {
        rolCorrecto = 'admin';
        necesitaActualizacion = true;
      } else if (email.isNotEmpty && rolActual == 'invitado') {
        rolCorrecto = 'cliente';
        necesitaActualizacion = true;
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
    final esAdmin = email.toLowerCase() == AppwriteConfig.adminEmail;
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
      if (e.code == 409) {
        try {
          await AppwriteService.databases.updateDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.usuariosCollectionId,
            documentId: user.$id,
            data: {'email': email, 'nombre': name, 'rol': rol},
          );
        } catch (updateError) {
          if (esAdmin) {
            try {
              await AppwriteService.databases.updateDocument(
                databaseId: AppwriteConfig.databaseId,
                collectionId: AppwriteConfig.usuariosCollectionId,
                documentId: user.$id,
                data: {'rol': 'admin'},
              );
            } catch (adminUpdateError) {
              // ignorar error de actualización de admin
            }
          }
        }
      } else if (e.code == 404) {
        throw Exception(
          'La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección.',
        );
      } else {
        if (esAdmin) {
          try {
            await AppwriteService.databases.updateDocument(
              databaseId: AppwriteConfig.databaseId,
              collectionId: AppwriteConfig.usuariosCollectionId,
              documentId: user.$id,
              data: {'email': email, 'nombre': name, 'rol': 'admin'},
            );
          } catch (updateError) {
            // ignorar error de actualización
          }
        }
      }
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
