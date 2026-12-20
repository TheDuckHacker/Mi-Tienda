import 'negocio.dart';

class Usuario {
  final String id;
  final String email;
  final String? nombre;

  /// 'admin' (dueño de su negocio), 'empleado', 'cliente' o 'invitado'.
  final String rol;
  final DateTime fechaCreacion;

  /// Negocio al que pertenece (dueño) o en el que compra (cliente).
  final String? negocioId;

  /// Datos del negocio. No se guarda en la tabla de usuarios: se carga
  /// aparte al iniciar sesión a partir de [negocioId].
  final Negocio? negocio;

  Usuario({
    required this.id,
    required this.email,
    this.nombre,
    this.rol = 'invitado',
    required this.fechaCreacion,
    this.negocioId,
    this.negocio,
  });

  bool get esAdmin => rol == 'admin';
  bool get esEmpleado => rol == 'empleado';
  bool get esCliente => rol == 'cliente';
  bool get esInvitado => rol == 'invitado';

  /// Un usuario con cuenta (email) puede crear su propio negocio.
  bool get puedeCrearNegocio => email.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nombre': nombre,
      'rol': rol,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      if (negocioId != null) 'negocioId': negocioId,
    };
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final fechaCreacionParsed = json['fechaCreacion'] is String
        ? (DateTime.tryParse(json['fechaCreacion'] as String) ?? DateTime.now())
        : DateTime.now();

    final negocioId = json['negocioId'] as String?;

    return Usuario(
      id: json['id'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String?,
      rol: json['rol'] as String? ?? 'invitado',
      fechaCreacion: fechaCreacionParsed,
      negocioId: (negocioId != null && negocioId.isEmpty) ? null : negocioId,
    );
  }

  Usuario copyWith({
    String? id,
    String? email,
    String? nombre,
    String? rol,
    DateTime? fechaCreacion,
    String? negocioId,
    Negocio? negocio,
  }) {
    return Usuario(
      id: id ?? this.id,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      negocioId: negocioId ?? this.negocioId,
      negocio: negocio ?? this.negocio,
    );
  }
}
