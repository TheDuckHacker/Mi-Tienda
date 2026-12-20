import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../../config/models/producto.dart';
import '../../config/theme.dart';
import '../../provides/auth_provider.dart';
import '../../provides/productos_provider.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';
import '../venta_outbox.dart';

/// Punto de venta de mostrador: busca o escanea productos, arma la venta y
/// cobra. Sin internet la venta se guarda en el teléfono y se envía sola.
class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _buscarCtrl = TextEditingController();
  final Map<String, int> _carrito = {};
  int _pendientes = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sincronizar();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sincronizar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _buscarCtrl.dispose();
    super.dispose();
  }

  Future<void> _sincronizar() async {
    try {
      final enviadas = await VentaOutbox.sincronizar();
      if (enviadas > 0 && mounted) {
        ref.invalidate(productosProvider);
        avisar(context, '$enviadas venta(s) pendientes enviadas ✔');
      }
    } catch (_) {
      // sigue sin conexión: se reintenta en el próximo ciclo
    }
    final lista = await VentaOutbox.pendientes();
    if (mounted) setState(() => _pendientes = lista.length);
  }

  void _agregar(Producto p) {
    setState(() => _carrito[p.id] = (_carrito[p.id] ?? 0) + 1);
  }

  void _quitar(Producto p) {
    setState(() {
      final n = (_carrito[p.id] ?? 0) - 1;
      if (n <= 0) {
        _carrito.remove(p.id);
      } else {
        _carrito[p.id] = n;
      }
    });
  }

  void _alBuscar(String texto, List<Producto> productos) {
    final codigo = texto.trim();
    if (codigo.isEmpty) return;
    // Un lector de códigos de barras escribe el código y pulsa Enter.
    final porCodigo = productos.where(
      (p) => p.codigoBarras.isNotEmpty && p.codigoBarras == codigo,
    );
    if (porCodigo.isNotEmpty) {
      _agregar(porCodigo.first);
      _buscarCtrl.clear();
      setState(() {});
    }
  }

  Future<void> _cobrar(List<Producto> productos) async {
    final lineas = [
      for (final p in productos)
        if ((_carrito[p.id] ?? 0) > 0) (producto: p, cantidad: _carrito[p.id]!),
    ];
    if (lineas.isEmpty) return;

    final resultado =
        await showModalBottomSheet<({ResultadoEnvio envio, double vuelto})>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _CobroSheet(lineas: lineas),
        );
    if (resultado == null || !mounted) return;

    setState(() => _carrito.clear());
    ref.invalidate(productosProvider);
    _sincronizar();

    final envio = resultado.envio;
    if (envio.pendiente) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.cloud_off_rounded, size: 40),
          title: const Text('Venta guardada sin conexión'),
          content: const Text(
            'No hay conexión con el servidor. La venta quedó guardada en este teléfono y se enviará sola cuando vuelva la señal.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return;
    }

    final venta = envio.venta!;
    final negocio = ref.read(authProvider)?.negocio?.nombre ?? 'Mi Tienda';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_rounded,
          size: 44,
          color: AppTheme.greenSuccess,
        ),
        title: Text('Venta #${venta.numero}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              bs(venta.total),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            if (resultado.vuelto > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Vuelto: ${bs(resultado.vuelto)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (envio.advertencias.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final a in envio.advertencias)
                Text(
                  '⚠ $a',
                  style: const TextStyle(fontSize: 12, color: AppTheme.darkRed),
                ),
            ],
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Share.share(reciboTexto(venta, negocio)),
            icon: const Icon(Icons.share_rounded),
            label: const Text('Compartir recibo'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Nueva venta'),
          ),
        ],
      ),
    );
  }

  Future<void> _verPendientes() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _PendientesDialog(alCambiar: _sincronizar),
    );
    _sincronizar();
  }

  @override
  Widget build(BuildContext context) {
    final productosAsync = ref.watch(productosProvider);
    final productos = productosAsync.value ?? const <Producto>[];

    final texto = _buscarCtrl.text.trim().toLowerCase();
    final filtrados = productos
        .where(
          (p) =>
              texto.isEmpty ||
              p.nombre.toLowerCase().contains(texto) ||
              p.codigoBarras == texto,
        )
        .toList();

    var total = 0.0;
    var unidades = 0;
    for (final p in productos) {
      final n = _carrito[p.id] ?? 0;
      total += p.precioPara(n) * n;
      unidades += n;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Punto de venta'),
        actions: [
          if (_pendientes > 0)
            IconButton(
              tooltip: '$_pendientes ventas por enviar',
              onPressed: _verPendientes,
              icon: Badge(
                label: Text('$_pendientes'),
                child: const Icon(Icons.cloud_upload_outlined),
              ),
            ),
          if (_carrito.isNotEmpty)
            IconButton(
              tooltip: 'Vaciar',
              onPressed: () => setState(_carrito.clear),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _buscarCtrl,
              onChanged: (_) => setState(() {}),
              onSubmitted: (v) => _alBuscar(v, productos),
              decoration: InputDecoration(
                hintText: 'Buscar producto o escanear código',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _buscarCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(_buscarCtrl.clear),
                      ),
              ),
            ),
          ),
          Expanded(
            child: productosAsync.isLoading && productos.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filtrados.isEmpty
                ? const Center(
                    child: Text(
                      'No hay productos',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: filtrados.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final p = filtrados[i];
                      final enCarrito = _carrito[p.id] ?? 0;
                      final agotado = p.stock <= 0;
                      return ListTile(
                        onTap: () => _agregar(p),
                        title: Text(
                          p.nombre,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${bs(p.precio)} / ${p.unidad}'
                          '${p.tienePrecioMayor ? ' · ${bs(p.precioMayor)} desde ${p.cantidadMayor}' : ''}'
                          ' · Stock: ${p.stock}${p.stockBajo ? '  ⚠ bajo' : ''}',
                          style: TextStyle(
                            color: agotado
                                ? AppTheme.darkRed
                                : AppTheme.textLight,
                            fontSize: 12,
                          ),
                        ),
                        trailing: enCarrito == 0
                            ? const Icon(Icons.add_circle_outline_rounded)
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                    ),
                                    onPressed: () => _quitar(p),
                                  ),
                                  Text(
                                    '$enCarrito',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.add_circle_rounded,
                                      color: AppTheme.primaryRed,
                                    ),
                                    onPressed: () => _agregar(p),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: unidades == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () => _cobrar(productos),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Cobrar ($unidades)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          bs(total),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

typedef _Linea = ({Producto producto, int cantidad});

/// Hoja de cobro: descuento, forma de pago, cliente y confirmación.
class _CobroSheet extends StatefulWidget {
  final List<_Linea> lineas;
  const _CobroSheet({required this.lineas});

  @override
  State<_CobroSheet> createState() => _CobroSheetState();
}

class _CobroSheetState extends State<_CobroSheet> {
  final _descuentoCtrl = TextEditingController();
  final _recibidoCtrl = TextEditingController();
  final _pagadoCtrl = TextEditingController();
  String _metodo = 'efectivo';
  List<Tercero>? _clientes;
  Tercero? _cliente;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _descuentoCtrl.dispose();
    _recibidoCtrl.dispose();
    _pagadoCtrl.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

  double get _subtotal => widget.lineas.fold(
    0.0,
    (s, l) => s + l.producto.precioPara(l.cantidad) * l.cantidad,
  );
  double get _descuento => _num(_descuentoCtrl).clamp(0, _subtotal).toDouble();
  double get _total => _subtotal - _descuento;
  double get _vuelto => _metodo == 'efectivo' && _num(_recibidoCtrl) > _total
      ? _num(_recibidoCtrl) - _total
      : 0;

  Future<void> _elegirMetodo(String m) async {
    setState(() {
      _metodo = m;
      _error = null;
    });
    if (m == 'credito' && _clientes == null) {
      try {
        final lista = await ErpApi.terceros('clientes');
        if (mounted) setState(() => _clientes = lista);
      } catch (e) {
        if (mounted) {
          setState(
            () => _error =
                'No se pudieron cargar los clientes: ${mensajeDeError(e)}',
          );
        }
      }
    }
  }

  Future<void> _confirmar() async {
    if (_metodo == 'credito' && _cliente == null) {
      setState(() => _error = 'Elige el cliente al que le fías.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });

    final cuerpo = <String, dynamic>{
      'refCliente': const Uuid().v4(),
      'metodoPago': _metodo,
      'descuento': _descuento,
      'items': [
        for (final l in widget.lineas)
          {'productoId': l.producto.id, 'cantidad': l.cantidad},
      ],
      'clienteId': ?_cliente?.id,
      if (_metodo == 'credito') 'montoPagado': _num(_pagadoCtrl),
      'totalEstimado': _total,
    };

    try {
      final envio = await VentaOutbox.enviar(cuerpo);
      if (mounted) Navigator.pop(context, (envio: envio, vuelto: _vuelto));
    } catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _error = mensajeDeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // El total y el botón de confirmar quedan fijos; solo el detalle se desliza.
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Expanded(
                    child: Text(
                      'Cobrar',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  Text(
                    bs(_total),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final l in widget.lineas)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${l.cantidad} × ${l.producto.nombre}${l.producto.esPorMayor(l.cantidad) ? ' (por mayor)' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              bs(
                                l.producto.precioPara(l.cantidad) * l.cantidad,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 20),
                    TextField(
                      controller: _descuentoCtrl,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Descuento (Bs)',
                        prefixIcon: Icon(Icons.percent_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final e in metodosVenta.entries)
                          ChoiceChip(
                            label: Text(e.value),
                            selected: _metodo == e.key,
                            onSelected: _enviando
                                ? null
                                : (_) => _elegirMetodo(e.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_metodo == 'efectivo') ...[
                      TextField(
                        controller: _recibidoCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Efectivo recibido (opcional)',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      if (_vuelto > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Vuelto: ${bs(_vuelto)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                    if (_metodo == 'credito') ...[
                      DropdownButtonFormField<Tercero>(
                        initialValue: _cliente,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Cliente',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        items: [
                          for (final c in _clientes ?? const <Tercero>[])
                            DropdownMenuItem(
                              value: c,
                              child: Text(
                                c.saldo > 0
                                    ? '${c.nombre} (debe ${bs(c.saldo)})'
                                    : c.nombre,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (c) => setState(() => _cliente = c),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pagadoCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Paga ahora (Bs)',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Quedará debiendo: ${bs((_total - _num(_pagadoCtrl)).clamp(0, _total))}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppTheme.darkRed),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _enviando ? null : _confirmar,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _enviando
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Confirmar venta',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ventas guardadas sin conexión: reintentar o descartar las rechazadas.
class _PendientesDialog extends StatefulWidget {
  final Future<void> Function() alCambiar;
  const _PendientesDialog({required this.alCambiar});

  @override
  State<_PendientesDialog> createState() => _PendientesDialogState();
}

class _PendientesDialogState extends State<_PendientesDialog> {
  late Future<List<VentaPendiente>> _futuro = VentaOutbox.pendientes();
  bool _enviando = false;

  Future<void> _reintentar() async {
    setState(() => _enviando = true);
    try {
      await VentaOutbox.sincronizar();
    } catch (_) {}
    await widget.alCambiar();
    if (mounted) {
      setState(() {
        _enviando = false;
        _futuro = VentaOutbox.pendientes();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ventas por enviar'),
      content: SizedBox(
        width: 360,
        child: FutureBuilder<List<VentaPendiente>>(
          future: _futuro,
          builder: (context, snap) {
            final lista = snap.data ?? const [];
            if (lista.isEmpty) return const Text('No hay ventas pendientes.');
            return ListView(
              shrinkWrap: true,
              children: [
                for (final v in lista)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${bs(v.totalEstimado)} · ${fechaHora(v.creada)}',
                    ),
                    subtitle: v.error == null
                        ? const Text('Esperando conexión…')
                        : Text(
                            'Rechazada: ${v.error}',
                            style: const TextStyle(
                              color: AppTheme.darkRed,
                              fontSize: 12,
                            ),
                          ),
                    trailing: v.error == null
                        ? null
                        : IconButton(
                            tooltip: 'Descartar',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await VentaOutbox.descartar(v.ref);
                              setState(
                                () => _futuro = VentaOutbox.pendientes(),
                              );
                              widget.alCambiar();
                            },
                          ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        ElevatedButton(
          onPressed: _enviando ? null : _reintentar,
          child: Text(_enviando ? 'Enviando…' : 'Reintentar'),
        ),
      ],
    );
  }
}
