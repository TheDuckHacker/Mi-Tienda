import '../../config/models/negocio.dart';

/// Negocio con el que está trabajando el usuario actual.
///
/// Lo publica el `AuthProvider` cada vez que cambia la sesión, y los
/// servicios de Appwrite lo usan para filtrar y etiquetar todos los datos
/// (productos, pedidos, QR...) con el `negocioId` correcto.
class NegocioContexto {
  static Negocio? actual;

  static String get idRequerido {
    final negocio = actual;
    if (negocio == null) {
      throw Exception('Primero elige una tienda para continuar.');
    }
    return negocio.id;
  }

  static String get duenoIdRequerido {
    final negocio = actual;
    if (negocio == null) {
      throw Exception('Primero elige una tienda para continuar.');
    }
    return negocio.duenoId;
  }
}
