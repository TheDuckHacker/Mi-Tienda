class SesionUsuario {
  final String id;
  final String usuarioId;
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final String tipoSesion; // 'email', 'anonimo'
  final bool activa;

  SesionUsuario({
    required this.id,
    required this.usuarioId,
    required this.fechaInicio,
    this.fechaFin,
    required this.tipoSesion,
    this.activa = true,
  });

  Duration? get duracion {
    if (fechaFin != null) {
      return fechaFin!.difference(fechaInicio);
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuarioId': usuarioId,
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaFin': fechaFin?.toIso8601String(),
      'tipoSesion': tipoSesion,
      'activa': activa,
    };
  }

  factory SesionUsuario.fromJson(Map<String, dynamic> json) {
    DateTime fechaInicioParsed;
    if (json['fechaInicio'] is String) {
      fechaInicioParsed = DateTime.parse(json['fechaInicio'] as String);
    } else if (json['fechaInicio'] != null) {
      fechaInicioParsed = (json['fechaInicio'] as dynamic).toDate();
    } else {
      fechaInicioParsed = DateTime.now();
    }

    DateTime? fechaFinParsed;
    if (json['fechaFin'] != null) {
      if (json['fechaFin'] is String) {
        fechaFinParsed = DateTime.parse(json['fechaFin'] as String);
      } else {
        fechaFinParsed = (json['fechaFin'] as dynamic).toDate();
      }
    }

    return SesionUsuario(
      id: json['id'] as String? ?? json['\$id'] as String,
      usuarioId: json['usuarioId'] as String,
      fechaInicio: fechaInicioParsed,
      fechaFin: fechaFinParsed,
      tipoSesion: json['tipoSesion'] as String? ?? 'email',
      activa: json['activa'] as bool? ?? true,
    );
  }
}

