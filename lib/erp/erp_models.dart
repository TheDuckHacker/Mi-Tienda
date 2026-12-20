// Modelos de los módulos del ERP. Todos se leen de las respuestas del
// servidor (`/api/erp/...`), que es quien calcula totales, saldos y estados.

double _n(dynamic v) => (v as num?)?.toDouble() ?? 0;
int _i(dynamic v) => (v as num?)?.toInt() ?? 0;
String _s(dynamic v) => v?.toString() ?? '';
DateTime _f(dynamic v) =>
    DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();
DateTime? _fOpt(dynamic v) =>
    v == null || v.toString().isEmpty ? null : DateTime.tryParse(v.toString())?.toLocal();

/// Rol del usuario en la tienda y módulos que puede ver.
class Acceso {
  final String rol;
  final List<String> modulos;
  final String negocioNombre;

  const Acceso({
    required this.rol,
    required this.modulos,
    required this.negocioNombre,
  });

  bool tiene(String modulo) => modulos.contains(modulo);

  factory Acceso.fromJson(Map<String, dynamic> j) => Acceso(
    rol: _s(j['rol']),
    modulos: List<String>.from(j['modulos'] as List? ?? const []),
    negocioNombre: _s((j['negocio'] as Map?)?['nombre']),
  );
}

/// Lote de un producto con fecha de vencimiento (cuánto queda de él).
class LoteErp {
  final String id;
  final String productoId;
  final String producto;
  final String codigo;
  final String vencimiento; // AAAA-MM-DD
  final int cantidad;

  /// Días que faltan para vencer (negativo = ya venció). Lo calcula el servidor.
  final int dias;

  const LoteErp({
    required this.id,
    required this.productoId,
    required this.producto,
    required this.codigo,
    required this.vencimiento,
    required this.cantidad,
    required this.dias,
  });

  bool get vencido => dias < 0;

  String get textoDias => dias < 0
      ? 'Venció hace ${-dias} ${dias == -1 ? 'día' : 'días'}'
      : dias == 0
      ? 'Vence hoy'
      : dias == 1
      ? 'Vence mañana'
      : 'Vence en $dias días';

  factory LoteErp.fromJson(Map<String, dynamic> j) => LoteErp(
    id: _s(j['id'] ?? j[r'$id']),
    productoId: _s(j['productoId']),
    producto: _s(j['productoNombre'] ?? j['nombre']),
    codigo: _s(j['codigo']),
    vencimiento: _s(j['vencimiento']),
    cantidad: _i(j['cantidad']),
    dias: _i(j['dias']),
  );
}

/// Cliente o proveedor (ambos tienen nombre, contacto y un saldo).
class Tercero {
  final String id;
  final String nombre;
  final String telefono;
  final String direccion;

  /// Cliente: lo que nos debe. Proveedor: lo que le debemos.
  final double saldo;

  const Tercero({
    required this.id,
    required this.nombre,
    required this.telefono,
    required this.direccion,
    required this.saldo,
  });

  factory Tercero.fromJson(Map<String, dynamic> j) => Tercero(
    id: _s(j['id']),
    nombre: _s(j['nombre']),
    telefono: _s(j['telefono']),
    direccion: _s(j['direccion']),
    saldo: _n(j['saldo']),
  );
}

class PagoDeuda {
  final String id;
  final double monto;
  final String metodo;
  final DateTime fecha;

  const PagoDeuda({
    required this.id,
    required this.monto,
    required this.metodo,
    required this.fecha,
  });

  factory PagoDeuda.fromJson(Map<String, dynamic> j) => PagoDeuda(
    id: _s(j['id']),
    monto: _n(j['monto']),
    metodo: _s(j['metodo']),
    fecha: _f(j['fecha']),
  );
}

class ItemVenta {
  final String productoId;
  final String nombre;
  final int cantidad;
  final double precio;
  final double subtotal;

  const ItemVenta({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.precio,
    required this.subtotal,
  });

  factory ItemVenta.fromJson(Map<String, dynamic> j) => ItemVenta(
    productoId: _s(j['productoId']),
    nombre: _s(j['nombre']),
    cantidad: _i(j['cantidad']),
    precio: _n(j['precio']),
    subtotal: _n(j['subtotal']),
  );
}

