import 'package:appwrite/appwrite.dart';
import 'appwrite_service.dart';
import '../../config/appwrite_config.dart';
import '../../config/models/pedido.dart';

/// Servicio para gestionar pedidos en Appwrite
class AppwritePedidosService {
  /// Crear un nuevo pedido
  static Future<Pedido> crearPedido(Pedido pedido) async {
    try {
      final pedidoJson = pedido.toJson();
      pedidoJson.remove('id'); // Appwrite genera el ID

      final response = await AppwriteService.databases.createDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        documentId: ID.unique(),
        data: pedidoJson,
        permissions: [
          Permission.read(Role.any()),
          Permission.write(Role.any()),
        ],
      );

      final data = Map<String, dynamic>.from(response.data);
      data['id'] = response.$id;
      return Pedido.fromJson(data);
    } on AppwriteException catch (e) {
      throw Exception('Error creando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error creando pedido: $e');
    }
  }

  /// Obtener todos los pedidos
  static Future<List<Pedido>> obtenerPedidos() async {
    try {
      final response = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        queries: [Query.orderDesc('fechaCreacion')],
      );

      return response.documents.map((doc) {
        final data = Map<String, dynamic>.from(doc.data);
        data['id'] = doc.$id;
        return Pedido.fromJson(data);
      }).toList();
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        return [];
      }
      throw Exception('Error obteniendo pedidos: ${e.message}');
    } catch (e) {
      throw Exception('Error obteniendo pedidos: $e');
    }
  }

  /// Obtener pedidos de un cliente específico
  static Future<List<Pedido>> obtenerPedidosCliente(String clienteId) async {
    try {
      // Obtener todos los pedidos y filtrar en memoria
      // (Solución temporal hasta que se agregue el atributo clienteId en Appwrite)
      final todosLosPedidos = await obtenerPedidos();

      // Filtrar por clienteId
      final pedidosCliente = todosLosPedidos
          .where((pedido) => pedido.clienteId == clienteId)
          .toList();

      return pedidosCliente;
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        return [];
      }
      throw Exception('Error obteniendo pedidos del cliente: ${e.message}');
    } catch (e) {
      throw Exception('Error obteniendo pedidos del cliente: $e');
    }
  }

  /// Obtener un pedido por ID
  static Future<Pedido> obtenerPedidoPorId(String pedidoId) async {
    try {
      final response = await AppwriteService.databases.getDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        documentId: pedidoId,
      );

      final data = Map<String, dynamic>.from(response.data);
      data['id'] = response.$id;
      return Pedido.fromJson(data);
    } on AppwriteException catch (e) {
      throw Exception('Error obteniendo pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error obteniendo pedido: $e');
    }
  }

  /// Actualizar estado de un pedido
  static Future<Pedido> actualizarEstadoPedido(
    String pedidoId,
    EstadoPedido nuevoEstado,
  ) async {
    try {
      final pedido = await obtenerPedidoPorId(pedidoId);
      final pedidoActualizado = pedido.copyWith(estado: nuevoEstado);
      final pedidoJson = pedidoActualizado.toJson();
      pedidoJson.remove('id');

      await AppwriteService.databases.updateDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        documentId: pedidoId,
        data: pedidoJson,
      );

      return pedidoActualizado;
    } on AppwriteException catch (e) {
      throw Exception('Error actualizando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error actualizando pedido: $e');
    }
  }

  /// Eliminar un pedido
  static Future<void> eliminarPedido(String pedidoId) async {
    try {
      await AppwriteService.databases.deleteDocument(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        documentId: pedidoId,
      );
    } on AppwriteException catch (e) {
      throw Exception('Error eliminando pedido: ${e.message}');
    } catch (e) {
      throw Exception('Error eliminando pedido: $e');
    }
  }

  /// Obtener estadísticas de pedidos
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
}
