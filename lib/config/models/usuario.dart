class Usuario {
  final String id;
  final String email;
  final String? nombre;
  final String rol; // 'admin', 'cliente' o 'invitado'
  final DateTime fechaCreacion;

  Usuario({
    required this.id,
    required this.email,
    this.nombre,
    this.rol = 'invitado',
    required this.fechaCreacion,
  });

  bool get esAdmin => rol == 'admin';
  bool get esCliente => rol == 'cliente';
  bool get esInvitado => rol == 'invitado';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nombre': nombre,
      'rol': rol,
      'fechaCreacion': fechaCreacion.toIso8601String(),
    };
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    // Manejar fechaCreacion que puede venir como String (ISO) o Timestamp (Firestore)
    DateTime fechaCreacionParsed;
    if (json['fechaCreacion'] is String) {
      fechaCreacionParsed = DateTime.parse(json['fechaCreacion'] as String);
    } else if (json['fechaCreacion'] != null) {
      // Es un Timestamp de Firestore
      fechaCreacionParsed = (json['fechaCreacion'] as dynamic).toDate();
    } else {
      fechaCreacionParsed = DateTime.now();
    }

    return Usuario(
      id: json['id'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String?,
      rol: json['rol'] as String? ?? 'invitado',
      fechaCreacion: fechaCreacionParsed,
    );
  }

  Usuario copyWith({
    String? id,
    String? email,
    String? nombre,
    String? rol,
    DateTime? fechaCreacion,
  }) {
    return Usuario(
      id: id ?? this.id,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }
}
