import 'package:flutter/widgets.dart';
import '../../config/models/usuario.dart';
import '../../erp/screens/erp_hub_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'homescreen.dart';
import 'onboarding_negocio_screen.dart';

/// Pantalla a la que debe ir un usuario según su estado:
/// sin tienda → onboarding, dueño → panel de administración,
/// empleado → menú del ERP, resto → tienda.
Widget pantallaInicialPara(Usuario usuario) {
  if (usuario.negocio == null) {
    return const OnboardingNegocioScreen();
  }
  if (usuario.esAdmin) {
    return const AdminDashboardScreen();
  }
  if (usuario.esEmpleado) {
    return const ErpHubScreen();
  }
  return const HomeScreen();
}
