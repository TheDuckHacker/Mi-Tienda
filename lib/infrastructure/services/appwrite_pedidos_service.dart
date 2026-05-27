import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/pedido.dart';

class AppwritePedidosService {
  static const _camposClienteOpcionales = [
    'clienteNombre',
    'clienteTelefono',
    'fechaLimiteRecogida',
  ];

  static Future<Pedido> crearPedido(Pedido pedido) async {
    final pedidoJson = pedido.toJson();
    pedidoJson.remove('id');

    try {
      return await _crearPedidoInterno(pedidoJson);
    } on AppwriteException catch (e) {
      final message = e.message ?? '';
      final esAtributoFaltante =
          message.contains('Unknown attribute') &&
          _camposClienteOpcionales.any(message.contains);

      if (esAtributoFaltante) {
        for (final campo in _camposClienteOpcionales) {
          pedidoJson.remove(campo);
        }
        try {
          return await _crearPedidoInterno(pedidoJson);
        } on AppwriteException catch (e2) {
          throw Exception('Error creando pedido: ${e2.message}');
        }
      }

      throw Exception('Error creando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error creando pedido: $e');
    }
  }

  static Future<Pedido> _crearPedidoInterno(
    Map<String, dynamic> pedidoJson,
  ) async {
    final response = await AppwriteService.tablesDB.createRow(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.pedidosCollectionId,
      rowId: ID.unique(),
      data: pedidoJson,
      permissions: [
        Permission.read(Role.any()),
        Permission.write(Role.users()),
      ],
    );

    final data = Map<String, dynamic>.from(response.data);
    data['id'] = response.$id;
    return Pedido.fromJson(data);
  }

  static Future<List<Pedido>> obtenerPedidos({int maxReintentos = 3}) async {
    int intentos = 0;

    while (intentos < maxReintentos) {
      try {
        final response = await AppwriteService.tablesDB.listRows(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.pedidosCollectionId,
          queries: [Query.orderDesc('fechaCreacion')],
        );

        return response.rows.map((doc) {
          final data = Map<String, dynamic>.from(doc.data);
          data['id'] = doc.$id;
          return Pedido.fromJson(data);
        }).toList();
      } on AppwriteException catch (e) {
        if (e.code == 404) {
          return [];
        }

        final errorMessage = e.message?.toLowerCase() ?? '';
        final esErrorConexion =
            errorMessage.contains('connection') ||
            errorMessage.contains('closed') ||
            errorMessage.contains('timeout') ||
            errorMessage.contains('network') ||
            errorMessage.contains('failed to fetch') ||
            errorMessage.contains('cors') ||
            errorMessage.contains('clientexception');

        if (esErrorConexion && intentos < maxReintentos - 1) {
          intentos++;
          await Future.delayed(Duration(milliseconds: 1000 * intentos));
          continue;
        }

        throw Exception('Error obteniendo pedidos: ${e.message}');
      } catch (e) {
        final errorString = e.toString().toLowerCase();
        final esErrorConexion =
            errorString.contains('connection') ||
            errorString.contains('closed') ||
            errorString.contains('timeout') ||
            errorString.contains('network') ||
            errorString.contains('clientexception');

        if (esErrorConexion && intentos < maxReintentos - 1) {
          intentos++;
          await Future.delayed(Duration(milliseconds: 1000 * intentos));
          continue;
        }

        throw Exception('Error obteniendo pedidos: $e');
      }
    }

    throw Exception(
      'Error obteniendo pedidos: No se pudo conectar después de $maxReintentos intentos',
    );
  }

