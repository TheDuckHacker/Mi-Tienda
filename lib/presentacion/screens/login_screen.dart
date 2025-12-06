import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../provides/auth_provider.dart';
import 'homescreen.dart';
import 'admin/admin_dashboard_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nombreController = TextEditingController();
  bool _isLogin = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nombreController.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final auth = ref.read(authProvider.notifier);
      // El método retorna el usuario directamente, usarlo en lugar de leer del provider
      final usuario = await auth.iniciarSesionConEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (mounted) {
        // Usar el usuario retornado directamente
        print(
          '🔍 Usuario después del login: ${usuario.email}, rol: ${usuario.rol}, esAdmin: ${usuario.esAdmin}',
          );

        // Redirigir según el rol
        if (usuario.esAdmin) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String mensajeError = e.toString();
        
        // Mejorar mensajes de error
        if (mensajeError.contains('no está registrado') || 
            mensajeError.contains('user-not-found') ||
            mensajeError.contains('Usuario no encontrado') ||
            mensajeError.contains('no encontrado')) {
          // Si es admin@jichi.com, sugerir que se registre
          if (_emailController.text.trim().toLowerCase() == 'admin@jichi.com') {
            mensajeError =
                'El usuario admin@jichi.com no existe.\n\nPor favor, regístrate primero:\n1. Cambia a la pestaña "Registrarse"\n2. Ingresa admin@jichi.com y una contraseña\n3. Serás creado como administrador automáticamente';
          } else {
            mensajeError =
                'Este email no está registrado.\nPor favor, regístrate primero.';
          }
        } else if (mensajeError.contains('contraseña incorrecta') || 
                   mensajeError.contains('wrong-password') ||
                   mensajeError.contains('Contraseña incorrecta')) {
          // Si es admin@jichi.com, dar instrucciones específicas
          if (_emailController.text.trim().toLowerCase() == 'admin@jichi.com') {
            mensajeError =
                'Contraseña incorrecta para admin@jichi.com.\n\nSi no recuerdas la contraseña:\n1. Elimina el usuario en Appwrite Console\n2. Regístrate de nuevo con una contraseña nueva';
          } else {
            mensajeError = 'Contraseña incorrecta.\nIntenta de nuevo.';
          }
        } else if (mensajeError.contains('email inválido') || 
                   mensajeError.contains('invalid-email')) {
          mensajeError = 'Email inválido.\nVerifica el formato.';
        } else if (mensajeError.contains('Demasiadas solicitudes') ||
                   mensajeError.contains('Rate limit') ||
                   mensajeError.contains('429')) {
          mensajeError =
              '⚠️ Demasiadas solicitudes.\n\nAppwrite está bloqueando las solicitudes porque has intentado muchas veces.\n\nPor favor, espera 1-2 minutos antes de intentar de nuevo.';
        } else if (mensajeError.contains('Credenciales inválidas') ||
                   mensajeError.contains('Email o contraseña incorrectos') ||
                   mensajeError.contains('invalid credentials')) {
          // Si es admin@jichi.com, dar instrucciones específicas
          if (_emailController.text.trim().toLowerCase() == 'admin@jichi.com') {
            mensajeError =
                'El usuario admin@jichi.com no existe o la contraseña es incorrecta.\n\nSi es la primera vez:\n1. Cambia a la pestaña "Registrarse"\n2. Ingresa admin@jichi.com y una contraseña\n\nSi ya te registraste:\n1. Verifica que la contraseña sea correcta';
          } else {
            mensajeError =
                'Email o contraseña incorrectos.\n\nVerifica tus credenciales o regístrate si es la primera vez.';
          }
        } else if (mensajeError.contains('auth credential') || 
                   mensajeError.contains('incorrect, malformed') ||
                   mensajeError.contains('has expired')) {
          mensajeError =
              'Credenciales inválidas o expiradas.\nPor favor, intenta de nuevo o regístrate.';
        } else {
          // Remover "Exception: " del mensaje si está presente
          mensajeError = mensajeError.replaceAll('Exception: ', '');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensajeError),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 4),
            action:
                (mensajeError.contains('no está registrado') ||
                     mensajeError.contains('admin no está registrado') ||
                     mensajeError.contains('regístrate si es la primera vez'))
                ? SnackBarAction(
                    label: 'Registrarse',
                    textColor: Colors.white,
                    onPressed: () {
                      setState(() => _isLogin = false);
                    },
                  )
                : null,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final auth = ref.read(authProvider.notifier);
      // El método retorna el usuario directamente, usarlo en lugar de leer del provider
      final usuario = await auth.registrarConEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        nombre: _nombreController.text.trim(),
      );

      if (mounted) {
        print(
          '🔍 Usuario después del registro: ${usuario.email}, rol: ${usuario.rol}, esAdmin: ${usuario.esAdmin}',
        );
        
        // Verificar si es administrador y redirigir al panel de admin
        if (usuario.esAdmin) {
          print('✅ Redirigiendo a AdminDashboardScreen');
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (route) => false,
          );
        } else {
          print('ℹ️ Redirigiendo a HomeScreen (usuario no es admin)');
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        // Extraer el mensaje de error sin el prefijo "Exception: "
        String errorMessage = e.toString();
        if (errorMessage.startsWith('Exception: ')) {
          errorMessage = errorMessage.substring(11);
        }
        
        // Si el mensaje indica que el usuario ya existe, agregar botón para cambiar a "Iniciar Sesión"
        final bool mostrarBotonIniciarSesion =
            errorMessage.contains('Ya existe una cuenta') ||
            errorMessage.contains('usa "Iniciar Sesión"');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppTheme.darkRed,
            duration: const Duration(seconds: 5),
            action: mostrarBotonIniciarSesion
                ? SnackBarAction(
                    label: 'Iniciar Sesión',
                    textColor: Colors.white,
                    onPressed: () {
                      setState(() => _isLogin = true);
                    },
                  )
                : null,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _entrarComoInvitado() async {
    setState(() => _isLoading = true);

    try {
      final auth = ref.read(authProvider.notifier);
      // Crear usuario invitado directamente sin pedir nombre
      await auth.iniciarSesionInvitado();

      // Esperar un momento para que el estado se actualice
      await Future.delayed(const Duration(milliseconds: 200));

      if (mounted) {
        // Verificar que el usuario se haya creado correctamente
        final usuario = ref.read(authProvider);
        if (usuario != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        } else {
          // Si no se creó, mostrar error
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Error al crear usuario invitado. Intenta de nuevo.',
                ),
                backgroundColor: AppTheme.darkRed,
              ),
            );
          }
        }
      }
    } catch (e) {
      // Si hay un error, mostrarlo al usuario
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.borderColor, width: 1),
                boxShadow: AppTheme.elevatedShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo/Título moderno
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Mi Tienda',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                              letterSpacing: -0.5,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bienvenido de nuevo',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Toggle Login/Registro moderno
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.borderColor,
                            width: 1,
                          ),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isLogin = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _isLogin
                                        ? AppTheme.primaryGradient
                                        : null,
                                    color: _isLogin ? null : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Iniciar Sesión',
                                      style: TextStyle(
                                        color: _isLogin
                                            ? Colors.white
                                            : AppTheme.textDark,
                                        fontWeight: _isLogin
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isLogin = false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: !_isLogin
                                        ? AppTheme.primaryGradient
                                        : null,
                                    color: !_isLogin
                                        ? null
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Registrarse',
                                      style: TextStyle(
                                        color: !_isLogin
                                            ? Colors.white
                                            : AppTheme.textDark,
                                        fontWeight: !_isLogin
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Campo Nombre (solo en registro)
                      if (!_isLogin) ...[
                        TextFormField(
                          controller: _nombreController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre',
                            prefixIcon: Icon(
                              Icons.person_outline_rounded,
                              size: 22,
                            ),
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: (value) {
                            if (!_isLogin && (value == null || value.isEmpty)) {
                              return 'Ingresa tu nombre';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Campo Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined, size: 22),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa tu email';
                          }
                          if (!value.contains('@')) {
                            return 'Email inválido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Campo Password
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            size: 22,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa tu contraseña';
                          }
                          if (value.length < 6) {
                            return 'Mínimo 6 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Botón Principal moderno
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : (_isLogin ? _iniciarSesion : _registrar),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  _isLogin ? 'Iniciar Sesión' : 'Registrarse',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Divider moderno
                      Row(
                        children: [
                          Expanded(child: Divider(color: AppTheme.borderColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'O',
                              style: TextStyle(
                                color: AppTheme.textLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: AppTheme.borderColor)),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Botón Invitado moderno
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : _entrarComoInvitado,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                            side: const BorderSide(
                              color: AppTheme.primaryRed,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Continuar como Invitado',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
