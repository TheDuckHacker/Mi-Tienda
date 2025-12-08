import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../infrestructure/services/chatbot_service.dart';
import '../../provides/carrito_provider.dart';
import '../../provides/productos_provider.dart';
import '../../config/models/producto.dart';
import '../../config/models/carrito_item.dart';

class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key});

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _mensajes = [];
  final ChatbotService _chatbotService = ChatbotService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _mensajes.add({
      'mensaje':
          '¡Hola! 👋 Soy la Caserita de Mi Tienda. ¿En qué puedo ayudarte hoy?',
      'tipo': 'bot',
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _enviarMensaje() async {
    if (_messageController.text.trim().isEmpty || _isLoading) return;

    final mensajeUsuario = _messageController.text.trim();
    _messageController.clear();

    if (mounted) {
      setState(() {
        _mensajes.add({'mensaje': mensajeUsuario, 'tipo': 'user'});
        _isLoading = true;
      });
    }

    _scrollToBottom();

    try {
      final mensajeLower = mensajeUsuario.toLowerCase();

      final quiereRemover =
          mensajeLower.contains('quitar') ||
          mensajeLower.contains('remover') ||
          mensajeLower.contains('eliminar') ||
          mensajeLower.contains('sacar') ||
          mensajeLower.contains('quita') ||
          mensajeLower.contains('quita del carrito') ||
          mensajeLower.contains('saca del carrito') ||
          mensajeLower.contains('elimina del carrito');

      if (quiereRemover) {
        final carrito = ref.read(carritoProvider);
        final productoEnCarrito = _buscarProductoEnCarrito(
          mensajeUsuario,
          carrito,
        );

        if (productoEnCarrito != null) {
          final carritoNotifier = ref.read(carritoProvider.notifier);
          carritoNotifier.removerProducto(productoEnCarrito.producto.id);

          if (mounted) {
            setState(() {
              _mensajes.add({
                'mensaje':
                    '¡Listo! Quité ${productoEnCarrito.producto.nombre} del carrito. ¿Necesitas algo más?',
                'tipo': 'bot',
              });
              _isLoading = false;
            });
          }

          _scrollToBottom();
          return;
        } else {
          if (mounted) {
            setState(() {
              _mensajes.add({
                'mensaje':
                    'No encontré ese producto en tu carrito. ¿Puedes decirme cuál quieres quitar?',
                'tipo': 'bot',
              });
              _isLoading = false;
            });
          }

          _scrollToBottom();
          return;
        }
      }

      final tieneCantidadDinero = RegExp(
        r'\d+\s*(?:bs|boliviano|bolivianos|b\.?s\.?)',
        caseSensitive: false,
      ).hasMatch(mensajeLower);

      final quiereAgregar =
          mensajeLower.contains('ponlo') ||
          mensajeLower.contains('agregar') ||
          mensajeLower.contains('agrega') ||
          mensajeLower.contains('ponme') ||
          mensajeLower.contains('pon') ||
          (mensajeLower.contains('carrito') && !quiereRemover) ||
          mensajeLower.contains('quiero comprar') ||
          mensajeLower.contains('quiero pedir') ||
          mensajeLower.contains('prepara') ||
          mensajeLower.contains('preparar') ||
          mensajeLower.contains('preparame') ||
          mensajeLower.contains('pedido') ||
          mensajeLower.contains('pedir') ||
          mensajeLower.contains('dame') ||
          mensajeLower.contains('me das') ||
          mensajeLower.contains('necesito') ||
          mensajeLower.contains('quiero') ||
          mensajeLower.contains('llevo') ||
          mensajeLower.contains('llevame') ||
          tieneCantidadDinero;

      if (quiereAgregar) {
        final productosAsync = ref.read(productosProvider);
        final productos = productosAsync.value ?? [];
        final productoMencionado = _buscarProductoEnConversacion(
          mensajeUsuario,
          productos,
        );

        if (productoMencionado != null) {
          final carritoNotifier = ref.read(carritoProvider.notifier);
          final resultadoCantidad = _extraerCantidadDeConversacion(
            mensajeUsuario,
            productoMencionado,
          );
          final cantidad = resultadoCantidad['cantidad'] as int;
          final esPorDinero = resultadoCantidad['esPorDinero'] as bool;
          final cantidadDinero = resultadoCantidad['cantidadDinero'] as double?;
          final cantidadPeso = resultadoCantidad['cantidadPeso'] as double?;
          final unidadPeso = resultadoCantidad['unidadPeso'] as String?;

          if (cantidadPeso != null && unidadPeso != null) {
            final precioTotal = productoMencionado.precio * cantidadPeso;
            final productoAjustado = productoMencionado.copyWith(
              precio: precioTotal,
              unidad: '${cantidadPeso.toStringAsFixed(2)} $unidadPeso',
            );
            carritoNotifier.agregarProducto(productoAjustado, cantidad: 1);
          } else {
            carritoNotifier.agregarProducto(
              productoMencionado,
              cantidad: cantidad,
            );
          }

          if (mounted) {
            setState(() {
              String mensajeRespuesta;
              if (cantidadPeso != null && unidadPeso != null) {
                String cantidadTexto;
                if (cantidadPeso == 0.25) {
                  cantidadTexto = 'cuarto de kilo';
                } else if (cantidadPeso == 0.5) {
                  cantidadTexto = 'medio kilo';
                } else if (cantidadPeso == 0.75) {
                  cantidadTexto = 'tres cuartos de kilo';
                } else if (cantidadPeso == 1.0) {
                  cantidadTexto = '1 kilo';
                } else {
                  cantidadTexto = '$cantidadPeso kilos';
                }
                final precioTotal = productoMencionado.precio * cantidadPeso;
                mensajeRespuesta =
                    '¡Listo! Agregué $cantidadTexto de ${productoMencionado.nombre} (${precioTotal.toStringAsFixed(2)} Bs) al carrito. ¿Necesitas algo más?';
              } else if (esPorDinero && cantidadDinero != null) {
                mensajeRespuesta =
                    '¡Listo! Con $cantidadDinero Bs puedes comprar $cantidad ${productoMencionado.unidad} de ${productoMencionado.nombre}. Ya lo agregué al carrito. ¿Necesitas algo más?';
              } else {
                mensajeRespuesta =
                    '¡Listo! Agregué $cantidad ${productoMencionado.unidad} de ${productoMencionado.nombre} al carrito. ¿Necesitas algo más?';
              }
              _mensajes.add({'mensaje': mensajeRespuesta, 'tipo': 'bot'});
              _isLoading = false;
            });
          }

          _scrollToBottom();
          return;
        } else {
          if (mounted) {
            setState(() {
              _mensajes.add({
                'mensaje':
                    'No pude identificar qué producto quieres agregar. Por favor, menciona el nombre del producto, por ejemplo: "quiero agregar arroz" o "prepara un pedido de queso".',
                'tipo': 'bot',
              });
              _isLoading = false;
            });
          }

          _scrollToBottom();
          return;
        }
      }

      final historialFormateado = _mensajes
          .where((m) => m['tipo'] == 'user' || m['tipo'] == 'bot')
          .map(
            (m) => <String, String>{
              'tipo': m['tipo'] ?? 'user',
              'mensaje': m['mensaje'] ?? '',
            },
          )
          .toList();

      print('📤 Enviando mensaje al chatbot: $mensajeUsuario');
      print('📤 Historial: ${historialFormateado.length} mensajes');

      final respuesta = await _chatbotService.enviarMensaje(
        mensajeUsuario,
        historialFormateado,
      );

      print(
        '📥 Respuesta recibida: ${respuesta.substring(0, respuesta.length > 100 ? 100 : respuesta.length)}...',
      );

      if (mounted) {
        setState(() {
          if (respuesta.trim().isEmpty) {
            _mensajes.add({
              'mensaje':
                  'Lo siento, no recibí una respuesta válida. Intenta de nuevo.',
              'tipo': 'bot',
            });
          } else {
            _mensajes.add({'mensaje': respuesta, 'tipo': 'bot'});
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error en ChatbotScreen: $e');

      if (mounted) {
        setState(() {
          String mensajeError;
          final errorStr = e.toString().toLowerCase();

          if (errorStr.contains('connection') ||
              errorStr.contains('conexión') ||
              errorStr.contains('timeout') ||
              errorStr.contains('no se pudo conectar')) {
            mensajeError =
                'No se pudo conectar al servidor.\n\n'
                'Por favor verifica que:\n'
                '1. El servidor Node.js esté corriendo en http://localhost:3000\n'
                '2. La conexión a internet funcione\n'
                '3. Intenta de nuevo en unos momentos';
          } else if (errorStr.contains('404') ||
              errorStr.contains('endpoint no encontrado')) {
            mensajeError =
                'El servidor no está respondiendo correctamente.\n\n'
                'Verifica que el servidor esté corriendo y tenga el endpoint /api/chatbot configurado.';
          } else if (errorStr.contains('500') ||
              errorStr.contains('error interno')) {
            mensajeError =
                'Error en el servidor. Por favor, intenta de nuevo en unos momentos.';
          } else {
            mensajeError = 'Error: ${e.toString()}';
          }

          _mensajes.add({'mensaje': mensajeError, 'tipo': 'bot'});
          _isLoading = false;
        });
      }
    }

    _scrollToBottom();
  }

  Producto? _buscarProductoEnConversacion(
    String mensaje,
    List<Producto> productos,
  ) {
    final mensajeLower = mensaje.toLowerCase();

    final mensajesRecientes = _mensajes.reversed.take(10).toList();
    final textoCompleto = mensajesRecientes
        .map((m) => m['mensaje'] ?? '')
        .join(' ')
        .toLowerCase();

    for (var producto in productos) {
      final nombreLower = producto.nombre.toLowerCase();

      if (textoCompleto.contains(nombreLower) ||
          mensajeLower.contains(nombreLower)) {
        return producto;
      }
    }

    for (var producto in productos) {
      final nombreLower = producto.nombre.toLowerCase();
      final palabrasProducto = nombreLower.split(' ');

      for (var palabra in palabrasProducto) {
        if (palabra.length > 2 &&
            (textoCompleto.contains(palabra) ||
                mensajeLower.contains(palabra))) {
          return producto;
        }
      }
    }

    for (var producto in productos) {
      final descripcionLower = producto.descripcion.toLowerCase();
      final palabrasDescripcion = descripcionLower.split(' ');

      for (var palabra in palabrasDescripcion) {
        if (palabra.length > 3 &&
            (textoCompleto.contains(palabra) ||
                mensajeLower.contains(palabra))) {
          return producto;
        }
      }
    }

    return null;
  }

  CarritoItem? _buscarProductoEnCarrito(
    String mensaje,
    List<CarritoItem> carrito,
  ) {
    final mensajeLower = mensaje.toLowerCase();

    final mensajesRecientes = _mensajes.reversed.take(5).toList();
    final textoCompleto = mensajesRecientes
        .map((m) => m['mensaje'] ?? '')
        .join(' ')
        .toLowerCase();

    for (var item in carrito) {
      final nombreLower = item.producto.nombre.toLowerCase();
      final palabrasProducto = nombreLower.split(' ');

      if (textoCompleto.contains(nombreLower) ||
          mensajeLower.contains(nombreLower)) {
        return item;
      }

      for (var palabra in palabrasProducto) {
        if (palabra.length > 3 &&
            (textoCompleto.contains(palabra) ||
                mensajeLower.contains(palabra))) {
          return item;
        }
      }
    }

    return null;
  }

  Map<String, dynamic> _extraerCantidadDeConversacion(
    String mensajeUsuario,
    Producto producto,
  ) {
    final mensajeLower = mensajeUsuario.toLowerCase();
    final unidadLower = producto.unidad.toLowerCase();

    final unidadesPorPeso = [
      'kg',
      'kilo',
      'kilos',
      'gramo',
      'gramos',
      'g',
      'libra',
      'libras',
      'lb',
      'lbs',
    ];
    final esProductoPorPeso = unidadesPorPeso.any(
      (u) => unidadLower.contains(u),
    );

    final regexDinero = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:bs|boliviano|bolivianos|b\.?s\.?|b\.?o\.?s\.?)',
      caseSensitive: false,
    );
    final matchDinero = regexDinero.firstMatch(mensajeLower);

    if (matchDinero != null && !esProductoPorPeso) {
      final cantidadDinero =
          double.tryParse(matchDinero.group(1) ?? '0') ?? 0.0;
      if (cantidadDinero > 0 && producto.precio > 0) {
        final cantidadUnidades = (cantidadDinero / producto.precio).floor();
        if (cantidadUnidades > 0 && cantidadUnidades <= 1000) {
          return {
            'cantidad': cantidadUnidades,
            'esPorDinero': true,
            'cantidadDinero': cantidadDinero,
          };
        }
      }
    }

    if (esProductoPorPeso) {
      final regexMedio = RegExp(
        r'(medio|media)\s*(?:kilo|kg)',
        caseSensitive: false,
      );
      if (regexMedio.hasMatch(mensajeLower)) {
        return {
          'cantidad': 1,
          'esPorDinero': false,
          'cantidadDinero': null,
          'cantidadPeso': 0.5,
          'unidadPeso': 'kilo',
        };
      }

      final regexCuarto = RegExp(
        r'(cuarto|cuarta)\s*(?:kilo|kg)',
        caseSensitive: false,
      );
      if (regexCuarto.hasMatch(mensajeLower)) {
        return {
          'cantidad': 1,
          'esPorDinero': false,
          'cantidadDinero': null,
          'cantidadPeso': 0.25,
          'unidadPeso': 'kilo',
        };
      }

      final regexTresCuartos = RegExp(
        r'(tres\s*cuartos|3/4|tres\s*cuartas)\s*(?:kilo|kg)',
        caseSensitive: false,
      );
      if (regexTresCuartos.hasMatch(mensajeLower)) {
        return {
          'cantidad': 1,
          'esPorDinero': false,
          'cantidadDinero': null,
          'cantidadPeso': 0.75,
          'unidadPeso': 'kilo',
        };
      }

      final regexKilos = RegExp(
        r'(\d+(?:\.\d+)?)\s*(?:kilo|kg|kilos)',
        caseSensitive: false,
      );
      final matchKilos = regexKilos.firstMatch(mensajeLower);
      if (matchKilos != null) {
        final cantidadKilos =
            double.tryParse(matchKilos.group(1) ?? '1') ?? 1.0;
        if (cantidadKilos > 0 && cantidadKilos <= 100) {
          return {
            'cantidad': 1,
            'esPorDinero': false,
            'cantidadDinero': null,
            'cantidadPeso': cantidadKilos,
            'unidadPeso': 'kilo',
          };
        }
      }
    }

    final regexCantidad = RegExp(
      r'(\d+)\s*(kilo|kg|litro|l|botella|paquete|docena|unidad|unidades)',
    );
    final matchCantidad = regexCantidad.firstMatch(mensajeLower);

    if (matchCantidad != null) {
      final cantidad = int.tryParse(matchCantidad.group(1) ?? '1') ?? 1;
      if (cantidad > 0 && cantidad <= 100) {
        return {
          'cantidad': cantidad,
          'esPorDinero': false,
          'cantidadDinero': null,
        };
      }
    }

    final regexNumeroSimple = RegExp(r'\b(\d+)\b');
    final matchNumero = regexNumeroSimple.firstMatch(mensajeLower);
    if (matchNumero != null) {
      final cantidad = int.tryParse(matchNumero.group(1) ?? '1') ?? 1;
      if (cantidad > 0 && cantidad <= 100) {
        return {
          'cantidad': cantidad,
          'esPorDinero': false,
          'cantidadDinero': null,
        };
      }
    }

    return {'cantidad': 1, 'esPorDinero': false, 'cantidadDinero': null};
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Caserita',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                letterSpacing: -0.5,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Container(
        decoration: const BoxDecoration(color: AppTheme.backgroundColor),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _mensajes.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _mensajes.length) {
                    return _buildLoadingMessage();
                  }
                  return _buildMessageBubble(_mensajes[index]);
                },
              ),
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, String> mensaje) {
    final isUser = mensaje['tipo'] == 'user';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(
                Icons.smart_toy_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isUser ? AppTheme.primaryRed : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 20),
                ),
                border: !isUser
                    ? Border.all(color: AppTheme.borderColor, width: 1)
                    : null,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Text(
                mensaje['mensaje'] ?? '',
                style: TextStyle(
                  color: isUser ? Colors.white : AppTheme.textDark,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow,
                shape: BoxShape.circle,
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: Colors.black,
                size: 22,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingMessage() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppTheme.borderColor, width: 1),
        ),
        boxShadow: AppTheme.elevatedShadow,
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderColor, width: 1),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Escribe tu mensaje...',
                    hintStyle: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 15,
                    ),
                    filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppTheme.textDark,
                  ),
                  maxLines: null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _enviarMensaje(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.send, color: Colors.white),
                onPressed: _isLoading ? null : _enviarMensaje,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
