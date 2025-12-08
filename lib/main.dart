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
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('Error de Flutter: ${details.exception}');
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    print('Error no capturado: $error');
    return true;
  };

  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppwriteService.initialize();
  } catch (e) {
    print('Error inicializando Appwrite: $e');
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
    Future.microtask(() {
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
    if (_showSplash) {
      return const SplashScreen();
    }

    final usuario = ref.watch(authProvider);

    if (usuario == null) {
      return const LoginScreen();
    }

    if (usuario.esAdmin) {
      return const AdminDashboardScreen();
    } else {
      return const HomeScreen();
    }
  }
}
