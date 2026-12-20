import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/models/producto.dart';
import '../../config/theme.dart';
import '../../provides/productos_provider.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Compras a proveedores: historial y registro de nuevas compras.
/// Cada compra suma stock y recalcula el costo promedio del producto.
class ComprasScreen extends ConsumerStatefulWidget {
  const ComprasScreen({super.key});

  @override
  ConsumerState<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends ConsumerState<ComprasScreen> {
  late Future<List<CompraErp>> _futuro = _cargar();

  Future<List<CompraErp>> _cargar() => ErpApi.compras(
    desde: DateTime.now().subtract(const Duration(days: 60)),
    hasta: DateTime.now().add(const Duration(minutes: 5)),
  );

  void _recargar() => setState(() => _futuro = _cargar());

  Future<void> _nueva() async {
    final guardada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NuevaCompraScreen()),
    );
    if (guardada == true) {
      ref.invalidate(productosProvider);
      _recargar();
    }
  }

  void _detalle(CompraErp c) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.proveedorNombre.isEmpty ? 'Compra' : c.proveedorNombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(fechaHora(c.fecha), style: const TextStyle(color: AppTheme.textLight)),
              const Divider(height: 24),
              for (final i in c.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text('${i.cantidad} × ${i.nombre}')),
                      Text('${bs(i.costoUnitario)} c/u'),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Text('Total: ${bs(c.total)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Pago: ${nombreMetodo(c.metodoPago)} · Pagado ${bs(c.pagado)}'),
              if (c.saldo > 0) Text('Se le debe al proveedor: ${bs(c.saldo)}', style: const TextStyle(color: AppTheme.darkRed)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compras'),
        actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh_rounded))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nueva,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva compra'),
      ),
      body: VistaAsincrona<List<CompraErp>>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, lista) {
          if (lista.isEmpty) {
            return const Center(child: Text('Sin compras en los últimos 60 días', style: TextStyle(color: AppTheme.textLight)));
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 90),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = lista[i];
              return ListTile(
                onTap: () => _detalle(c),
                title: Text(c.proveedorNombre.isEmpty ? 'Compra sin proveedor' : c.proveedorNombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${fechaHora(c.fecha)} · ${c.items.length} producto(s) · ${nombreMetodo(c.metodoPago)}', style: const TextStyle(fontSize: 12)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(bs(c.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                    if (c.saldo > 0) Text('Debe ${bs(c.saldo)}', style: const TextStyle(color: AppTheme.darkRed, fontSize: 12)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LineaCompra {
  final Producto producto;
  int cantidad;
  double costo;
  String? vencimiento; // AAAA-MM-DD
  String? lote;
  _LineaCompra(this.producto, this.cantidad, this.costo, {this.vencimiento, this.lote});
}

class NuevaCompraScreen extends ConsumerStatefulWidget {
  const NuevaCompraScreen({super.key});

  @override
  ConsumerState<NuevaCompraScreen> createState() => _NuevaCompraScreenState();
}

class _NuevaCompraScreenState extends ConsumerState<NuevaCompraScreen> {
  final List<_LineaCompra> _lineas = [];
  final _pagadoCtrl = TextEditingController();
  final _notaCtrl = TextEditingController();
  List<Tercero> _proveedores = [];
  Tercero? _proveedor;
  String _metodo = 'efectivo';
  bool _guardando = false;
  Map<String, double> _costos = {};

  @override
  void initState() {
    super.initState();
    ErpApi.terceros('proveedores').then((l) {
      if (mounted) setState(() => _proveedores = l);
    }).catchError((_) {});
    // Costo actual de cada producto (privado), para sugerirlo al comprar.
    ErpApi.costos().then((c) {
      if (mounted) setState(() => _costos = c);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _pagadoCtrl.dispose();
    _notaCtrl.dispose();
    super.dispose();
  }

  double get _total => _lineas.fold(0.0, (s, l) => s + l.cantidad * l.costo);

  Future<void> _agregarProducto() async {
    final productos = ref.read(productosProvider).value ?? const <Producto>[];
    final elegido = await showModalBottomSheet<Producto>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _SelectorProducto(productos: productos, costos: _costos),
    );
    if (elegido == null || !mounted) return;
    if (_lineas.any((l) => l.producto.id == elegido.id)) {
      avisar(context, 'Ese producto ya está en la compra');
      return;
    }

    final cantCtrl = TextEditingController(text: '1');
    final costoCtrl = TextEditingController(text: (_costos[elegido.id] ?? 0) > 0 ? _costos[elegido.id].toString() : '');
    final loteCtrl = TextEditingController();
    DateTime? vence;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text(elegido.nombre),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cantCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cantidad comprada'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: costoCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Costo por unidad (Bs)'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final hoy = DateTime.now();
                final f = await showDatePicker(
                  context: ctx,
                  initialDate: vence ?? hoy.add(const Duration(days: 30)),
                  firstDate: DateTime(hoy.year, hoy.month, hoy.day),
                  lastDate: DateTime(hoy.year + 10),
                  helpText: 'Fecha de vencimiento',
                );
                if (f != null) setD(() => vence = f);
              },
              icon: const Icon(Icons.event_rounded),
              label: Text(vence == null ? 'Vencimiento (opcional)' : 'Vence: ${soloFecha(vence!)}'),
            ),
            if (vence != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: loteCtrl,
                decoration: const InputDecoration(labelText: 'Código de lote (opcional)'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Agregar')),
        ],
      )),
    );
    if (ok != true) return;
    final cant = int.tryParse(cantCtrl.text.trim());
    final costo = double.tryParse(costoCtrl.text.trim().replaceAll(',', '.'));
    if (cant == null || cant <= 0 || costo == null || costo < 0) {
      if (mounted) avisar(context, 'Revisa la cantidad y el costo', error: true);
      return;
    }
    String? venc;
    if (vence != null) {
      venc = '${vence!.year.toString().padLeft(4, '0')}-${vence!.month.toString().padLeft(2, '0')}-${vence!.day.toString().padLeft(2, '0')}';
    }
    setState(() => _lineas.add(_LineaCompra(elegido, cant, costo, vencimiento: venc, lote: loteCtrl.text.trim().isEmpty ? null : loteCtrl.text.trim())));
  }

  Future<void> _guardar() async {
    if (_lineas.isEmpty) {
      avisar(context, 'Agrega al menos un producto', error: true);
      return;
    }
    if (_metodo == 'credito' && _proveedor == null) {
      avisar(context, 'Elige el proveedor al que le debes', error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      await ErpApi.crearCompra({
        'proveedorId': ?_proveedor?.id,
        'metodoPago': _metodo,
        if (_metodo == 'credito') 'pagado': double.tryParse(_pagadoCtrl.text.trim().replaceAll(',', '.')) ?? 0,
        'nota': _notaCtrl.text.trim(),
        'items': [
          for (final l in _lineas) {
              'productoId': l.producto.id,
              'cantidad': l.cantidad,
              'costoUnitario': l.costo,
              'vencimiento': ?l.vencimiento,
              'lote': ?l.lote,
            },
        ],
      });
      if (mounted) {
        avisar(context, 'Compra registrada. Stock actualizado ✔');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        avisar(context, mensajeDeError(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva compra')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<Tercero>(
            initialValue: _proveedor,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Proveedor (opcional)', prefixIcon: Icon(Icons.local_shipping_outlined)),
            items: [for (final p in _proveedores) DropdownMenuItem(value: p, child: Text(p.nombre, overflow: TextOverflow.ellipsis))],
            onChanged: (p) => setState(() => _proveedor = p),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: Text('Productos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              TextButton.icon(onPressed: _agregarProducto, icon: const Icon(Icons.add_rounded), label: const Text('Agregar')),
            ],
          ),
          if (_lineas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('Aún no agregaste productos', style: TextStyle(color: AppTheme.textLight))),
            ),
          for (final l in _lineas)
            Card(
              child: ListTile(
                title: Text(l.producto.nombre),
                subtitle: Text('${l.cantidad} × ${bs(l.costo)}${l.vencimiento != null ? ' · vence ${l.vencimiento}' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(bs(l.cantidad * l.costo), style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _lineas.remove(l))),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final e in {'efectivo': 'Efectivo', 'transferencia': 'Transferencia', 'credito': 'A crédito'}.entries)
                ChoiceChip(label: Text(e.value), selected: _metodo == e.key, onSelected: (_) => setState(() => _metodo = e.key)),
            ],
          ),
          if (_metodo == 'credito') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _pagadoCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Pagas ahora (Bs)', prefixIcon: Icon(Icons.payments_outlined)),
            ),
          ],
          const SizedBox(height: 12),
          TextField(controller: _notaCtrl, decoration: const InputDecoration(labelText: 'Nota (opcional)', prefixIcon: Icon(Icons.notes_rounded))),
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _guardando ? null : _guardar,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _guardando
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('Registrar compra · ${bs(_total)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorProducto extends StatefulWidget {
  final List<Producto> productos;
  final Map<String, double> costos;
  const _SelectorProducto({required this.productos, required this.costos});

  @override
  State<_SelectorProducto> createState() => _SelectorProductoState();
}

class _SelectorProductoState extends State<_SelectorProducto> {
  String _texto = '';

  @override
  Widget build(BuildContext context) {
    final lista = widget.productos
        .where((p) => _texto.isEmpty || p.nombre.toLowerCase().contains(_texto) || p.codigoBarras == _texto)
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _texto = v.trim().toLowerCase()),
                decoration: const InputDecoration(hintText: 'Buscar producto', prefixIcon: Icon(Icons.search_rounded)),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: lista.length,
                itemBuilder: (context, i) => ListTile(
                  title: Text(lista[i].nombre),
                  subtitle: Text('Stock ${lista[i].stock} · Costo ${bs(widget.costos[lista[i].id] ?? 0)}'),
                  onTap: () => Navigator.pop(context, lista[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
