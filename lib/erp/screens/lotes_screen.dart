import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../erp_api.dart';
import '../erp_models.dart';
import '../erp_ui.dart';

/// Vencimientos: lotes con unidades, el que vence antes primero.
/// Los vencidos se pueden dar de baja (salen del stock y quedan en el kardex).
class LotesScreen extends StatefulWidget {
  const LotesScreen({super.key});

  @override
  State<LotesScreen> createState() => _LotesScreenState();
}

class _LotesScreenState extends State<LotesScreen> {
  late Future<List<LoteErp>> _futuro = ErpApi.lotes();

  void _recargar() => setState(() => _futuro = ErpApi.lotes());

  Future<void> _baja(LoteErp l) async {
    final ok = await confirmar(
      context,
      titulo: 'Dar de baja el lote',
      mensaje:
          'Se sacan ${l.cantidad} de ${l.producto} del stock. No se puede deshacer.',
      accion: 'Dar de baja',
    );
    if (!ok) return;
    try {
      final n = await ErpApi.darDeBajaLote(
        l.id,
        motivo: l.vencido ? 'Vencido' : 'Baja de lote',
      );
      if (mounted) avisar(context, '$n unidades dadas de baja');
      _recargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vencimientos')),
      body: VistaAsincrona<List<LoteErp>>(
        futuro: _futuro,
        alReintentar: _recargar,
        construir: (context, lotes) {
          if (lotes.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No hay lotes con vencimiento.\nAl comprar mercadería, elige la fecha de vencimiento y aparecerá aquí.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textLight),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _recargar(),
            child: ListaLotes(lotes: lotes, alDarDeBaja: _baja),
          );
        },
      ),
    );
  }
}

/// Lista de lotes (separada de la pantalla para poder verla sin servidor).
class ListaLotes extends StatelessWidget {
  final List<LoteErp> lotes;
  final void Function(LoteErp) alDarDeBaja;

  const ListaLotes({super.key, required this.lotes, required this.alDarDeBaja});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: lotes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final l = lotes[i];
        final urgente = l.dias <= 7;
        return Card(
          child: ListTile(
            title: Text(l.producto, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${l.cantidad} u.${l.codigo.isNotEmpty ? ' · lote ${l.codigo}' : ''}\n${l.textoDias} (${l.vencimiento})',
              style: TextStyle(color: urgente ? AppTheme.darkRed : AppTheme.textLight, fontSize: 12),
            ),
            isThreeLine: true,
            trailing: l.vencido ? TextButton(onPressed: () => alDarDeBaja(l), child: const Text('Dar de baja')) : null,
          ),
        );
      },
    );
  }
}
