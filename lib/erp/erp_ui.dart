import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../provides/auth_provider.dart';
import 'erp_api.dart';
import 'erp_models.dart';

/// Permisos del usuario en la tienda actual (rol + módulos). Se vuelve a
/// pedir al servidor cuando cambia el usuario o la tienda.
final accesoProvider = FutureProvider.autoDispose<Acceso>((ref) async {
  final usuario = ref.watch(authProvider);
  try {
    return await ErpApi.acceso();
  } catch (e) {
    // El dueño nunca se queda sin su menú aunque el servidor esté dormido.
    if (usuario?.esAdmin == true) {
      return Acceso(
        rol: 'admin',
        modulos: const [
          'ventas', 'inventario', 'compras', 'clientes', 'proveedores',
          'gastos', 'caja', 'reportes', 'equipo',
        ],
        negocioNombre: usuario?.negocio?.nombre ?? '',
      );
    }
    rethrow;
  }
});

String bs(num valor) => 'Bs. ${valor.toStringAsFixed(2)}';

String fechaHora(DateTime f) => DateFormat('dd/MM/yy HH:mm').format(f);
String soloFecha(DateTime f) => DateFormat('dd/MM/yyyy').format(f);
String soloHora(DateTime f) => DateFormat('HH:mm').format(f);

String mensajeDeError(Object e) => e.toString().replaceFirst('Exception: ', '');

void avisar(BuildContext context, String mensaje, {bool error = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: error ? AppTheme.darkRed : null,
        duration: Duration(seconds: error ? 5 : 3),
      ),
    );
}

const metodosVenta = {
  'efectivo': 'Efectivo',
  'qr': 'QR',
  'tarjeta': 'Tarjeta',
  'credito': 'Crédito',
};

String nombreMetodo(String m) =>
    metodosVenta[m] ?? (m == 'transferencia' ? 'Transferencia' : m);

const nombresRol = {
  'admin': 'Dueño',
  'gerente': 'Gerente',
  'cajero': 'Cajero',
  'almacen': 'Almacén',
};

String nombreRol(String r) => nombresRol[r] ?? r;

/// Muestra un cuadro para escribir un número. Devuelve null si se cancela.
Future<double?> pedirMonto(
  BuildContext context, {
  required String titulo,
  String etiqueta = 'Monto (Bs)',
  double? inicial,
  String confirmar = 'Aceptar',
}) {
  final c = TextEditingController(text: inicial == null ? '' : inicial.toString());
  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: etiqueta),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: () {
            final v = double.tryParse(c.text.trim().replaceAll(',', '.'));
            if (v == null || v < 0) return;
            Navigator.pop(ctx, v);
          },
          child: Text(confirmar),
        ),
      ],
    ),
  );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String accion = 'Confirmar',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(accion)),
      ],
    ),
  );
  return r == true;
}

/// Texto de recibo para compartir por WhatsApp u otra app.
String reciboTexto(VentaErp v, String negocio) {
  final b = StringBuffer()
    ..writeln(negocio)
    ..writeln('Recibo de venta #${v.numero}')
    ..writeln(fechaHora(v.fecha))
    ..writeln('─────────────────');
  for (final i in v.items) {
    b.writeln('${i.cantidad} x ${i.nombre}  ${bs(i.subtotal)}');
  }
  b.writeln('─────────────────');
  if (v.descuento > 0) b.writeln('Descuento: -${bs(v.descuento)}');
  b.writeln('TOTAL: ${bs(v.total)}');
  b.writeln('Pago: ${nombreMetodo(v.metodoPago)}');
  if (v.saldo > 0) b.writeln('Pagado: ${bs(v.pagado)} · Debe: ${bs(v.saldo)}');
  b.writeln('¡Gracias por su compra!');
  return b.toString();
}

/// Carga un futuro y muestra cargando / error con reintento / contenido.
class VistaAsincrona<T> extends StatelessWidget {
  final Future<T> futuro;
  final Widget Function(BuildContext context, T datos) construir;
  final VoidCallback alReintentar;

  const VistaAsincrona({
    super.key,
    required this.futuro,
    required this.construir,
    required this.alReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: futuro,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.textLight),
                  const SizedBox(height: 12),
                  Text(
                    mensajeDeError(snap.error!),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textLight),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: alReintentar,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }
        return construir(context, snap.data as T);
      },
    );
  }
}

/// Tarjeta con título y valor, para resúmenes.
class DatoResumen extends StatelessWidget {
  final String titulo;
  final String valor;
  final Color? color;
  final IconData? icono;

  const DatoResumen({
    super.key,
    required this.titulo,
    required this.valor,
    this.color,
    this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icono != null) ...[
                Icon(icono, size: 16, color: AppTheme.textLight),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  titulo,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            valor,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color ?? AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de sección con título.
class SeccionErp extends StatelessWidget {
  final String titulo;
  final Widget hijo;

  const SeccionErp({super.key, required this.titulo, required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          hijo,
        ],
      ),
    );
  }
}