  static Future<List<Pedido>> obtenerPedidosCliente(String clienteId) async {
    try {
      // Consulta directamente en Appwrite con filtro por usuarioId
      final response = await AppwriteService.tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        queries: [
          Query.equal('usuarioId', clienteId),
          Query.orderDesc('fechaCreacion'),
        ],
      );

      return response.rows.map((doc) {
        final data = Map<String, dynamic>.from(doc.data);
        data['id'] = doc.$id;
        return Pedido.fromJson(data);
      }).toList();
    } on AppwriteException catch (e) {
      if (e.code == 404) return [];
      throw Exception('Error obteniendo pedidos del cliente: ${e.message}');
    } catch (e) {
      throw Exception('Error obteniendo pedidos del cliente: $e');
    }
  }

  static Future<Pedido> obtenerPedidoPorId(String pedidoId) async {
    try {
      if (pedidoId.isEmpty) {
        throw Exception('El ID del pedido está vacío');
      }

      final response = await AppwriteService.tablesDB.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        rowId: pedidoId,
      );

      final data = Map<String, dynamic>.from(response.data);
      data['id'] = response.$id;
      return Pedido.fromJson(data);
    } on AppwriteException catch (e) {
      if (e.code == 404 || e.message?.contains('could not be found') == true) {
        throw Exception(
          'El pedido con ID "$pedidoId" no existe en la base de datos. '
          'Puede que haya sido eliminado o nunca se haya creado correctamente.',
        );
      }
      throw Exception('Error obteniendo pedido: ${e.message}');
    } catch (e) {
      if (e.toString().contains('could not be found') ||
          e.toString().contains('no existe')) {
        rethrow;
      }
      throw Exception('Error obteniendo pedido: $e');
    }
  }

  static Future<Pedido> actualizarEstadoPedido(
    String pedidoId,
    EstadoPedido nuevoEstado,
  ) async {
    try {
      await AppwriteService.tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        rowId: pedidoId,
        data: {'estado': nuevoEstado.name},
      );

      final pedido = await obtenerPedidoPorId(pedidoId);
      return pedido;
    } on AppwriteException catch (e) {
      throw Exception('Error actualizando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error actualizando pedido: $e');
    }
  }

  static Future<void> eliminarPedido(String pedidoId) async {
    try {
      await AppwriteService.tablesDB.deleteRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        rowId: pedidoId,
      );
    } on AppwriteException catch (e) {
      throw Exception('Error eliminando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando pedido: $e');
    }
  }

  static Future<Pedido> confirmarPago(String pedidoId) async {
    try {
      if (pedidoId.isEmpty) {
        throw Exception(
          'El ID del pedido está vacío. No se puede confirmar el pago.',
        );
      }

      final pedido = await obtenerPedidoPorId(pedidoId);
      if (pedido.estado == EstadoPedido.completado) {
        throw Exception(
          'Este pedido ya fue completado. No se puede confirmar el pago nuevamente.',
        );
      }

      if (pedido.estado == EstadoPedido.cancelado) {
        throw Exception(
          'Este pedido fue cancelado. No se puede confirmar el pago.',
        );
      }

      final pedidoActualizado = pedido.copyWith(
        pagoConfirmado: true,
        fechaConfirmacionPago: DateTime.now(),
      );

      final data = {
        'pagoConfirmado': true,
        'fechaConfirmacionPago': DateTime.now().toIso8601String(),
      };

      await AppwriteService.tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        rowId: pedidoId,
        data: data,
      );

      return pedidoActualizado;
    } on AppwriteException catch (e) {
      if (e.code == 404 || e.message?.contains('could not be found') == true) {
        throw Exception(
          'El pedido con ID "$pedidoId" no existe en la base de datos. '
          'Puede que haya sido eliminado o nunca se haya creado correctamente.',
        );
      }
      if (e.message?.contains('Unknown attribute') == true ||
          e.message?.contains('pagoConfirmado') == true) {
        throw Exception(
          'Los campos de confirmación de pago no están configurados en Appwrite. '
          'Por favor, agrega los atributos "pagoConfirmado" (Boolean) y '
          '"fechaConfirmacionPago" (String) en la colección de pedidos. '
          'Revisa el archivo SOLUCION_ERROR_PAGO_CONFIRMADO.md para instrucciones detalladas.',
        );
      }
      throw Exception('Error confirmando pago: ${e.message}');
    } catch (e) {
      if (e.toString().contains('no existe') ||
          e.toString().contains('eliminado') ||
          e.toString().contains('cancelado') ||
          e.toString().contains('completado')) {
        rethrow;
      }
      throw Exception('Error confirmando pago: $e');
    }
  }

  static Future<Pedido> verificarPagoAdmin(
    String pedidoId,
    bool pagoRecibido, {
    String? observaciones,
  }) async {
    try {
      final pedido = await obtenerPedidoPorId(pedidoId);

      final nuevoEstado = pagoRecibido
          ? EstadoPedido.completado
          : EstadoPedido.cancelado;

      final pedidoActualizado = pedido.copyWith(
        estado: nuevoEstado,
        pagoVerificadoPorAdmin: pagoRecibido,
        fechaVerificacionAdmin: DateTime.now(),
        observacionesPago: observaciones,
      );

      final data = {
        'estado': nuevoEstado.name,
        'pagoVerificadoPorAdmin': pagoRecibido,
        'fechaVerificacionAdmin': DateTime.now().toIso8601String(),
      };

      if (observaciones != null && observaciones.isNotEmpty) {
        data['observacionesPago'] = observaciones;
      }

      await AppwriteService.tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.pedidosCollectionId,
        rowId: pedidoId,
        data: data,
      );

      return pedidoActualizado;
    } on AppwriteException catch (e) {
      if (e.message?.contains('Unknown attribute') == true ||
          e.message?.contains('pagoVerificadoPorAdmin') == true ||
          e.message?.contains('fechaVerificacionAdmin') == true ||
          e.message?.contains('observacionesPago') == true) {
        throw Exception(
          'Los campos de verificación de pago no están configurados en Appwrite. '
          'Por favor, agrega los atributos "pagoVerificadoPorAdmin" (Boolean), '
          '"fechaVerificacionAdmin" (String) y "observacionesPago" (String) '
          'en la colección de pedidos. Consulta el archivo GUIA_AGREGAR_CAMPOS_VERIFICACION.md para más detalles.',
        );
      }
      throw Exception('Error verificando pago: ${e.message}');
    } catch (e) {
      throw Exception('Error verificando pago: $e');
    }
  }

  static Future<List<Pedido>> obtenerPagosPendientes() async {
    try {
      final todosLosPedidos = await obtenerPedidos();
      return todosLosPedidos
          .where(
            (p) =>
                p.metodoPago == MetodoPago.qr &&
                p.pagoConfirmado &&
                !p.pagoVerificadoPorAdmin &&
                p.estado != EstadoPedido.cancelado,
          )
          .toList()
        ..sort((a, b) {
          if (a.fechaConfirmacionPago != null &&
              b.fechaConfirmacionPago != null) {
            return b.fechaConfirmacionPago!.compareTo(a.fechaConfirmacionPago!);
          }
          return b.fechaCreacion.compareTo(a.fechaCreacion);
        });
    } catch (e) {
      throw Exception('Error obteniendo pagos pendientes: $e');
    }
  }

  static Future<Map<String, dynamic>> obtenerEstadisticas() async {
    try {
      final pedidos = await obtenerPedidos();

      final totalPedidos = pedidos.length;
      final pedidosCompletados = pedidos
          .where((p) => p.estado == EstadoPedido.completado)
          .length;
      final pedidosReservados = pedidos
          .where((p) => p.estado == EstadoPedido.reservado)
          .length;
      final pedidosCancelados = pedidos
          .where((p) => p.estado == EstadoPedido.cancelado)
          .length;

      final totalVentas = pedidos
          .where((p) => p.estado == EstadoPedido.completado)
          .fold(0.0, (sum, p) => sum + p.total);

      return {
        'totalPedidos': totalPedidos,
        'pedidosCompletados': pedidosCompletados,
        'pedidosReservados': pedidosReservados,
        'pedidosCancelados': pedidosCancelados,
        'totalVentas': totalVentas,
      };
    } catch (e) {
      throw Exception('Error obteniendo estadísticas: $e');
    }
  }

  static Future<void> eliminarTodosLosPedidos() async {
    try {
      final pedidos = await obtenerPedidos();
      for (final pedido in pedidos) {
        await eliminarPedido(pedido.id);
      }
    } catch (e) {
      throw Exception('Error eliminando todos los pedidos: $e');
    }
  }

  static Future<void> eliminarPedidosPorEstado(EstadoPedido estado) async {
    try {
      final pedidos = await obtenerPedidos();
      final pedidosFiltrados = pedidos
          .where((p) => p.estado == estado)
          .toList();
      for (final pedido in pedidosFiltrados) {
        await eliminarPedido(pedido.id);
      }
    } catch (e) {
      throw Exception('Error eliminando pedidos por estado: $e');
    }
  }
}
