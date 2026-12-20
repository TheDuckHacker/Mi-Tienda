import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../config/models/negocio.dart';
import '../config/theme.dart';

/// Muestra el código de la tienda para que el dueño lo copie o lo comparta
/// con sus clientes por WhatsApp.
class CodigoNegocioTarjeta extends StatelessWidget {
  final Negocio negocio;

  const CodigoNegocioTarjeta({super.key, required this.negocio});

  String get _mensajeParaCompartir =>
      'Hola 👋 Ya puedes comprar en "${negocio.nombre}" desde la app.\n'
      'Entra con este código de tienda: ${negocio.codigo}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Código de tu tienda',
                  style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  negocio.codigo,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Compártelo con tus clientes para que entren a tu tienda.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copiar código',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: negocio.codigo));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Código copiado')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Compartir',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => Share.share(_mensajeParaCompartir),
          ),
        ],
      ),
    );
  }
}
