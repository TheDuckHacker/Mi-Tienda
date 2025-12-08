import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:share_plus/share_plus.dart';
import '../../../config/theme.dart';
import '../../../config/models/pedido.dart';
import '../../../infrestructure/services/appwrite_service.dart';
import '../../../infrestructure/services/appwrite_pedidos_service.dart';

class AdminEstadisticasScreen extends ConsumerStatefulWidget {
  const AdminEstadisticasScreen({super.key});

  @override
  ConsumerState<AdminEstadisticasScreen> createState() =>
      _AdminEstadisticasScreenState();
}

class _AdminEstadisticasScreenState
    extends ConsumerState<AdminEstadisticasScreen> {
  bool _appwriteInicializado = false;
  String _periodoSeleccionado = 'Día'; // Día, Semana, Mes

  @override
  void initState() {
    super.initState();
    _inicializarAppwrite();
    _inicializarLocale();
  }

  Future<void> _inicializarLocale() async {
    try {
      await initializeDateFormatting('es', null);
    } catch (e) {
      print('⚠️ Error inicializando locale: $e');
    }
  }

  Future<void> _inicializarAppwrite() async {
    try {
      await AppwriteService.initialize();
      if (mounted) {
        setState(() {
          _appwriteInicializado = true;
        });
      }
    } catch (e) {
      print('⚠️ Error inicializando Appwrite: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_appwriteInicializado) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Estadísticas',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 20,
              letterSpacing: -0.5,
              color: AppTheme.textDark,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Estadísticas',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: AppTheme.textDark,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor, width: 1),
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: AppTheme.textDark),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.file_download_rounded,
              color: AppTheme.textDark,
            ),
            onPressed: () => _exportarExtracto(context),
            tooltip: 'Exportar Extracto',
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.delete_sweep_rounded,
              color: AppTheme.textDark,
            ),
            tooltip: 'Eliminar registros',
            onSelected: (value) async {
              if (value == 'eliminar_todos_pedidos') {
                await _mostrarDialogoEliminarTodosLosPedidos(context);
              } else if (value == 'eliminar_pedidos_completados') {
                await _mostrarDialogoEliminarPedidosCompletados(context);
              } else if (value == 'eliminar_pedidos_cancelados') {
                await _mostrarDialogoEliminarPedidosCancelados(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'eliminar_todos_pedidos',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar todos los pedidos'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'eliminar_pedidos_completados',
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar pedidos completados'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'eliminar_pedidos_cancelados',
                child: Row(
                  children: [
                    Icon(Icons.cancel_outlined, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar pedidos cancelados'),
                  ],
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.filter_list_rounded,
              color: AppTheme.textDark,
            ),
            onSelected: (value) {
              setState(() {
                _periodoSeleccionado = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'Día',
                child: Row(
                  children: [
                    Icon(Icons.today_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Por Día'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'Semana',
                child: Row(
                  children: [
                    Icon(Icons.date_range_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Por Semana'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'Mes',
                child: Row(
                  children: [
                    Icon(Icons.calendar_month_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Por Mes'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: FutureBuilder<List<Pedido>>(
        future: AppwritePedidosService.obtenerPedidos(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.darkRed),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final pedidos = snapshot.data ?? [];
          final estadisticas = _calcularEstadisticas(
            pedidos,
            _periodoSeleccionado,
          );

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {});
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderColor, width: 1),
                    ),
                    child: Row(
                      children: ['Día', 'Semana', 'Mes'].map((periodo) {
                        final isSelected = _periodoSeleccionado == periodo;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _periodoSeleccionado = periodo;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? AppTheme.primaryGradient
                                    : null,
                                color: isSelected ? null : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  periodo,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.textDark,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Total Ventas',
                          'Bs. ${estadisticas['totalVentas']?.toStringAsFixed(2) ?? '0.00'}',
                          Icons.attach_money_rounded,
                          AppTheme.primaryRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Pedidos',
                          '${estadisticas['totalPedidos'] ?? 0}',
                          Icons.shopping_bag_rounded,
                          Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Completados',
                          '${estadisticas['completados'] ?? 0}',
                          Icons.check_circle_rounded,
                          AppTheme.greenSuccess,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Reservados',
                          '${estadisticas['reservados'] ?? 0}',
                          Icons.access_time_rounded,
                          AppTheme.primaryYellow,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Cancelados',
                          '${estadisticas['cancelados'] ?? 0}',
                          Icons.cancel_rounded,
                          AppTheme.darkRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Promedio',
                          'Bs. ${estadisticas['promedioVenta']?.toStringAsFixed(2) ?? '0.00'}',
                          Icons.trending_up_rounded,
                          Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _buildVentasPorPeriodo(
                    estadisticas['ventasPorPeriodo'] as Map<String, double>? ??
                        {},
                    _periodoSeleccionado,
                  ),
                  const SizedBox(height: 24),

                  _buildMetodosPago(
                    estadisticas['metodosPago'] as Map<String, int>? ?? {},
                  ),
                  const SizedBox(height: 24),

                  _buildVentasPorMetodoPago(
                    estadisticas['ventasPorMetodoPago']
                            as Map<String, double>? ??
                        {},
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Map<String, dynamic> _calcularEstadisticas(
    List<Pedido> pedidos,
    String periodo,
  ) {
    double totalVentas = 0;
    double ventasCompletadas = 0;
    int completados = 0;
    int reservados = 0;
    int cancelados = 0;
    Map<String, double> ventasPorPeriodo = {};
    Map<String, int> metodosPago = {'efectivo': 0, 'qr': 0};
    Map<String, double> ventasPorMetodoPago = {'efectivo': 0.0, 'qr': 0.0};

    final ahora = DateTime.now();
    List<String> periodos = [];

    if (periodo == 'Día') {
      periodos = List.generate(7, (i) {
        final fecha = ahora.subtract(Duration(days: i));
        return DateFormat('dd/MM').format(fecha);
      });
    } else if (periodo == 'Semana') {
      periodos = List.generate(4, (i) {
        final fecha = ahora.subtract(Duration(days: i * 7));
        final inicioSemana = fecha.subtract(Duration(days: fecha.weekday - 1));
        return 'Sem ${DateFormat('dd/MM').format(inicioSemana)}';
      });
    } else if (periodo == 'Mes') {
      periodos = List.generate(6, (i) {
        final fecha = DateTime(ahora.year, ahora.month - i, 1);
        try {
          return DateFormat('MMM yyyy', 'es').format(fecha);
        } catch (e) {
          final meses = [
            'Ene',
            'Feb',
            'Mar',
            'Abr',
            'May',
            'Jun',
            'Jul',
            'Ago',
            'Sep',
            'Oct',
            'Nov',
            'Dic',
          ];
          return '${meses[fecha.month - 1]} ${fecha.year}';
        }
      });
    }

    for (var p in periodos) {
      ventasPorPeriodo[p] = 0.0;
    }

    for (var pedido in pedidos) {
      final total = pedido.total;
      final estado = pedido.estado;
      final metodoPago = pedido.metodoPago;

      if (estado == EstadoPedido.completado) {
        totalVentas += total;
        ventasCompletadas += total;
        completados++;
      } else if (estado == EstadoPedido.reservado) {
        reservados++;
      } else if (estado == EstadoPedido.cancelado) {
        cancelados++;
      }

      if (metodoPago == MetodoPago.efectivo) {
        metodosPago['efectivo'] = (metodosPago['efectivo'] ?? 0) + 1;
        if (estado == EstadoPedido.completado) {
          ventasPorMetodoPago['efectivo'] =
              (ventasPorMetodoPago['efectivo'] ?? 0) + total;
        }
      } else if (metodoPago == MetodoPago.qr) {
        metodosPago['qr'] = (metodosPago['qr'] ?? 0) + 1;
        if (estado == EstadoPedido.completado) {
          ventasPorMetodoPago['qr'] = (ventasPorMetodoPago['qr'] ?? 0) + total;
        }
      }

      try {
        final fecha = pedido.fechaCreacion;
        String periodoKey = '';
        if (periodo == 'Día') {
          periodoKey = DateFormat('dd/MM').format(fecha);
        } else if (periodo == 'Semana') {
          final inicioSemana = fecha.subtract(
            Duration(days: fecha.weekday - 1),
          );
          periodoKey = 'Sem ${DateFormat('dd/MM').format(inicioSemana)}';
        } else if (periodo == 'Mes') {
          try {
            periodoKey = DateFormat('MMM yyyy', 'es').format(fecha);
          } catch (e) {
            final meses = [
              'Ene',
              'Feb',
              'Mar',
              'Abr',
              'May',
              'Jun',
              'Jul',
              'Ago',
              'Sep',
              'Oct',
              'Nov',
              'Dic',
            ];
            periodoKey = '${meses[fecha.month - 1]} ${fecha.year}';
          }
        }

        if (ventasPorPeriodo.containsKey(periodoKey) &&
            estado == EstadoPedido.completado) {
          ventasPorPeriodo[periodoKey] =
              (ventasPorPeriodo[periodoKey] ?? 0) + total;
        }
      } catch (e) {
        print('Error parseando fecha: $e');
      }
    }

    final promedioVenta = completados > 0
        ? ventasCompletadas / completados
        : 0.0;

    return {
      'totalVentas': totalVentas,
      'totalPedidos': pedidos.length,
      'completados': completados,
      'reservados': reservados,
      'cancelados': cancelados,
      'ventasPorPeriodo': ventasPorPeriodo,
      'metodosPago': metodosPago,
      'ventasPorMetodoPago': ventasPorMetodoPago,
      'promedioVenta': promedioVenta,
    };
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVentasPorPeriodo(
    Map<String, double> ventasPorPeriodo,
    String periodo,
  ) {
    final valores = ventasPorPeriodo.values.toList();
    final maxVenta = valores.isEmpty
        ? 1.0
        : valores.reduce((a, b) => a > b ? a : b);

    String titulo = 'Ventas por Día';
    if (periodo == 'Semana') {
      titulo = 'Ventas por Semana';
    } else if (periodo == 'Mes') {
      titulo = 'Ventas por Mes';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 20),
          ventasPorPeriodo.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No hay ventas en este período',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: ventasPorPeriodo.entries.toList().reversed.map((
                    entry,
                  ) {
                    final altura = maxVenta > 0
                        ? (entry.value / maxVenta) * 150
                        : 0.0;
                    return Flexible(
                      child: Column(
                        children: [
                          Container(
                            width: periodo == 'Mes' ? 50 : 40,
                            height: altura,
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry.key,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textLight,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Bs. ${entry.value.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ],
      ),
    );
  }

  Widget _buildVentasPorMetodoPago(Map<String, double> ventasPorMetodoPago) {
    final total =
        (ventasPorMetodoPago['efectivo'] ?? 0) +
        (ventasPorMetodoPago['qr'] ?? 0);
    final efectivoPorcentaje = total > 0
        ? (ventasPorMetodoPago['efectivo'] ?? 0) / total
        : 0.0;
    final qrPorcentaje = total > 0
        ? (ventasPorMetodoPago['qr'] ?? 0) / total
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ventas por Método de Pago',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 20),
          _buildVentaMetodoPagoRow(
            'Efectivo',
            ventasPorMetodoPago['efectivo'] ?? 0,
            efectivoPorcentaje,
            AppTheme.primaryYellow,
          ),
          const SizedBox(height: 12),
          _buildVentaMetodoPagoRow(
            'QR',
            ventasPorMetodoPago['qr'] ?? 0,
            qrPorcentaje,
            AppTheme.primaryRed,
          ),
        ],
      ),
    );
  }

  Widget _buildVentaMetodoPagoRow(
    String metodo,
    double monto,
    double porcentaje,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              metodo,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Bs. ${monto.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  '${(porcentaje * 100).toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: porcentaje,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildMetodosPago(Map<String, int> metodosPago) {
    final total = (metodosPago['efectivo'] ?? 0) + (metodosPago['qr'] ?? 0);
    final efectivoPorcentaje = total > 0
        ? (metodosPago['efectivo'] ?? 0) / total
        : 0.0;
    final qrPorcentaje = total > 0 ? (metodosPago['qr'] ?? 0) / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Métodos de Pago',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 20),
          _buildMetodoPagoRow(
            'Efectivo',
            metodosPago['efectivo'] ?? 0,
            efectivoPorcentaje,
            AppTheme.primaryYellow,
          ),
          const SizedBox(height: 12),
          _buildMetodoPagoRow(
            'QR',
            metodosPago['qr'] ?? 0,
            qrPorcentaje,
            AppTheme.primaryRed,
          ),
        ],
      ),
    );
  }

  Widget _buildMetodoPagoRow(
    String metodo,
    int cantidad,
    double porcentaje,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              metodo,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
            Text(
              '$cantidad (${(porcentaje * 100).toStringAsFixed(1)}%)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: porcentaje,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Future<void> _exportarExtracto(BuildContext context) async {
    try {
      final pedidos = await AppwritePedidosService.obtenerPedidos();
      final estadisticas = _calcularEstadisticas(pedidos, _periodoSeleccionado);
      final fecha = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

      final extracto = StringBuffer();
      extracto.writeln('═══════════════════════════════════════');
      extracto.writeln('     EXTRACTO DE ESTADÍSTICAS');
      extracto.writeln('     Mi Tienda - La Tienda El Jichi');
      extracto.writeln('═══════════════════════════════════════');
      extracto.writeln('');
      extracto.writeln('Fecha de Generación: $fecha');
      extracto.writeln('Período: $_periodoSeleccionado');
      extracto.writeln('');
      extracto.writeln('───────────────────────────────────────');
      extracto.writeln('RESUMEN GENERAL');
      extracto.writeln('───────────────────────────────────────');
      extracto.writeln(
        'Total de Ventas: Bs. ${estadisticas['totalVentas']?.toStringAsFixed(2) ?? '0.00'}',
      );
      extracto.writeln(
        'Total de Pedidos: ${estadisticas['totalPedidos'] ?? 0}',
      );
      extracto.writeln(
        'Pedidos Completados: ${estadisticas['completados'] ?? 0}',
      );
      extracto.writeln(
        'Pedidos Reservados: ${estadisticas['reservados'] ?? 0}',
      );
      extracto.writeln(
        'Pedidos Cancelados: ${estadisticas['cancelados'] ?? 0}',
      );
      extracto.writeln(
        'Promedio por Venta: Bs. ${estadisticas['promedioVenta']?.toStringAsFixed(2) ?? '0.00'}',
      );
      extracto.writeln('');
      extracto.writeln('───────────────────────────────────────');
      extracto.writeln('VENTAS POR MÉTODO DE PAGO');
      extracto.writeln('───────────────────────────────────────');
      final ventasPorMetodo =
          estadisticas['ventasPorMetodoPago'] as Map<String, double>? ?? {};
      extracto.writeln(
        'Efectivo: Bs. ${ventasPorMetodo['efectivo']?.toStringAsFixed(2) ?? '0.00'}',
      );
      extracto.writeln(
        'QR: Bs. ${ventasPorMetodo['qr']?.toStringAsFixed(2) ?? '0.00'}',
      );
      extracto.writeln('');
      extracto.writeln('───────────────────────────────────────');
      extracto.writeln('VENTAS POR PERÍODO');
      extracto.writeln('───────────────────────────────────────');
      final ventasPorPeriodo =
          estadisticas['ventasPorPeriodo'] as Map<String, double>? ?? {};
      double totalPeriodo = 0.0;
      ventasPorPeriodo.forEach((periodo, monto) {
        extracto.writeln('$periodo: Bs. ${monto.toStringAsFixed(2)}');
        totalPeriodo += monto;
      });
      extracto.writeln('');
      extracto.writeln(
        'TOTAL DEL PERÍODO: Bs. ${totalPeriodo.toStringAsFixed(2)}',
      );
      extracto.writeln('');

      final estadisticasDia = _calcularEstadisticas(pedidos, 'Día');
      final estadisticasSemana = _calcularEstadisticas(pedidos, 'Semana');
      final estadisticasMes = _calcularEstadisticas(pedidos, 'Mes');

      final ventasPorDia =
          estadisticasDia['ventasPorPeriodo'] as Map<String, double>? ?? {};
      final ventasPorSemana =
          estadisticasSemana['ventasPorPeriodo'] as Map<String, double>? ?? {};
      final ventasPorMes =
          estadisticasMes['ventasPorPeriodo'] as Map<String, double>? ?? {};

      double totalDia = ventasPorDia.values.fold(
        0.0,
        (sum, monto) => sum + monto,
      );
      double totalSemana = ventasPorSemana.values.fold(
        0.0,
        (sum, monto) => sum + monto,
      );
      double totalMes = ventasPorMes.values.fold(
        0.0,
        (sum, monto) => sum + monto,
      );

      extracto.writeln('───────────────────────────────────────');
      extracto.writeln('TOTALES POR PERÍODO');
      extracto.writeln('───────────────────────────────────────');
      extracto.writeln('Total por Día: Bs. ${totalDia.toStringAsFixed(2)}');
      extracto.writeln(
        'Total por Semana: Bs. ${totalSemana.toStringAsFixed(2)}',
      );
      extracto.writeln('Total por Mes: Bs. ${totalMes.toStringAsFixed(2)}');
      extracto.writeln('');
      extracto.writeln('═══════════════════════════════════════');

      await Share.share(
        extracto.toString(),
        subject: 'Extracto de Estadísticas - $fecha',
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Extracto exportado correctamente'),
            backgroundColor: AppTheme.greenSuccess,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar extracto: $e'),
            backgroundColor: AppTheme.darkRed,
          ),
        );
      }
    }
  }

  Future<void> _mostrarDialogoEliminarTodosLosPedidos(
    BuildContext context,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar todos los pedidos?'),
        content: const Text(
          'Esta acción eliminará TODOS los pedidos (reservados, completados y cancelados). Esto reiniciará todas las estadísticas. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar todos'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwritePedidosService.eliminarTodosLosPedidos();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Todos los pedidos han sido eliminados'),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          setState(() {});
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar pedidos: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }

  Future<void> _mostrarDialogoEliminarPedidosCompletados(
    BuildContext context,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar pedidos completados?'),
        content: const Text(
          'Esta acción eliminará todos los pedidos completados. Esto afectará las estadísticas de ventas. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwritePedidosService.eliminarPedidosPorEstado(
          EstadoPedido.completado,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pedidos completados eliminados'),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          setState(() {});
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar pedidos: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }

  Future<void> _mostrarDialogoEliminarPedidosCancelados(
    BuildContext context,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar pedidos cancelados?'),
        content: const Text(
          'Esta acción eliminará todos los pedidos cancelados. Esta acción no se puede deshacer. ¿Estás seguro?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.darkRed,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      try {
        await AppwritePedidosService.eliminarPedidosPorEstado(
          EstadoPedido.cancelado,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pedidos cancelados eliminados'),
              backgroundColor: AppTheme.greenSuccess,
            ),
          );
          setState(() {});
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar pedidos: $e'),
              backgroundColor: AppTheme.darkRed,
            ),
          );
        }
      }
    }
  }
}
