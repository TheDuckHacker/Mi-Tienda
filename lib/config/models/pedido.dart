import 'dart:convert';
import 'carrito_item.dart';

enum MetodoPago { efectivo, qr }

enum EstadoPedido { reservado, completado, cancelado }

class Pedido {
  final String id;
  final List<CarritoItem> items;
  final double total;
  final MetodoPago metodoPago;
  final EstadoPedido estado;
  final DateTime fechaCreacion;
  final DateTime? fechaLimiteRecogida;
  final String? clienteNombre;
  final String? clienteTelefono;
  final String? clienteId;
  final String? negocioId;
  final bool pagoConfirmado;
  final DateTime? fechaConfirmacionPago;
  final bool pagoVerificadoPorAdmin;
  final DateTime? fechaVerificacionAdmin;
  final String? observacionesPago;

  Pedido({
    required this.id,
    required this.items,
    required this.total,
    required this.metodoPago,
    required this.estado,
    required this.fechaCreacion,
    this.fechaLimiteRecogida,
    this.clienteNombre,
    this.clienteTelefono,
    this.clienteId,
    this.negocioId,
    this.pagoConfirmado = false,
    this.fechaConfirmacionPago,
    this.pagoVerificadoPorAdmin = false,
    this.fechaVerificacionAdmin,
    this.observacionesPago,
  });

  bool get esReservado => estado == EstadoPedido.reservado;
  bool get esCompletado => estado == EstadoPedido.completado;
  bool get puedeRecoger =>
      esReservado &&
      (fechaLimiteRecogida == null ||
          DateTime.now().isBefore(fechaLimiteRecogida!));

  Pedido copyWith({
    String? id,
    List<CarritoItem>? items,
    double? total,
    MetodoPago? metodoPago,
    EstadoPedido? estado,
    DateTime? fechaCreacion,
    DateTime? fechaLimiteRecogida,
    String? clienteNombre,
    String? clienteTelefono,
    String? clienteId,
    String? negocioId,
    bool? pagoConfirmado,
    DateTime? fechaConfirmacionPago,
    bool? pagoVerificadoPorAdmin,
    DateTime? fechaVerificacionAdmin,
    String? observacionesPago,
  }) {
    return Pedido(
      id: id ?? this.id,
      items: items ?? this.items,
      total: total ?? this.total,
      metodoPago: metodoPago ?? this.metodoPago,
      estado: estado ?? this.estado,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaLimiteRecogida: fechaLimiteRecogida ?? this.fechaLimiteRecogida,
      clienteNombre: clienteNombre ?? this.clienteNombre,
      clienteTelefono: clienteTelefono ?? this.clienteTelefono,
      clienteId: clienteId ?? this.clienteId,
      negocioId: negocioId ?? this.negocioId,
      pagoConfirmado: pagoConfirmado ?? this.pagoConfirmado,
      fechaConfirmacionPago:
          fechaConfirmacionPago ?? this.fechaConfirmacionPago,
      pagoVerificadoPorAdmin:
          pagoVerificadoPorAdmin ?? this.pagoVerificadoPorAdmin,
      fechaVerificacionAdmin:
          fechaVerificacionAdmin ?? this.fechaVerificacionAdmin,
      observacionesPago: observacionesPago ?? this.observacionesPago,
    );
  }

  Map<String, dynamic> toJson() {
    final itemsJson = jsonEncode(items.map((item) => item.toJson()).toList());

    final json = {
      'id': id,
      'items': itemsJson,
      'total': total,
      'metodoPago': metodoPago.name,
      'estado': estado.name,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      'usuarioId': clienteId ?? 'invitado',
      'pagoConfirmado': pagoConfirmado,
      'pagoVerificadoPorAdmin': pagoVerificadoPorAdmin,
    };

    if (negocioId != null) {
      json['negocioId'] = negocioId!;
    }
    if (fechaConfirmacionPago != null) {
      json['fechaConfirmacionPago'] = fechaConfirmacionPago!.toIso8601String();
    }
    if (fechaVerificacionAdmin != null) {
      json['fechaVerificacionAdmin'] = fechaVerificacionAdmin!
          .toIso8601String();
    }
    if (observacionesPago != null && observacionesPago!.isNotEmpty) {
      json['observacionesPago'] = observacionesPago!;
    }
    if (clienteNombre != null && clienteNombre!.isNotEmpty) {
      json['clienteNombre'] = clienteNombre!;
    }
    if (clienteTelefono != null && clienteTelefono!.isNotEmpty) {
      json['clienteTelefono'] = clienteTelefono!;
    }
    if (fechaLimiteRecogida != null) {
      json['fechaLimiteRecogida'] = fechaLimiteRecogida!.toIso8601String();
    }

    return json;
  }

  static DateTime _parseFecha(dynamic fechaData) {
    if (fechaData == null) {
      throw Exception('Fecha es null');
    }
    if (fechaData is String) {
      return DateTime.parse(fechaData);
    } else if (fechaData is DateTime) {
      return fechaData;
    } else {
      throw Exception(
        'Formato de fecha no reconocido: ${fechaData.runtimeType}',
      );
    }
  }

  static Pedido fromJson(Map<String, dynamic> json) {
    DateTime fechaCreacion;
    try {
      fechaCreacion = _parseFecha(json['fechaCreacion']);
    } catch (e) {
      fechaCreacion = DateTime.now();
    }

    DateTime? fechaLimiteRecogida;
    if (json['fechaLimiteRecogida'] != null) {
      try {
        fechaLimiteRecogida = _parseFecha(json['fechaLimiteRecogida']);
      } catch (e) {
        fechaLimiteRecogida = null;
      }
    }

    List<CarritoItem> itemsList;
    try {
      if (json['items'] is String) {
        final itemsData = jsonDecode(json['items'] as String) as List;
        itemsList = itemsData
            .map((item) => CarritoItem.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        itemsList = (json['items'] as List)
            .map((item) => CarritoItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      itemsList = [];
    }

    return Pedido(
      id: json['id'] as String,
      items: itemsList,
      total: (json['total'] as num).toDouble(),
      metodoPago: MetodoPago.values.firstWhere(
        (e) => e.name == json['metodoPago'],
        orElse: () => MetodoPago.efectivo,
      ),
      estado: EstadoPedido.values.firstWhere(
        (e) => e.name == json['estado'],
        orElse: () => EstadoPedido.reservado,
      ),
      fechaCreacion: fechaCreacion,
      fechaLimiteRecogida: fechaLimiteRecogida,
      clienteNombre: json['clienteNombre'] as String?,
      clienteTelefono: json['clienteTelefono'] as String?,
      clienteId: json['usuarioId'] as String? ?? json['clienteId'] as String?,
      negocioId: json['negocioId'] as String?,
      pagoConfirmado: (json['pagoConfirmado'] as bool?) ?? false,
      fechaConfirmacionPago: json['fechaConfirmacionPago'] != null
          ? (() {
              try {
                return _parseFecha(json['fechaConfirmacionPago']);
              } catch (e) {
                return null;
              }
            })()
          : null,
      pagoVerificadoPorAdmin:
          (json['pagoVerificadoPorAdmin'] as bool?) ?? false,
      fechaVerificacionAdmin: json['fechaVerificacionAdmin'] != null
          ? (() {
              try {
                return _parseFecha(json['fechaVerificacionAdmin']);
              } catch (e) {
                return null;
              }
            })()
          : null,
      observacionesPago: json['observacionesPago'] as String?,
    );
  }
}
