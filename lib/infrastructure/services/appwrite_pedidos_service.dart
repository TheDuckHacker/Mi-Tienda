import 'package:appwrite/appwrite.dart';
import 'package:dio/dio.dart';
import 'appwrite_service.dart';
import 'negocio_contexto.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/pedido.dart';
import '../../config/server_config.dart';
import '../../erp/erp_api.dart';

class AppwritePedidosService {
  static final Dio _dio = Dio();

  /// Llama al servidor autenticándose con un JWT de la sesión de Appwrite.
  /// El servidor valida la sesión, aplica las reglas y crea/modifica el
  /// pedido con permisos que solo permiten verlo al cliente y al dueño de
  /// la tienda.
  static Future<Pedido> _llamarServidor(
    String ruta,
    String accion, {
    Map<String, dynamic> cuerpo = const {},
  }) async {
    try {
      final jwt = await AppwriteService.jwtParaServidor();

      final response = await _dio.post(
        '${ServerConfig.baseUrl}/api/pedidos$ruta',
        data: cuerpo,
        options: Options(
          headers: {'Authorization': 'Bearer $jwt'},
          validateStatus: (status) => status != null && status < 600,
          // El plan gratuito de Render tarda ~50 s en despertar.
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      final data = response.data;
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          data is Map &&
          data['pedido'] is Map) {
        return Pedido.fromJson(Map<String, dynamic>.from(data['pedido'] as Map));
      }

      final mensaje = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Error del servidor (${response.statusCode})';
      throw Exception(mensaje);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception(
          'Error $accion: el servidor está tardando en responder. Intenta de nuevo en un momento.',
        );
      }
      throw Exception(
        'Error $accion: no se pudo conectar con el servidor. Revisa tu conexión.',
      );
    } on AppwriteException catch (e) {
      throw Exception('Error $accion: ${e.message}');
    }
  }

  /// Crea el pedido en el servidor. La app solo envía qué productos y
  /// cuántos: precios, total, estado y fechas los define el servidor.
  static Future<Pedido> crearPedido(Pedido pedido) async {
    try {
      return await _llamarServidor(
        '',
        'creando pedido',
        cuerpo: {
          'negocioId': NegocioContexto.idRequerido,
          'metodoPago': pedido.metodoPago.name,
          'clienteNombre': pedido.clienteNombre,
          'clienteTelefono': pedido.clienteTelefono,
          'items': pedido.items
              .map(
                (item) => {
                  'productoId': item.producto.id,
                  'cantidad': item.cantidad,
                },
              )
              .toList(),
        },
      );
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// El cliente cancela su propio pedido (solo si sigue reservado).
  static Future<Pedido> cancelarPedido(String pedidoId) {
    return _llamarServidor('/$pedidoId/cancelar', 'cancelando pedido');
  }

  static Future<List<Pedido>> obtenerPedidos({int maxReintentos = 3}) async {
    int intentos = 0;

    while (intentos < maxReintentos) {
      try {
        final filas = await AppwriteService.listarTodasLasFilas(
          tableId: AppwriteConfig.pedidosCollectionId,
          queries: [
            Query.equal('negocioId', NegocioContexto.idRequerido),
            Query.orderDesc('fechaCreacion'),
          ],
        );

        return filas.map((doc) {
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
    // Entregar un pedido descuenta el stock y lo registra como venta: lo hace
    // el servidor para que sea una sola operación consistente.
    if (nuevoEstado == EstadoPedido.completado) {
      return ErpApi.completarPedido(pedidoId);
    }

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

  /// El cliente avisa que ya pagó por QR. El servidor valida que el
  /// pedido sea suyo y que siga reservado.
  static Future<Pedido> confirmarPago(String pedidoId) {
    if (pedidoId.isEmpty) {
      throw Exception(
        'El ID del pedido está vacío. No se puede confirmar el pago.',
      );
    }
    return _llamarServidor('/$pedidoId/confirmar-pago', 'confirmando pago');
  }

  static Future<Pedido> verificarPagoAdmin(
    String pedidoId,
    bool pagoRecibido, {
    String? observaciones,
  }) async {
    // Pago recibido = el pedido se entrega: stock y venta los resuelve el servidor.
    if (pagoRecibido) {
      return ErpApi.completarPedido(
        pedidoId,
        pagoVerificado: true,
        observaciones: observaciones,
      );
    }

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
