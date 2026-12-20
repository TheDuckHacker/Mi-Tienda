import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../infrastructure/services/negocio_contexto.dart';
import 'erp_api.dart';
import 'erp_models.dart';

/// Venta guardada en el dispositivo mientras no hay conexión con el servidor.
class VentaPendiente {
  final String ref;
  final Map<String, dynamic> cuerpo;
  final DateTime creada;
  final String? error;

  const VentaPendiente({
    required this.ref,
    required this.cuerpo,
    required this.creada,
    this.error,
  });

  double get totalEstimado => (cuerpo['totalEstimado'] as num?)?.toDouble() ?? 0;

  Map<String, dynamic> toJson() => {
    'ref': ref,
    'cuerpo': cuerpo,
    'creada': creada.toIso8601String(),
    'error': error,
  };

  factory VentaPendiente.fromJson(Map<String, dynamic> j) => VentaPendiente(
    ref: j['ref'] as String,
    cuerpo: Map<String, dynamic>.from(j['cuerpo'] as Map),
    creada: DateTime.tryParse(j['creada'] as String? ?? '') ?? DateTime.now(),
    error: j['error'] as String?,
  );

  VentaPendiente conError(String? e) =>
      VentaPendiente(ref: ref, cuerpo: cuerpo, creada: creada, error: e);
}

class ResultadoEnvio {
  final VentaErp? venta;
  final List<String> advertencias;

  /// La venta quedó guardada en el dispositivo y se enviará sola.
  final bool pendiente;

  const ResultadoEnvio({this.venta, this.advertencias = const [], this.pendiente = false});
}

/// Cola de ventas sin conexión. Cada venta lleva una referencia única
/// (`refCliente`), así que si se reenvía no se registra dos veces.
class VentaOutbox {
  static bool _sincronizando = false;

  static String _clave() => 'ventas_pendientes_${NegocioContexto.idRequerido}';

  static Future<List<VentaPendiente>> pendientes() async {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString(_clave());
    if (crudo == null) return [];
    try {
      return (jsonDecode(crudo) as List)
          .map((e) => VentaPendiente.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _guardar(List<VentaPendiente> lista) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave(), jsonEncode(lista.map((e) => e.toJson()).toList()));
  }

  /// Intenta enviar la venta. Sin conexión la deja en cola; si el servidor
  /// la rechaza (stock, permisos...) lanza el error para mostrarlo.
  static Future<ResultadoEnvio> enviar(Map<String, dynamic> cuerpo) async {
    try {
      final r = await ErpApi.crearVenta(_sinCamposLocales(cuerpo));
      return ResultadoEnvio(venta: r.venta, advertencias: r.advertencias);
    } on ErpException catch (e) {
      if (!e.sinConexion) rethrow;
      final lista = await pendientes();
      lista.add(
        VentaPendiente(
          ref: cuerpo['refCliente'] as String,
          cuerpo: cuerpo,
          creada: DateTime.now(),
        ),
      );
      await _guardar(lista);
      return const ResultadoEnvio(pendiente: true);
    }
  }

  // `totalEstimado` solo sirve para mostrar la venta pendiente en el teléfono.
  static Map<String, dynamic> _sinCamposLocales(Map<String, dynamic> cuerpo) =>
      Map<String, dynamic>.from(cuerpo)..remove('totalEstimado');

  /// Reenvía las ventas guardadas. Devuelve cuántas se enviaron.
  /// Se detiene si sigue sin haber conexión; las que el servidor rechaza
  /// quedan marcadas con su error para que el usuario decida.
  static Future<int> sincronizar() async {
    if (_sincronizando) return 0;
    _sincronizando = true;
    var enviadas = 0;
    try {
      final lista = await pendientes();
      final restantes = <VentaPendiente>[];

      for (var i = 0; i < lista.length; i++) {
        final v = lista[i];
        try {
          await ErpApi.crearVenta(_sinCamposLocales(v.cuerpo));
          enviadas++;
        } on ErpException catch (e) {
          if (e.sinConexion) {
            restantes.addAll(lista.sublist(i));
            break;
          }
          restantes.add(v.conError(e.mensaje));
        }
      }

      await _guardar(restantes);
    } finally {
      _sincronizando = false;
    }
    return enviadas;
  }

  static Future<void> descartar(String ref) async {
    final lista = await pendientes();
    lista.removeWhere((v) => v.ref == ref);
    await _guardar(lista);
  }
}