class VentaErp {
  final String id;
  final int numero;
  final DateTime fecha;
  final List<ItemVenta> items;
  final double subtotal;
  final double descuento;
  final double total;
  final double costoTotal;
  final String metodoPago;
  final String clienteNombre;
  final String vendedorNombre;
  final String estado;
  final double pagado;
  final double saldo;
  final String origen;

  const VentaErp({
    required this.id,
    required this.numero,
    required this.fecha,
    required this.items,
    required this.subtotal,
    required this.descuento,
    required this.total,
    required this.costoTotal,
    required this.metodoPago,
    required this.clienteNombre,
    required this.vendedorNombre,
    required this.estado,
    required this.pagado,
    required this.saldo,
    required this.origen,
  });

  bool get anulada => estado == 'anulada';
  double get utilidad => total - costoTotal;

  factory VentaErp.fromJson(Map<String, dynamic> j) => VentaErp(
    id: _s(j['id']),
    numero: _i(j['numero']),
    fecha: _f(j['fecha']),
    items: (j['items'] as List? ?? const [])
        .map((e) => ItemVenta.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    subtotal: _n(j['subtotal']),
    descuento: _n(j['descuento']),
    total: _n(j['total']),
    costoTotal: _n(j['costoTotal']),
    metodoPago: _s(j['metodoPago']),
    clienteNombre: _s(j['clienteNombre']),
    vendedorNombre: _s(j['vendedorNombre']),
    estado: _s(j['estado']),
    pagado: _n(j['pagado']),
    saldo: _n(j['saldo']),
    origen: _s(j['origen']),
  );
}

class ItemCompra {
  final String nombre;
  final int cantidad;
  final double costoUnitario;

  const ItemCompra({
    required this.nombre,
    required this.cantidad,
    required this.costoUnitario,
  });

  factory ItemCompra.fromJson(Map<String, dynamic> j) => ItemCompra(
    nombre: _s(j['nombre']),
    cantidad: _i(j['cantidad']),
    costoUnitario: _n(j['costoUnitario']),
  );
}

class CompraErp {
  final String id;
  final DateTime fecha;
  final String proveedorNombre;
  final List<ItemCompra> items;
  final double total;
  final double pagado;
  final double saldo;
  final String metodoPago;

  const CompraErp({
    required this.id,
    required this.fecha,
    required this.proveedorNombre,
    required this.items,
    required this.total,
    required this.pagado,
    required this.saldo,
    required this.metodoPago,
  });

  factory CompraErp.fromJson(Map<String, dynamic> j) => CompraErp(
    id: _s(j['id']),
    fecha: _f(j['fecha']),
    proveedorNombre: _s(j['proveedorNombre']),
    items: (j['items'] as List? ?? const [])
        .map((e) => ItemCompra.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    total: _n(j['total']),
    pagado: _n(j['pagado']),
    saldo: _n(j['saldo']),
    metodoPago: _s(j['metodoPago']),
  );
}

class MovimientoStock {
  final String id;
  final String productoNombre;
  final String tipo;
  final double cantidad;
  final double stockResultante;
  final DateTime fecha;
  final String nota;

  const MovimientoStock({
    required this.id,
    required this.productoNombre,
    required this.tipo,
    required this.cantidad,
    required this.stockResultante,
    required this.fecha,
    required this.nota,
  });

  factory MovimientoStock.fromJson(Map<String, dynamic> j) => MovimientoStock(
    id: _s(j['id']),
    productoNombre: _s(j['productoNombre']),
    tipo: _s(j['tipo']),
    cantidad: _n(j['cantidad']),
    stockResultante: _n(j['stockResultante']),
    fecha: _f(j['fecha']),
    nota: _s(j['nota']),
  );
}

class GastoErp {
  final String id;
  final DateTime fecha;
  final String concepto;
  final String categoria;
  final double monto;

  const GastoErp({
    required this.id,
    required this.fecha,
    required this.concepto,
    required this.categoria,
    required this.monto,
  });

  factory GastoErp.fromJson(Map<String, dynamic> j) => GastoErp(
    id: _s(j['id']),
    fecha: _f(j['fecha']),
    concepto: _s(j['concepto']),
    categoria: _s(j['categoria']),
    monto: _n(j['monto']),
  );
}

/// Sucursal del negocio (el inventario es uno solo para todas).
class Sucursal {
  final String id;
  final String nombre;
  final String direccion;
  final bool activa;

  const Sucursal({required this.id, required this.nombre, required this.direccion, required this.activa});

