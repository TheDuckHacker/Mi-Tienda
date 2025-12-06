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
  final DateTime? fechaLimiteRecogida; // Para reservas: máximo 3 horas
  final String? clienteNombre;
  final String? clienteTelefono;
  final String? clienteId; // ID del usuario (si está registrado)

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
  });

  // Si es pago en tienda, es reservado con 3 horas límite
  // Si es pago QR, es completado inmediatamente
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
    );
  }

  Map<String, dynamic> toJson() {
    // Solo incluir atributos que existen en la colección de Appwrite
    // Convertir items a JSON string porque Appwrite espera un String (máx 2000 chars)
    final itemsJson = jsonEncode(items.map((item) => item.toJson()).toList());

    return {
      'id': id,
      'items': itemsJson, // Enviar como string JSON
      'total': total,
      'metodoPago': metodoPago.name,
      'estado': estado.name,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      'usuarioId':
          clienteId ??
          'invitado', // Mapear clienteId a usuarioId para Appwrite (requerido)
      // Nota: fechaLimiteRecogida, clienteNombre y clienteTelefono no están en la colección de Appwrite
      // Se pueden agregar más adelante si es necesario
    };
  }

  // Helper para convertir fecha (puede ser String ISO8601 o DateTime)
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
    // Manejar fechaCreacion (puede ser Timestamp o String)
    DateTime fechaCreacion;
    try {
      fechaCreacion = _parseFecha(json['fechaCreacion']);
    } catch (e) {
      print('⚠️ Error parseando fechaCreacion en Pedido.fromJson: $e');
      fechaCreacion = DateTime.now(); // Fallback
    }

    // Manejar fechaLimiteRecogida (puede ser Timestamp, String o null)
    DateTime? fechaLimiteRecogida;
    if (json['fechaLimiteRecogida'] != null) {
      try {
        fechaLimiteRecogida = _parseFecha(json['fechaLimiteRecogida']);
      } catch (e) {
        print('⚠️ Error parseando fechaLimiteRecogida en Pedido.fromJson: $e');
        fechaLimiteRecogida = null;
      }
    }

    // Parsear items desde JSON string (Appwrite almacena como String)
    List<CarritoItem> itemsList;
    try {
      if (json['items'] is String) {
        // Si viene como string desde Appwrite, parsearlo
        final itemsData = jsonDecode(json['items'] as String) as List;
        itemsList = itemsData
            .map((item) => CarritoItem.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        // Si viene como lista (compatibilidad hacia atrás)
        itemsList = (json['items'] as List)
            .map((item) => CarritoItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      print('⚠️ Error parseando items en Pedido.fromJson: $e');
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
      clienteId:
          json['usuarioId'] as String? ??
          json['clienteId']
              as String?, // Mapear usuarioId de Appwrite a clienteId
    );
  }
}
