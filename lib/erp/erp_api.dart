import 'package:appwrite/appwrite.dart';
import 'package:dio/dio.dart';
import '../config/models/pedido.dart';
import '../config/server_config.dart';
import '../infrastructure/services/appwrite_service.dart';
import '../infrastructure/services/negocio_contexto.dart';
import 'erp_models.dart';

/// Error al hablar con el servidor del ERP.
class ErpException implements Exception {
  final String mensaje;
  final int? status;

  /// No se pudo llegar al servidor (sin internet, caído o dormido).
  /// Una venta con este error puede guardarse y reenviarse más tarde.
  final bool sinConexion;

  const ErpException(this.mensaje, {this.status, this.sinConexion = false});

  /// El servidor respondió y rechazó la operación (no sirve reintentar igual).
  bool get rechazada => status != null && status! >= 400 && status! < 500;

  @override
  String toString() => mensaje;
}

/// Cliente de `/api/erp/*`. Cada llamada va firmada con la sesión de Appwrite
/// y con la tienda actual; el servidor decide el rol y valida todo.
class ErpApi {
  static final Dio _dio = Dio();

  static Future<Map<String, dynamic>> _llamar(
    String metodo,
    String ruta, {
    Map<String, dynamic>? query,
    Object? cuerpo,
    bool conNegocio = true,
  }) async {
    try {
      final token = await AppwriteService.jwtParaServidor();
      final response = await _dio.request(
        '${ServerConfig.baseUrl}/api/erp$ruta',
        data: cuerpo,
        queryParameters: query,
        options: Options(
          method: metodo,
          headers: {
            'Authorization': 'Bearer $token',
            if (conNegocio) 'X-Negocio-Id': NegocioContexto.idRequerido,
          },
          validateStatus: (s) => s != null && s < 600,
          // El plan gratuito de Render tarda ~50 s en despertar.
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      final data = response.data;
      final status = response.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      }

      final mensaje = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Error del servidor ($status)';
      // 5xx de proxy (502/503/504) suelen ser el servidor despertando.
      throw ErpException(
        mensaje,
        status: status,
        sinConexion: status == 502 || status == 503 || status == 504,
      );
    } on DioException catch (_) {
      throw const ErpException(
        'No se pudo conectar con el servidor. Revisa tu conexión.',
        sinConexion: true,
      );
    } on AppwriteException catch (e) {
      throw ErpException(
        e.code == 401
            ? 'Tu sesión expiró. Vuelve a iniciar sesión.'
            : 'No se pudo validar tu sesión: ${e.message}',
        status: e.code,
      );
    }
  }

  static List<T> _lista<T>(
    Map<String, dynamic> r,
    String clave,
    T Function(Map<String, dynamic>) desde,
  ) => (r[clave] as List? ?? const [])
      .map((e) => desde(Map<String, dynamic>.from(e as Map)))
      .toList();

  static String _iso(DateTime d) => d.toUtc().toIso8601String();

  // ---------------------------------------------------------------- Acceso

  static Future<Acceso> acceso() async =>
      Acceso.fromJson(await _llamar('GET', '/acceso'));

  /// Un empleado canjea el código que le dio el dueño.
  /// Devuelve el id de la tienda y su rol.
  static Future<({String negocioId, String rol})> canjearInvitacion(
    String codigo,
  ) async {
    final r = await _llamar(
      'POST',
      '/equipo/canjear',
      cuerpo: {'codigo': codigo},
      conNegocio: false,
    );
    return (negocioId: r['negocioId'].toString(), rol: r['rol'].toString());
  }

  // ---------------------------------------------------------------- Ventas

  static Future<({VentaErp venta, List<String> advertencias})> crearVenta(
    Map<String, dynamic> cuerpo,
  ) async {
    final r = await _llamar('POST', '/ventas', cuerpo: cuerpo);
    return (
      venta: VentaErp.fromJson(Map<String, dynamic>.from(r['venta'] as Map)),
      advertencias: List<String>.from(r['advertencias'] as List? ?? const []),
    );
  }

  static Future<List<VentaErp>> ventas({DateTime? desde, DateTime? hasta}) async {
    final r = await _llamar(
      'GET',
      '/ventas',
      query: {
        if (desde != null) 'desde': _iso(desde),
        if (hasta != null) 'hasta': _iso(hasta),
        'limit': 300,
      },
    );
    return _lista(r, 'ventas', VentaErp.fromJson);
  }

  static Future<void> anularVenta(String id, {String? motivo}) =>
      _llamar('POST', '/ventas/$id/anular', cuerpo: {'motivo': motivo});

  /// El dueño entrega un pedido online: descuenta stock y lo registra como venta.
  static Future<Pedido> completarPedido(
    String pedidoId, {
    bool pagoVerificado = false,
    String? observaciones,
  }) async {
    final r = await _llamar(
      'POST',
      '/pedidos/$pedidoId/completar',
      cuerpo: {'pagoVerificado': pagoVerificado, 'observaciones': observaciones},
    );
    return Pedido.fromJson(Map<String, dynamic>.from(r['pedido'] as Map));
  }

  // --------------------------------------------------------------- Compras

  static Future<CompraErp> crearCompra(Map<String, dynamic> cuerpo) async {
    final r = await _llamar('POST', '/compras', cuerpo: cuerpo);
    return CompraErp.fromJson(Map<String, dynamic>.from(r['compra'] as Map));
  }

  static Future<List<CompraErp>> compras({DateTime? desde, DateTime? hasta}) async {
    final r = await _llamar(
      'GET',
      '/compras',
      query: {
        if (desde != null) 'desde': _iso(desde),
        if (hasta != null) 'hasta': _iso(hasta),
      },
    );
    return _lista(r, 'compras', CompraErp.fromJson);
  }

  // ------------------------------------------------------------ Inventario

  static Future<int> ajustarStock(
    String productoId,
    int nuevoStock, {
    String? nota,
  }) async {
    final r = await _llamar(
      'POST',
      '/inventario/ajuste',
      cuerpo: {'productoId': productoId, 'nuevoStock': nuevoStock, 'nota': nota},
    );
    return (r['stock'] as num).toInt();
  }

  /// Costo de cada producto ({productoId: costo}). Es privado: solo lo ven
  /// los roles con acceso a inventario, nunca los clientes ni los cajeros.
  static Future<Map<String, double>> costos() async {
    final r = await _llamar('GET', '/inventario/costos');
    return {
      for (final e in (r['costos'] as Map? ?? const {}).entries)
        e.key.toString(): (e.value as num).toDouble(),
    };
  }

  static Future<void> fijarCosto(String productoId, double costo) =>
      _llamar('PUT', '/inventario/costo', cuerpo: {'productoId': productoId, 'costo': costo});

  /// Lotes con unidades y fecha de vencimiento (el que vence antes, primero).
  static Future<List<LoteErp>> lotes({String? productoId}) async {
    final r = await _llamar(
      'GET',
      '/inventario/lotes',
      query: {if (productoId != null) 'productoId': productoId},
    );
    return _lista(r, 'lotes', LoteErp.fromJson);
  }

  /// Saca del stock lo que queda de un lote (vencido o dañado). Devuelve las unidades.
  static Future<int> darDeBajaLote(String loteId, {String? motivo}) async {
    final r = await _llamar(
      'POST',
      '/inventario/lotes/$loteId/baja',
      cuerpo: {'motivo': motivo},
    );
    return (r['dadasDeBaja'] as num?)?.toInt() ?? 0;
  }

  static Future<List<MovimientoStock>> movimientos({String? productoId}) async {
    final r = await _llamar(
      'GET',
      '/inventario/movimientos',
      query: {if (productoId != null) 'productoId': productoId, 'limit': 100},
    );
    return _lista(r, 'movimientos', MovimientoStock.fromJson);
  }

  // ------------------------------------------- Clientes y proveedores
  // `ruta` es 'clientes' o 'proveedores'.

  static Future<List<Tercero>> terceros(String ruta) async =>
      _lista(await _llamar('GET', '/$ruta'), 'items', Tercero.fromJson);

  static Future<Tercero> crearTercero(
    String ruta, {
    required String nombre,
    String? telefono,
    String? direccion,
  }) async {
    final r = await _llamar(
      'POST',
      '/$ruta',
      cuerpo: {'nombre': nombre, 'telefono': telefono, 'direccion': direccion},
    );
    return Tercero.fromJson(Map<String, dynamic>.from(r['item'] as Map));
  }

  static Future<void> editarTercero(
    String ruta,
    String id, {
    required String nombre,
    String? telefono,
    String? direccion,
  }) => _llamar(
    'PATCH',
    '/$ruta/$id',
    cuerpo: {'nombre': nombre, 'telefono': telefono, 'direccion': direccion},
  );

  static Future<void> eliminarTercero(String ruta, String id) =>
      _llamar('DELETE', '/$ruta/$id');

  static Future<Tercero> pagarDeuda(
    String ruta,
    String id,
    double monto,
    String metodo,
  ) async {
    final r = await _llamar(
      'POST',
      '/$ruta/$id/pago',
      cuerpo: {'monto': monto, 'metodo': metodo},
    );
    return Tercero.fromJson(Map<String, dynamic>.from(r['item'] as Map));
  }

  static Future<List<PagoDeuda>> pagosDe(String ruta, String id) async =>
      _lista(await _llamar('GET', '/$ruta/$id/pagos'), 'pagos', PagoDeuda.fromJson);

  // ------------------------------------------------------------------ Caja

  static Future<({CajaErp? caja, ResumenCaja? resumen})> cajaActual() async {
    final r = await _llamar('GET', '/caja/actual');
    if (r['caja'] == null) return (caja: null, resumen: null);
    return (
      caja: CajaErp.fromJson(Map<String, dynamic>.from(r['caja'] as Map)),
      resumen: ResumenCaja.fromJson(Map<String, dynamic>.from(r['resumen'] as Map)),
    );
  }

  static Future<void> abrirCaja(double montoInicial, {String? sucursalId, String? nombre}) => _llamar(
    'POST',
    '/caja/abrir',
    cuerpo: {'montoInicial': montoInicial, 'sucursalId': ?sucursalId, 'nombre': ?nombre},
  );

  /// Cierra tu caja, o (dueño y gerente) la de otra persona con [cajaId].
  static Future<CajaErp> cerrarCaja(double montoContado, {String? cajaId}) async {
    final r = await _llamar('POST', '/caja/cerrar', cuerpo: {'montoContado': montoContado, 'cajaId': ?cajaId});
    return CajaErp.fromJson(Map<String, dynamic>.from(r['caja'] as Map));
  }

  /// Todas las cajas abiertas ahora (solo dueño y gerente).
  static Future<List<({CajaErp caja, ResumenCaja resumen})>> cajasAbiertas() async {
    final r = await _llamar('GET', '/caja/abiertas');
    return [
      for (final e in (r['cajas'] as List? ?? const []))
        (
          caja: CajaErp.fromJson(Map<String, dynamic>.from((e as Map)['caja'] as Map)),
          resumen: ResumenCaja.fromJson(Map<String, dynamic>.from(e['resumen'] as Map)),
        ),
    ];
  }

  // ------------------------------------------------------------ Sucursales

  static Future<List<Sucursal>> sucursales() async =>
      _lista(await _llamar('GET', '/sucursales'), 'sucursales', Sucursal.fromJson);

  static Future<void> crearSucursal(String nombre, String direccion) =>
      _llamar('POST', '/sucursales', cuerpo: {'nombre': nombre, 'direccion': direccion});

  static Future<void> editarSucursal(String id, {String? nombre, String? direccion, bool? activa}) => _llamar(
    'PATCH',
    '/sucursales/$id',
    cuerpo: {'nombre': ?nombre, 'direccion': ?direccion, 'activa': ?activa},
  );

  static Future<List<CajaErp>> historialCajas() async =>
      _lista(await _llamar('GET', '/caja/historial'), 'cajas', CajaErp.fromJson);

  // ---------------------------------------------------------------- Gastos

  static Future<List<GastoErp>> gastos({DateTime? desde, DateTime? hasta}) async {
    final r = await _llamar(
      'GET',
      '/gastos',
      query: {
        if (desde != null) 'desde': _iso(desde),
        if (hasta != null) 'hasta': _iso(hasta),
      },
    );
    return _lista(r, 'gastos', GastoErp.fromJson);
  }

  static Future<void> crearGasto({
    required String concepto,
    required double monto,
    String? categoria,
  }) => _llamar(
    'POST',
    '/gastos',
    cuerpo: {'concepto': concepto, 'monto': monto, 'categoria': categoria},
  );

  static Future<void> eliminarGasto(String id) => _llamar('DELETE', '/gastos/$id');

  // -------------------------------------------------------------- Reportes

  static Future<ResumenReporte> resumen(DateTime desde, DateTime hasta) async =>
      ResumenReporte.fromJson(
        await _llamar(
          'GET',
          '/reportes/resumen',
          query: {'desde': _iso(desde), 'hasta': _iso(hasta)},
        ),
      );

  // ---------------------------------------------------------------- Equipo

  static Future<List<Empleado>> empleados() async =>
      _lista(await _llamar('GET', '/equipo'), 'empleados', Empleado.fromJson);

  static Future<Empleado> invitarEmpleado(String nombre, String rol) async {
    final r = await _llamar('POST', '/equipo', cuerpo: {'nombre': nombre, 'rol': rol});
    return Empleado.fromJson(Map<String, dynamic>.from(r['empleado'] as Map));
  }

  static Future<void> editarEmpleado(String id, {String? rol, bool? activo}) =>
      _llamar('PATCH', '/equipo/$id', cuerpo: {'rol': ?rol, 'activo': ?activo});

  static Future<void> eliminarEmpleado(String id) => _llamar('DELETE', '/equipo/$id');

  static Future<List<Actividad>> actividad() async => _lista(
    await _llamar('GET', '/equipo/actividad/lista'),
    'actividad',
    Actividad.fromJson,
  );
}