  factory Sucursal.fromJson(Map<String, dynamic> j) => Sucursal(
    id: _s(j['id']),
    nombre: _s(j['nombre']),
    direccion: _s(j['direccion']),
    activa: j['activa'] != false,
  );
}

class CajaErp {
  final String id;
  final String nombre;
  final String sucursalNombre;
  final String estado;
  final String abiertaPorNombre;
  final DateTime fechaApertura;
  final double montoInicial;
  final DateTime? fechaCierre;
  final double montoContado;
  final double montoEsperado;
  final double diferencia;

  const CajaErp({
    required this.id,
    required this.nombre,
    required this.sucursalNombre,
    required this.estado,
    required this.abiertaPorNombre,
    required this.fechaApertura,
    required this.montoInicial,
    required this.fechaCierre,
    required this.montoContado,
    required this.montoEsperado,
    required this.diferencia,
  });

  bool get abierta => estado == 'abierta';

  /// Nombre para mostrar: "Caja Norte 1 · Norte".
  String get titulo => sucursalNombre.isEmpty ? (nombre.isEmpty ? 'Caja' : nombre) : '${nombre.isEmpty ? 'Caja' : nombre} · $sucursalNombre';

  factory CajaErp.fromJson(Map<String, dynamic> j) => CajaErp(
    id: _s(j['id']),
    nombre: _s(j['nombre']),
    sucursalNombre: _s(j['sucursalNombre']),
    estado: _s(j['estado']),
    abiertaPorNombre: _s(j['abiertaPorNombre']),
    fechaApertura: _f(j['fechaApertura']),
    montoInicial: _n(j['montoInicial']),
    fechaCierre: _fOpt(j['fechaCierre']),
    montoContado: _n(j['montoContado']),
    montoEsperado: _n(j['montoEsperado']),
    diferencia: _n(j['diferencia']),
  );
}

class ResumenCaja {
  final double montoInicial;
  final double ventasEfectivo;
  final double ventasQr;
  final double ventasTarjeta;
  final double ventasCredito;
  final double cobrosDeudas;
  final double gastos;
  final double pagosProveedores;
  final double comprasEfectivo;
  final double esperadoEfectivo;

  const ResumenCaja({
    required this.montoInicial,
    required this.ventasEfectivo,
    required this.ventasQr,
    required this.ventasTarjeta,
    required this.ventasCredito,
    required this.cobrosDeudas,
    required this.gastos,
    required this.pagosProveedores,
    required this.comprasEfectivo,
    required this.esperadoEfectivo,
  });

  factory ResumenCaja.fromJson(Map<String, dynamic> j) => ResumenCaja(
    montoInicial: _n(j['montoInicial']),
    ventasEfectivo: _n(j['ventasEfectivo']),
    ventasQr: _n(j['ventasQr']),
    ventasTarjeta: _n(j['ventasTarjeta']),
    ventasCredito: _n(j['ventasCredito']),
    cobrosDeudas: _n(j['cobrosDeudas']),
    gastos: _n(j['gastos']),
    pagosProveedores: _n(j['pagosProveedores']),
    comprasEfectivo: _n(j['comprasEfectivo']),
    esperadoEfectivo: _n(j['esperadoEfectivo']),
  );
}

class Empleado {
  final String id;
  final String nombre;
  final String rol;
  final String email;
  final String codigoInvitacion;
  final String usuarioId;
  final bool activo;

  const Empleado({
    required this.id,
    required this.nombre,
    required this.rol,
    required this.email,
    required this.codigoInvitacion,
    required this.usuarioId,
    required this.activo,
  });

  /// Aún no canjeó su código de invitación.
  bool get pendiente => usuarioId.isEmpty;

  factory Empleado.fromJson(Map<String, dynamic> j) => Empleado(
    id: _s(j['id']),
    nombre: _s(j['nombre']),
    rol: _s(j['rol']),
    email: _s(j['email']),
    codigoInvitacion: _s(j['codigoInvitacion']),
    usuarioId: _s(j['usuarioId']),
    activo: j['activo'] != false,
  );
}

class Actividad {
  final String id;
  final String usuarioNombre;
  final String rol;
  final String accion;
  final String detalle;
  final DateTime fecha;

  const Actividad({
    required this.id,
    required this.usuarioNombre,
    required this.rol,
    required this.accion,
    required this.detalle,
    required this.fecha,
  });

