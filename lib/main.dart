import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/theme.dart';
import 'presentacion/screens/homescreen.dart';
import 'presentacion/screens/login_screen.dart';
import 'presentacion/screens/admin/admin_dashboard_screen.dart';
import 'presentacion/screens/splash_screen.dart';
import 'provides/auth_provider.dart';
import 'infrestructure/services/appwrite_service.dart';

void main() async {
  // Manejar errores no capturados para evitar crashes
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('❌ Error de Flutter: ${details.exception}');
    print('Stack: ${details.stack}');
  };

  // Manejar errores de la zona asíncrona
  PlatformDispatcher.instance.onError = (error, stack) {
    print('❌ Error no capturado: $error');
    print('Stack: $stack');
    return true; // Indica que el error fue manejado
  };

  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Appwrite ANTES de correr la app para que esté listo
  // La inicialización es rápida y no debería bloquear significativamente
  try {
    await AppwriteService.initialize();
    print('✅ Appwrite inicializado correctamente');
  } catch (e) {
    print('⚠️ Error inicializando Appwrite: $e');
    // Continuar sin Appwrite - la app debe funcionar en modo local
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mi Tienda',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends ConsumerStatefulWidget {
  const AuthWrapper({super.key});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    // Reducir tiempo de splash screen para mejor UX (de 1000ms a 600ms)
    // Pre-cargar el provider mientras se muestra el splash
    Future.microtask(() {
      // Inicializar el provider en paralelo
      ref.read(authProvider);
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _showSplash = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Mostrar splash screen inicialmente
    if (_showSplash) {
      return const SplashScreen();
    }

    // Usar ref.watch de forma optimizada - solo se reconstruye cuando cambia el usuario
    final usuario = ref.watch(authProvider);

    // Mostrar login si no hay usuario
    if (usuario == null) {
      return const LoginScreen();
    }

    // Redirigir según el rol del usuario
    if (usuario.esAdmin) {
      return const AdminDashboardScreen();
    } else {
      return const HomeScreen();
    }
  }
}
