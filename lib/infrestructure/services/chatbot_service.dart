import 'package:dio/dio.dart';
import '../../config/server_config.dart';

class ChatbotService {
  final Dio _dio = Dio();
  final String baseUrl;

  ChatbotService({String? baseUrl}) 
      : baseUrl = baseUrl ?? ServerConfig.baseUrl;

  /// Prueba la conexión con el servidor
  Future<bool> probarConexion() async {
    try {
      print('🔍 Probando conexión con el servidor...');
      print('🔍 URL: ${ServerConfig.baseUrl}/health');
      
      final response = await _dio.get(
        '${ServerConfig.baseUrl}/health',
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      
      if (response.statusCode == 200) {
        print('✅ Conexión exitosa con el servidor');
        return true;
      }
      
      print('⚠️ Servidor respondió con código: ${response.statusCode}');
      return false;
    } on DioException catch (e) {
      print('❌ Error al probar conexión: ${e.type}');
      print('❌ Mensaje: ${e.message}');
      return false;
    } catch (e) {
      print('❌ Error inesperado al probar conexión: $e');
      return false;
    }
  }

  /// Envía un mensaje al chatbot a través del servidor Node.js
  Future<String> enviarMensaje(
    String mensaje,
    List<Map<String, String>> historial,
  ) async {
    try {
      // Imprimir configuración actual para debugging
      ServerConfig.printCurrentConfig();
      print('📤 Enviando mensaje al servidor Node.js...');
      print('📤 URL: ${ServerConfig.chatbotUrl}');
      print('📤 Mensaje: $mensaje');

      final response = await _dio.post(
        ServerConfig.chatbotUrl,
        data: {'mensaje': mensaje, 'historial': historial},
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => status! < 600,
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      print('📥 Status code: ${response.statusCode}');
      print('📥 Response type: ${response.data.runtimeType}');

      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data is Map<String, dynamic>) {
          if (data['respuesta'] != null) {
            print('✅ Respuesta recibida correctamente');
            return data['respuesta'] as String;
          }
          if (data['error'] != null) {
            print('⚠️ Error en respuesta: ${data['error']}');
            return data['error'] as String;
          }
        }
        print('⚠️ Respuesta no tiene formato esperado: $data');
        return 'No se recibió una respuesta válida del servidor. Por favor, verifica que el servidor esté funcionando correctamente.';
      }

      // Manejar errores HTTP
      final errorData = response.data;
      String errorMessage = 'Error desconocido del servidor';

      if (errorData is Map<String, dynamic>) {
        errorMessage = errorData['error']?.toString() ?? 'Error del servidor';
      } else if (errorData != null) {
        errorMessage = errorData.toString();
      }

      print('❌ Error del servidor (${response.statusCode}): $errorMessage');
      return 'Error del servidor: $errorMessage';

    } on DioException catch (e) {
      // Manejo específico de errores de Dio
      print('❌ DioException: ${e.type}');
      print('❌ Error: ${e.message}');
      print('❌ URL intentada: ${e.requestOptions.uri}');
      
      if (e.response != null) {
        print('❌ Status code: ${e.response!.statusCode}');
        print('❌ Response data: ${e.response!.data}');
      }

      // Mensajes de error más específicos y útiles
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return '⏱️ Tiempo de espera agotado.\n\n'
            'El servidor no respondió a tiempo. Verifica:\n'
            '1. Que el servidor Node.js esté corriendo\n'
            '2. Que esté en el puerto correcto (3000)\n'
            '3. Que no haya problemas de red';
      }
      
      if (e.type == DioExceptionType.connectionError) {
        return '🔌 No se pudo conectar al servidor.\n\n'
            'URL intentada: ${ServerConfig.baseUrl}\n\n'
            'Verifica:\n'
            '1. Que el servidor Node.js esté corriendo (ejecuta: npm start en la carpeta server)\n'
            '2. Si usas emulador Android, la URL debe ser: http://10.0.2.2:3000\n'
            '3. Si usas dispositivo físico, usa tu IP local: http://192.168.X.X:3000\n'
            '4. Que el puerto 3000 no esté bloqueado por firewall';
      }
      
      if (e.response != null) {
        final statusCode = e.response!.statusCode;
        final errorData = e.response!.data;

        if (statusCode == 401 || statusCode == 403) {
          return '🔒 Error de autenticación en el servidor.';
        }
        if (statusCode == 400) {
          final message = errorData is Map ? (errorData['error'] ?? 'Solicitud inválida') : 'Solicitud inválida';
          return '❌ Error: $message';
        }
        if (statusCode == 404) {
          return '🔍 Endpoint no encontrado.\n\n'
              'El servidor no tiene el endpoint /api/chatbot.\n'
              'Verifica que el servidor esté actualizado y tenga todas las rutas configuradas.';
        }
        if (statusCode == 500) {
          return '💥 Error interno del servidor.\n\n'
              'El servidor encontró un error al procesar tu solicitud.\n'
              'Revisa los logs del servidor para más detalles.';
        }
        return '❌ Error del servidor (${statusCode}). Por favor intenta más tarde.';
      }

      return '🔌 Error de conexión: ${e.message}\n\n'
          'Asegúrate de que:\n'
          '1. El servidor Node.js esté corriendo\n'
          '2. La URL sea correcta: ${ServerConfig.baseUrl}\n'
          '3. No haya problemas de red o firewall';
          
    } catch (e, stackTrace) {
      // Log completo del error para debugging
      print('❌ Error inesperado en chatbot: $e');
      print('❌ Stack trace: $stackTrace');
      return '❌ Error inesperado: ${e.toString()}\n\n'
          'Por favor, verifica que el servidor esté funcionando e intenta de nuevo.';
    }
  }
}
