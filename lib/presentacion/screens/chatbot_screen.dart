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
    // Mensaje de bienvenida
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

      // Detectar si el usuario quiere remover algo del carrito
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
        // Buscar el producto en el carrito actual
        final carrito = ref.read(carritoProvider);
        final productoEnCarrito = _buscarProductoEnCarrito(
          mensajeUsuario,
          carrito,
        );

        if (productoEnCarrito != null) {
          // Remover del carrito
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
          // Producto no encontrado en el carrito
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

      // Detectar si el usuario quiere agregar algo al carrito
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
          mensajeLower.contains('llevame');

      if (quiereAgregar) {
        // Buscar el último producto mencionado en la conversación
        final productosAsync = ref.read(productosProvider);
        final productos = productosAsync.value ?? [];
        final productoMencionado = _buscarProductoEnConversacion(
          mensajeUsuario,
          productos,
        );

        if (productoMencionado != null) {
          // Agregar al carrito
          final carritoNotifier = ref.read(carritoProvider.notifier);
          final cantidad = _extraerCantidadDeConversacion();

          carritoNotifier.agregarProducto(
            productoMencionado,
            cantidad: cantidad,
          );

          if (mounted) {
            setState(() {
              _mensajes.add({
                'mensaje':
                    '¡Listo! Agregué $cantidad ${productoMencionado.unidad} de ${productoMencionado.nombre} al carrito. ¿Necesitas algo más?',
                'tipo': 'bot',
              });
              _isLoading = false;
            });
          }

          _scrollToBottom();
          return;
        } else {
          // Producto no encontrado, pero el usuario quiere agregar algo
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

      final respuesta = await _chatbotService.enviarMensaje(
        mensajeUsuario,
        _mensajes
            .where((m) => m['tipo'] == 'user' || m['tipo'] == 'bot')
            .toList(),
      );

      if (mounted) {
        setState(() {
          _mensajes.add({'mensaje': respuesta, 'tipo': 'bot'});
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      // Log del error para debugging
      print('❌ Error en ChatbotScreen: $e');
      print('❌ Stack trace: $stackTrace');
      
      if (mounted) {
        setState(() {
          // Mostrar el mensaje de error completo si viene del servicio
          final mensajeError = e.toString().contains('Error') 
              ? e.toString()
              : 'Lo siento, hubo un error al conectar con el servidor.\n\n'
                  'Por favor verifica que:\n'
                  '1. El servidor Node.js esté corriendo\n'
                  '2. La conexión a internet funcione\n'
                  '3. Intenta de nuevo en unos momentos';
          
          _mensajes.add({
            'mensaje': mensajeError,
            'tipo': 'bot',
          });
          _isLoading = false;
        });
      }
    }

    _scrollToBottom();
  }

  /// Busca el producto mencionado en la conversación
  Producto? _buscarProductoEnConversacion(
    String mensaje,
    List<Producto> productos,
  ) {
    final mensajeLower = mensaje.toLowerCase();

    // Buscar en todos los mensajes recientes (últimos 10 para mejor contexto)
    final mensajesRecientes = _mensajes.reversed.take(10).toList();
    final textoCompleto = mensajesRecientes
        .map((m) => m['mensaje'] ?? '')
        .join(' ')
        .toLowerCase();

    // Buscar producto por nombre completo primero (más preciso)
    for (var producto in productos) {
      final nombreLower = producto.nombre.toLowerCase();

      // Buscar coincidencias exactas del nombre completo
      if (textoCompleto.contains(nombreLower) ||
          mensajeLower.contains(nombreLower)) {
        return producto;
      }
    }

    // Si no se encuentra por nombre completo, buscar por palabras clave
    for (var producto in productos) {
      final nombreLower = producto.nombre.toLowerCase();
      final palabrasProducto = nombreLower.split(' ');

      // Buscar por palabras clave (ej: "queso" encuentra "Queso Fresco")
      for (var palabra in palabrasProducto) {
        // Reducir el mínimo de caracteres a 2 para capturar más productos
        if (palabra.length > 2 &&
            (textoCompleto.contains(palabra) ||
                mensajeLower.contains(palabra))) {
          return producto;
        }
      }
    }

    // Buscar también en la descripción del producto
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

  /// Busca el producto en el carrito actual
  CarritoItem? _buscarProductoEnCarrito(
    String mensaje,
    List<CarritoItem> carrito,
  ) {
    final mensajeLower = mensaje.toLowerCase();

    // Buscar en todos los mensajes recientes (últimos 5)
    final mensajesRecientes = _mensajes.reversed.take(5).toList();
    final textoCompleto = mensajesRecientes
        .map((m) => m['mensaje'] ?? '')
        .join(' ')
        .toLowerCase();

    // Buscar producto en el carrito por nombre
    for (var item in carrito) {
      final nombreLower = item.producto.nombre.toLowerCase();
      final palabrasProducto = nombreLower.split(' ');

      // Buscar coincidencias
      if (textoCompleto.contains(nombreLower) ||
          mensajeLower.contains(nombreLower)) {
        return item;
      }

      // Buscar por palabras clave (ej: "arroz" encuentra "Arroz Premium")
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

  /// Extrae la cantidad de la conversación reciente (por defecto 1)
  int _extraerCantidadDeConversacion() {
    // PRIMERO: Buscar en el último mensaje del usuario (más reciente y preciso)
    final mensajesUsuario = _mensajes
        .where((m) => m['tipo'] == 'user')
        .toList();

    if (mensajesUsuario.isNotEmpty) {
      final ultimoMensajeUsuario = mensajesUsuario.last['mensaje'] ?? '';
      final ultimoMensajeLower = ultimoMensajeUsuario.toLowerCase();

      // Buscar números con unidades en el último mensaje del usuario
      final regex = RegExp(
        r'(\d+)\s*(kilo|kg|litro|l|botella|paquete|docena|unidad|unidades)',
      );
      final match = regex.firstMatch(ultimoMensajeLower);

      if (match != null) {
        final cantidad = int.tryParse(match.group(1) ?? '1') ?? 1;
        if (cantidad > 0 && cantidad <= 100) {
          // Validar cantidad razonable
          return cantidad;
        }
      }

      // Buscar palabras específicas en el último mensaje del usuario
      if (ultimoMensajeLower.contains('un kilo') ||
          ultimoMensajeLower.contains('1 kilo') ||
          ultimoMensajeLower.contains('un kg') ||
          ultimoMensajeLower.contains('1 kg')) {
        return 1;
      }
      if (ultimoMensajeLower.contains('dos kilos') ||
          ultimoMensajeLower.contains('2 kilos') ||
          ultimoMensajeLower.contains('dos kg') ||
          ultimoMensajeLower.contains('2 kg')) {
        return 2;
      }
      if (ultimoMensajeLower.contains('tres kilos') ||
          ultimoMensajeLower.contains('3 kilos') ||
          ultimoMensajeLower.contains('tres kg') ||
          ultimoMensajeLower.contains('3 kg')) {
        return 3;
      }

      // Buscar solo números simples (1-10) en el último mensaje
      final regexNumeroSimple = RegExp(r'\b([1-9]|10)\b');
      final matchNumero = regexNumeroSimple.firstMatch(ultimoMensajeLower);
      if (matchNumero != null) {
        final cantidad = int.tryParse(matchNumero.group(1) ?? '1') ?? 1;
        if (cantidad > 0 && cantidad <= 10) {
          return cantidad;
        }
      }

      // Buscar palabras como "un", "una", "dos", "tres" SOLO en el último mensaje
      if (ultimoMensajeLower.contains(RegExp(r'\bun\b')) ||
          ultimoMensajeLower.contains(RegExp(r'\buna\b'))) {
        return 1;
      }
      if (ultimoMensajeLower.contains(RegExp(r'\bdos\b'))) return 2;
      if (ultimoMensajeLower.contains(RegExp(r'\btres\b'))) return 3;
      if (ultimoMensajeLower.contains(RegExp(r'\bcuatro\b'))) return 4;
      if (ultimoMensajeLower.contains(RegExp(r'\bcinco\b'))) return 5;
    }

    // Si no se encuentra nada en el último mensaje del usuario, buscar en mensajes recientes
    // pero solo en mensajes del usuario, NO en mensajes del bot
    final mensajesUsuarioRecientes = _mensajes
        .where((m) => m['tipo'] == 'user')
        .toList()
        .reversed
        .take(3)
        .map((m) => m['mensaje'] ?? '')
        .join(' ')
        .toLowerCase();

    final regexGlobal = RegExp(
      r'(\d+)\s*(kilo|kg|litro|l|botella|paquete|docena|unidad|unidades)',
    );
    final matchGlobal = regexGlobal.firstMatch(mensajesUsuarioRecientes);

    if (matchGlobal != null) {
      final cantidad = int.tryParse(matchGlobal.group(1) ?? '1') ?? 1;
      if (cantidad > 0 && cantidad <= 100) {
        return cantidad;
      }
    }

    return 1; // Por defecto 1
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