  factory Actividad.fromJson(Map<String, dynamic> j) => Actividad(
    id: _s(j['id']),
    usuarioNombre: _s(j['usuarioNombre']),
    rol: _s(j['rol']),
    accion: _s(j['accion']),
    detalle: _s(j['detalle']),
    fecha: _f(j['fecha']),
  );
}

class ProductoVendido {
  final String nombre;
  final int cantidad;
  final double total;
  final double utilidad;

  const ProductoVendido({
    required this.nombre,
    required this.cantidad,
    required this.total,
    required this.utilidad,
  });

  factory ProductoVendido.fromJson(Map<String, dynamic> j) => ProductoVendido(
    nombre: _s(j['nombre']),
    cantidad: _i(j['cantidad']),
    total: _n(j['total']),
    utilidad: _n(j['utilidad']),
  );
}

class ResumenReporte {
  final int cantidadVentas;
  final int ventasAnuladas;
  final double totalVentas;
  final double ticketPromedio;
  final double descuentos;
  final Map<String, double> porMetodo;
  final List<MapEntry<String, double>> porDia;
  final List<MapEntry<String, double>> porVendedor;
  final List<MapEntry<String, double>> porSucursal;
  final double utilidadBruta;
  final double margenBruto;
  final double gastos;
  final double compras;
  final double utilidadNeta;
  final List<ProductoVendido> topProductos;
  final int productos;
  final double valorInventarioCosto;
  final double valorInventarioPrecio;
  final List<({String nombre, int stock, int minimo})> stockBajo;
  final List<LoteErp> porVencer;
  final double porCobrar;
  final double porPagar;

  const ResumenReporte({
    required this.cantidadVentas,
    required this.ventasAnuladas,
    required this.totalVentas,
    required this.ticketPromedio,
    required this.descuentos,
    required this.porMetodo,
    required this.porDia,
    required this.porVendedor,
    required this.porSucursal,
    required this.utilidadBruta,
    required this.margenBruto,
    required this.gastos,
    required this.compras,
    required this.utilidadNeta,
    required this.topProductos,
    required this.productos,
    required this.valorInventarioCosto,
    required this.valorInventarioPrecio,
    required this.stockBajo,
    required this.porVencer,
    required this.porCobrar,
    required this.porPagar,
  });

  factory ResumenReporte.fromJson(Map<String, dynamic> j) {
    final v = Map<String, dynamic>.from(j['ventas'] as Map);
    final inv = Map<String, dynamic>.from(j['inventario'] as Map);
    return ResumenReporte(
      cantidadVentas: _i(v['cantidad']),
      ventasAnuladas: _i(v['anuladas']),
      totalVentas: _n(v['total']),
      ticketPromedio: _n(v['ticketPromedio']),
      descuentos: _n(v['descuentos']),
      porMetodo: {
        for (final e in (v['porMetodo'] as Map? ?? const {}).entries)
          e.key.toString(): _n(e.value),
      },
      porDia: (v['porDia'] as List? ?? const [])
          .map((e) => MapEntry(_s((e as Map)['dia']), _n(e['total'])))
          .toList(),
      porVendedor: (v['porVendedor'] as List? ?? const [])
          .map((e) => MapEntry(_s((e as Map)['nombre']), _n(e['total'])))
          .toList(),
      porSucursal: (v['porSucursal'] as List? ?? const [])
          .map((e) => MapEntry(_s((e as Map)['nombre']), _n(e['total'])))
          .toList(),
      utilidadBruta: _n(j['utilidadBruta']),
      margenBruto: _n(j['margenBruto']),
      gastos: _n(j['gastos']),
      compras: _n(j['compras']),
      utilidadNeta: _n(j['utilidadNeta']),
      topProductos: (j['topProductos'] as List? ?? const [])
          .map((e) => ProductoVendido.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      productos: _i(inv['productos']),
      valorInventarioCosto: _n(inv['valorAlCosto']),
      valorInventarioPrecio: _n(inv['valorAlPrecio']),
      stockBajo: (inv['stockBajo'] as List? ?? const [])
          .map(
            (e) => (
              nombre: _s((e as Map)['nombre']),
              stock: _i(e['stock']),
              minimo: _i(e['stockMinimo']),
            ),
          )
          .toList(),
      porVencer: (j['porVencer'] as List? ?? const [])
          .map((e) => LoteErp.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      porCobrar: _n(j['porCobrar']),
      porPagar: _n(j['porPagar']),
    );
  }
}
