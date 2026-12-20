/// Un negocio (tienda) dentro de la plataforma. Todos los datos de la app
/// (productos, pedidos, QR de pago, clientes) pertenecen a un negocio.
class Negocio {
  final String id;
  final String nombre;

  /// Código corto y legible que el dueño comparte con sus clientes
  /// para que entren a su tienda (ej. "K7M2QX").
  final String codigo;

  /// ID del usuario dueño del negocio.
  final String duenoId;
  final DateTime fechaCreacion;

  const Negocio({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.duenoId,
    required this.fechaCreacion,
  });

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'codigo': codigo,
    'duenoId': duenoId,
    'fechaCreacion': fechaCreacion.toIso8601String(),
  };

  factory Negocio.fromJson(Map<String, dynamic> json) {
    return Negocio(
      id: json['id'] as String,
      nombre: json['nombre'] as String? ?? 'Mi Tienda',
      codigo: json['codigo'] as String? ?? '',
      duenoId: json['duenoId'] as String? ?? '',
      fechaCreacion:
          DateTime.tryParse(json['fechaCreacion'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
