import 'package:flutter/widgets.dart';
import '../../config/models/usuario.dart';
import 'admin/admin_dashboard_screen.dart';
import 'homescreen.dart';
import 'onboarding_negocio_screen.dart';

/// Pantalla a la que debe ir un usuario según su estado:
/// sin tienda → onboarding, dueño → panel de administración, resto → tienda.
Widget pantallaInicialPara(Usuario usuario) {
  if (usuario.negocio == null) {
    return const OnboardingNegocioScreen();
  }
  if (usuario.esAdmin) {
    return const AdminDashboardScreen();
  }
  return const HomeScreen();
}
