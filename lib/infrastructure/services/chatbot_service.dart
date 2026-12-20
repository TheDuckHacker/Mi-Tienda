import 'package:dio/dio.dart';
import '../../config/server_config.dart';
import 'negocio_contexto.dart';

class ChatbotService {
  final Dio _dio = Dio();
  final String baseUrl;

  ChatbotService({String? baseUrl}) : baseUrl = baseUrl ?? ServerConfig.baseUrl;

  Future<bool> probarConexion() async {
    try {
      final response = await _dio.get(
        '${ServerConfig.baseUrl}/health',
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<String> enviarMensaje(
    String mensaje,
    List<Map<String, String>> historial,
  ) async {
    try {
      final historialFormateado = historial
          .map(
            (m) => <String, String>{
              'tipo': m['tipo'] ?? 'user',
              'mensaje': m['mensaje'] ?? '',
            },
          )
          .toList();

      final response = await _dio.post(
        ServerConfig.chatbotUrl,
        data: {
          'mensaje': mensaje,
          'historial': historialFormateado,
          'negocioId': NegocioContexto.actual?.id,
        },
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => status! < 600,
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;

        if (data is Map<String, dynamic>) {
          if (data['respuesta'] != null) {
            return data['respuesta'] as String;
          }
          if (data['error'] != null) {
            return data['error'] as String;
          }
        }
        return 'No se recibió una respuesta válida del servidor.';
      }

      final errorData = response.data;
      String errorMessage = 'Error desconocido del servidor';

      if (errorData is Map<String, dynamic>) {
        errorMessage = errorData['error']?.toString() ?? 'Error del servidor';
      } else if (errorData != null) {
        errorMessage = errorData.toString();
      }

      return 'Error del servidor: $errorMessage';
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'El servidor está tardando en responder. Si es la primera petición, puede tardar ~50 segundos (servidor "dormido"). Por favor, intenta de nuevo.';
      }

      if (e.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar al servidor. Verifica que esté corriendo.';
      }

      if (e.response != null) {
        final statusCode = e.response!.statusCode;
        final errorData = e.response!.data;

        if (statusCode == 401 || statusCode == 403) {
          return 'Error de autenticación en el servidor.';
        }
        if (statusCode == 400) {
          final message = errorData is Map
              ? (errorData['error'] ?? 'Solicitud inválida')
              : 'Solicitud inválida';
          return 'Error: $message';
        }
        if (statusCode == 404) {
          return 'Endpoint no encontrado. Verifica la configuración del servidor.';
        }
        if (statusCode == 500) {
          return 'Error interno del servidor.';
        }
        return 'Error del servidor ($statusCode).';
      }

      return 'Error de conexión: ${e.message}';
    } catch (e) {
      return 'Error inesperado: ${e.toString()}';
    }
  }
}
