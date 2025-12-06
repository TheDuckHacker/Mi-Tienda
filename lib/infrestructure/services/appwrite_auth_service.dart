import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/usuario.dart';


class AppwriteAuthService {
  
  static Future<Usuario?> obtenerUsuarioActual() async {
    try {
      final user = await AppwriteService.account.get();

      // Cargar datos adicionales del usuario desde la base de datos
      try {
        final usuario = await _cargarUsuarioDesdeDB(user.$id);
        return usuario;
      } catch (e) {
        // Si no existe en la DB, crear registro básico
        print('⚠️ Usuario no encontrado en DB, creando registro...');
        return await _crearUsuarioEnDB(user);
      }
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        // No hay sesión activa
        return null;
      }
      print('⚠️ Error obteniendo usuario actual: $e');
      return null;
    } catch (e) {
      print('⚠️ Error obteniendo usuario actual: $e');
      return null;
    }
  }

  /// Iniciar sesión con email y contraseña
  static Future<Usuario> iniciarSesionConEmail({
    required String email,
    required String password,
  }) async {
    // Reintentar hasta 3 veces en caso de error de conexión
    int intentos = 0;
    const maxIntentos = 3;

    while (intentos < maxIntentos) {
      try {
        // Cerrar cualquier sesión activa antes de crear una nueva
        try {
          await AppwriteService.account.deleteSession(sessionId: 'current');
          AppwriteService.clearSession();
        } catch (e) {
          // Si no hay sesión activa (error 401), ignorar silenciosamente
          if (e is AppwriteException && e.code == 401) {
            // No hay sesión activa, continuar normalmente
            AppwriteService.clearSession();
          } else {
            // Otro tipo de error, loguear pero continuar
            print('⚠️ Error al cerrar sesión: $e');
          }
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

        // Establecer la sesión en el cliente
        AppwriteService.setSession(session.secret);

        // Obtener información del usuario
        final user = await AppwriteService.account.get().timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw Exception(
              'Tiempo de espera agotado al obtener información del usuario.',
            );
          },
        );

        // Cargar datos adicionales del usuario desde la base de datos
        final usuario = await _cargarUsuarioDesdeDB(user.$id);

        // Verificar nuevamente el rol después de cargar (doble verificación)
        final emailUsuario = usuario.email.toLowerCase();
        String rolFinal = usuario.rol;

        if (emailUsuario == 'admin@jichi.com' && usuario.rol != 'admin') {
          print(
            '⚠️ Usuario admin detectado pero rol incorrecto, corrigiendo...',
          );
          rolFinal = 'admin';
        } else if (emailUsuario.isNotEmpty && usuario.rol == 'invitado') {
          // Si tiene email pero está como invitado, corregir a cliente
          print(
            '⚠️ Usuario con email tiene rol "invitado", corrigiendo a "cliente"...',
          );
          rolFinal = 'cliente';
        }

        // Si el rol cambió, crear usuario con el rol correcto
        if (rolFinal != usuario.rol) {
          print('✅ Corrigiendo rol: ${usuario.rol} → $rolFinal');
          return Usuario(
            id: usuario.id,
            email: usuario.email,
            nombre: usuario.nombre,
            rol: rolFinal,
            fechaCreacion: usuario.fechaCreacion,
          );
        }

        print(
          '✅ Usuario cargado: email=${usuario.email}, rol=${usuario.rol}, esAdmin=${usuario.esAdmin}',
        );
        return usuario;
      } on AppwriteException catch (e) {
        // Si es error de conexión, reintentar
        if (e.message?.contains('Connection') == true ||
            e.message?.contains('connection') == true ||
            e.code == 0) {
          intentos++;
          if (intentos < maxIntentos) {
            print(
              '⚠️ Error de conexión (intento $intentos/$maxIntentos), reintentando...',
            );
            await Future.delayed(
              Duration(seconds: intentos),
            ); // Esperar más tiempo en cada intento
            continue;
          }
        }
        throw _traducirError(e);
      } catch (e) {
        // Si es error de conexión o timeout, reintentar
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

    // Si llegamos aquí, todos los intentos fallaron
    throw Exception(
      'No se pudo conectar con Appwrite después de $maxIntentos intentos. Verifica tu conexión a internet.',
    );
  }

  /// Registrar nuevo usuario con email y contraseña
  static Future<Usuario> registrarConEmail({
    required String email,
    required String password,
    required String nombre,
  }) async {
    try {
      // Cerrar cualquier sesión activa antes de crear una nueva
      try {
        await AppwriteService.account.deleteSession(sessionId: 'current');
        AppwriteService.clearSession();
      } catch (e) {
        // Si no hay sesión activa (error 401), ignorar silenciosamente
        if (e is AppwriteException && e.code == 401) {
          // No hay sesión activa, continuar normalmente
          AppwriteService.clearSession();
        } else {
          // Otro tipo de error, loguear pero continuar
          print('⚠️ Error al cerrar sesión: $e');
        }
      }

      // Crear cuenta en Appwrite
      try {
        print('🔍 Intentando crear usuario: email=$email, nombre=$nombre');
        final user = await AppwriteService.account.create(
          userId: ID.unique(),
          email: email,
          password: password,
          name: nombre,
        );
        print('✅ Usuario creado en Appwrite: ${user.$id}');

        // Determinar el rol
        final esAdmin = email.toLowerCase() == 'admin@jichi.com';
        final rolFinal = esAdmin ? 'admin' : 'cliente';
        print('🔍 Rol asignado: $rolFinal (esAdmin: $esAdmin)');

        // Guardar datos adicionales en la colección de usuarios
        try {
          // Intentar crear documento sin permisos específicos (usar permisos de la colección)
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
          );
          print('✅ Usuario creado en base de datos con rol: $rolFinal');
        } on AppwriteException catch (e) {
          // Si la colección no existe (404), mostrar error claro con instrucciones
          if (e.code == 404) {
            print(
              '❌ ERROR: La colección "usuarios" no existe o el ID es incorrecto',
            );
            print(
              '❌ Collection ID usado: ${AppwriteConfig.usuariosCollectionId}',
            );
            print('❌ Código de error: ${e.code}, Mensaje: ${e.message}');
            print('\n💡 SOLUCIÓN:');
            print('   1. Ve a Appwrite Console: https://cloud.appwrite.io');
            print('   2. Ve a Databases → mi-tienda-db → Collections');
            print('   3. Haz clic en la colección "usuarios"');
            print(
              '   4. Copia el Collection ID (será algo como: 6929b7bb002d30d165c6)',
            );
            print('   5. Actualiza lib/config/appwrite_config.dart:');
            print(
              '      static const String usuariosCollectionId = \'TU_ID_REAL_AQUI\';',
            );

            throw Exception(
              'Error: La colección de usuarios no existe en Appwrite. Por favor, verifica el ID de la colección en Appwrite Console y actualiza appwrite_config.dart. Revisa los logs para más detalles.',
            );
          }
          // Si el documento ya existe, ignorar el error
          if (e.code == 409) {
            print('⚠️ Usuario ya existe en DB, continuando...');
          } else {
            print(
              '⚠️ Error al crear usuario en DB: código=${e.code}, mensaje=${e.message}',
            );
            // Continuar de todas formas, el usuario ya está creado en Auth
          }
        } catch (e) {
          print('⚠️ Error inesperado al crear usuario en DB: $e');
          // Continuar de todas formas, el usuario ya está creado en Auth
        }

        // Iniciar sesión automáticamente después del registro
        print('🔍 Iniciando sesión automáticamente...');
        return await iniciarSesionConEmail(email: email, password: password);
      } on AppwriteException catch (e) {
        print(
          '❌ Error de Appwrite al crear usuario: código=${e.code}, mensaje=${e.message}',
        );

        // Si el usuario ya existe (código 409), intentar iniciar sesión
        if (e.code == 409 ||
            (e.message?.toLowerCase().contains('already exists') == true) ||
            (e.message?.toLowerCase().contains('duplicate') == true)) {
          print('⚠️ Usuario ya existe, intentando iniciar sesión...');
          // Intentar iniciar sesión con las credenciales proporcionadas
          try {
            final usuario = await iniciarSesionConEmail(
              email: email,
              password: password,
            );
            print('✅ Sesión iniciada correctamente para usuario existente');
            return usuario;
          } on AppwriteException catch (loginError) {
            print(
              '❌ Error al iniciar sesión: código=${loginError.code}, mensaje=${loginError.message}',
            );
            // Si falla el login, el usuario existe pero la contraseña es incorrecta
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
            print('❌ Error inesperado al iniciar sesión: $loginError');
            // Si falla el login, el usuario existe pero la contraseña es incorrecta
            throw Exception(
              'Ya existe una cuenta con este email. Por favor, usa "Iniciar Sesión" con tu contraseña correcta.',
            );
          }
        }

        // Para otros errores, traducir el mensaje
        final errorTraducido = _traducirError(e);
        print('❌ Error traducido: $errorTraducido');
        throw errorTraducido;
      } catch (e) {
        print('❌ Error inesperado al crear usuario: $e');
        rethrow;
      }
    } on AppwriteException catch (e) {
      throw _traducirError(e);
    } catch (e) {
      // Si el error ya es una Exception con mensaje, re-lanzarlo
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Error al registrar: $e');
    }
  }

  /// Crear sesión de usuario anónimo (invitado)
  static Future<Usuario> iniciarSesionAnonimo() async {
    try {
      // Cerrar cualquier sesión activa antes de crear una nueva
      try {
        await AppwriteService.account.deleteSession(sessionId: 'current');
        AppwriteService.clearSession();
      } catch (e) {
        // Si no hay sesión activa (error 401), ignorar silenciosamente
        if (e is AppwriteException && e.code == 401) {
          // No hay sesión activa, continuar normalmente
          AppwriteService.clearSession();
        } else {
          // Otro tipo de error, loguear pero continuar
          print('⚠️ Error al cerrar sesión: $e');
        }
      }

      final session = await AppwriteService.account.createAnonymousSession();
      AppwriteService.setSession(session.secret);

      final user = await AppwriteService.account.get();

      // Guardar datos de invitado en la colección de usuarios
      try {
        await AppwriteService.databases.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.usuariosCollectionId,
          documentId: user.$id,
          data: {
            'email': '', // Invitados no tienen email
            'nombre': 'Invitado',
            'rol': 'invitado',
            'fechaCreacion': DateTime.now().toIso8601String(),
          },
          permissions: [
            Permission.read(Role.user(user.$id)),
            Permission.write(Role.user(user.$id)),
          ],
        );
      } catch (e) {
        // Si ya existe, ignorar
        print('⚠️ Usuario invitado ya existe en DB: $e');
      }

      return Usuario(
        id: user.$id,
        email: '',
        nombre: 'Invitado',
        rol: 'invitado',
        fechaCreacion: DateTime.now(),
      );
    } on AppwriteException catch (e) {
      throw _traducirError(e);
    } catch (e) {
      throw Exception('Error al crear invitado: $e');
    }
  }

  /// Cerrar sesión
  static Future<void> cerrarSesion() async {
    try {
      await AppwriteService.account.deleteSession(sessionId: 'current');
      AppwriteService.clearSession();
    } on AppwriteException catch (e) {
      // Intentar limpiar sesión local aunque falle en el servidor
      AppwriteService.clearSession();
      if (e.code != 401) {
        throw _traducirError(e);
      }
    } catch (e) {
      AppwriteService.clearSession();
      throw Exception('Error al cerrar sesión: $e');
    }
  }

  /// Cargar datos de usuario desde la base de datos de Appwrite
  static Future<Usuario> _cargarUsuarioDesdeDB(String userId) async {
    try {
      final document = await AppwriteService.databases.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
        documentId: userId,
      );
      final data = Map<String, dynamic>.from(document.data);
      data['id'] = document.$id;

      // Verificar si el email es admin@jichi.com y asegurar que el rol sea 'admin'
      final email = data['email'] as String? ?? '';
      final rolActual = data['rol'] as String? ?? 'invitado';
      final esAdmin = email.toLowerCase() == 'admin@jichi.com';

      // CORRECCIÓN: Si el usuario tiene email pero el rol es "invitado", corregirlo a "cliente"
      bool necesitaActualizacion = false;
      String rolCorrecto = rolActual;

      if (esAdmin && rolActual != 'admin') {
        rolCorrecto = 'admin';
        necesitaActualizacion = true;
        print(
          '⚠️ Usuario admin detectado pero rol incorrecto ($rolActual), corrigiendo a admin...',
        );
      } else if (email.isNotEmpty && rolActual == 'invitado') {
        // Si tiene email pero está como invitado, corregir a cliente
        rolCorrecto = 'cliente';
        necesitaActualizacion = true;
        print(
          '⚠️ Usuario con email ($email) tiene rol "invitado", corrigiendo a "cliente"...',
        );
      }

      // Si necesita actualización, hacerlo en la base de datos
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
          print('✅ Rol corregido en DB: $rolActual → $rolCorrecto');
        } catch (e) {
          print('⚠️ Error al actualizar rol en DB: $e');
          // Continuar de todas formas con el rol corregido en memoria
        }
      }

      return Usuario.fromJson(data);
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        // Si el documento no existe, crearlo
        final user = await AppwriteService.account.get();
        return await _crearUsuarioEnDB(user);
      }
      throw _traducirError(e);
    } catch (e) {
      throw Exception('Error al cargar usuario desde DB: $e');
    }
  }

  /// Crear usuario en la base de datos
  static Future<Usuario> _crearUsuarioEnDB(models.User user) async {
    final email = user.email ?? '';
    final name = user.name?.isNotEmpty == true
        ? user.name!
        : (email.isNotEmpty ? email.split('@').first : 'Invitado');
    final esAdmin = email.toLowerCase() == 'admin@jichi.com';
    final rol = esAdmin ? 'admin' : (email.isNotEmpty ? 'cliente' : 'invitado');

    print('🔍 Creando usuario en DB: email=$email, rol=$rol, esAdmin=$esAdmin');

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
      print('✅ Usuario creado en DB con rol: $rol');
    } catch (e) {
      // Si ya existe, intentar actualizar el rol si es admin
      print('⚠️ Usuario ya existe en DB: $e');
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
              'fechaCreacion': DateTime.now().toIso8601String(),
            },
          );
          print('✅ Rol de admin actualizado en usuario existente');
        } catch (updateError) {
          print('⚠️ Error al actualizar rol de admin: $updateError');
        }
      }
    }

    return Usuario(
      id: user.$id,
      email: email,
      nombre: name,
      rol: rol,
      fechaCreacion: DateTime.now(),
    );
  }

  /// Traducir errores de Appwrite a mensajes amigables
  static Exception _traducirError(AppwriteException e) {
    final message = e.message?.toLowerCase() ?? '';

    switch (e.code) {
      case 400:
        // Detectar si es usuario no encontrado
        if (message.contains('user not found') ||
            message.contains('user does not exist') ||
            message.contains('no user found')) {
          return Exception(
            'Usuario no encontrado. Por favor, regístrate primero.',
          );
        }
        // Detectar si es contraseña incorrecta
        if (message.contains('invalid credentials') == true ||
            message.contains('password') == true ||
            message.contains('incorrect')) {
          return Exception('Email o contraseña incorrectos.');
        }
        return Exception('Solicitud inválida: ${e.message}');
      case 401:
        // 401 puede significar usuario no encontrado o credenciales inválidas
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
        // Intentar detectar si es un error de usuario no encontrado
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
