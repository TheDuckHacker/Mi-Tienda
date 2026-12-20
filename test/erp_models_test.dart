import 'package:flutter_test/flutter_test.dart';
import 'package:la_tienda_el_jichi/config/models/producto.dart';
import 'package:la_tienda_el_jichi/erp/erp_models.dart';

void main() {
  group('Producto', () {
    final base = {
      'id': 'p1',
      'nombre': 'Arroz',
      'descripcion': '',
      'precio': 10,
      'imagen': '',
      'categoria': 'Granos',
      'stock': 5,
      'unidad': 'kg',
    };

    test('productos antiguos sin stock mínimo se leen con 0', () {
      final p = Producto.fromJson(base);
      expect(p.stockMinimo, 0);
      expect(p.codigoBarras, '');
      expect(p.stockBajo, isFalse);
    });

    test('precio por mayor: aplica desde la cantidad indicada', () {
      final p = Producto.fromJson({...base, 'precioMayor': 8, 'cantidadMayor': 10});
      expect(p.tienePrecioMayor, isTrue);
      expect(p.precioPara(9), 10);
      expect(p.precioPara(10), 8);
      expect(p.esPorMayor(25), isTrue);
    });

    test('sin precio por mayor (o con datos incompletos) siempre cobra el normal', () {
      expect(Producto.fromJson(base).precioPara(1000), 10);
      final sinCantidad = Producto.fromJson({...base, 'precioMayor': 8, 'cantidadMayor': 0});
      expect(sinCantidad.tienePrecioMayor, isFalse);
      expect(sinCantidad.precioPara(1000), 10);
    });

    test('guarda y recupera stock mínimo y código de barras', () {
      final p = Producto.fromJson({
        ...base,
        'stockMinimo': 5,
        'codigoBarras': '7771234',
      });
      expect(p.stockBajo, isTrue); // stock 5 <= mínimo 5
      final otra = Producto.fromJson(p.toJson());
      expect(otra.stockMinimo, 5);
      expect(otra.codigoBarras, '7771234');
    });

    test('el costo nunca viaja en el producto público', () {
      // Aunque una fila antigua todavía lo traiga, se ignora al leerla y
      // no se vuelve a escribir.
      final p = Producto.fromJson({...base, 'costo': 6.5});
      expect(p.toJson().containsKey('costo'), isFalse);
    });
  });

  group('Modelos del ERP', () {
    test('VentaErp calcula la utilidad y reconoce anuladas', () {
      final v = VentaErp.fromJson({
        'id': 'v1',
        'numero': 3,
        'fecha': '2026-12-20T12:00:00.000Z',
        'items': [
          {'productoId': 'p1', 'nombre': 'Arroz', 'cantidad': 2, 'precio': 10, 'subtotal': 20},
        ],
        'subtotal': 20,
        'descuento': 0,
        'total': 20,
        'costoTotal': 13,
        'metodoPago': 'efectivo',
        'estado': 'anulada',
      });
      expect(v.utilidad, 7);
      expect(v.anulada, isTrue);
      expect(v.items.single.cantidad, 2);
    });

    test('Acceso indica qué módulos puede usar el rol', () {
      final a = Acceso.fromJson({
        'rol': 'cajero',
        'modulos': ['ventas', 'caja'],
        'negocio': {'nombre': 'Mi Tienda'},
      });
      expect(a.tiene('ventas'), isTrue);
      expect(a.tiene('equipo'), isFalse);
      expect(a.negocioNombre, 'Mi Tienda');
    });

    test('Lote: textos de vencimiento', () {
      LoteErp l(int dias) => LoteErp.fromJson({'id': 'l', 'productoId': 'p1', 'nombre': 'Leche', 'vencimiento': '2030-01-01', 'cantidad': 4, 'dias': dias});
      expect(l(-3).vencido, isTrue);
      expect(l(-3).textoDias, 'Venció hace 3 días');
      expect(l(-1).textoDias, 'Venció hace 1 día');
      expect(l(0).textoDias, 'Vence hoy');
      expect(l(1).textoDias, 'Vence mañana');
      expect(l(12).textoDias, 'Vence en 12 días');
      expect(l(12).producto, 'Leche');
    });

    test('Caja: título con sucursal y sin ella', () {
      CajaErp c(String nombre, String suc) => CajaErp.fromJson({'id': 'c1', 'nombre': nombre, 'sucursalNombre': suc, 'estado': 'abierta', 'fechaApertura': '2026-12-20T10:00:00Z'});
      expect(c('Caja Norte 1', 'Norte').titulo, 'Caja Norte 1 · Norte');
      expect(c('Caja de Ana', '').titulo, 'Caja de Ana');
      expect(c('', '').titulo, 'Caja');
      expect(c('', '').abierta, isTrue);
    });

    test('Sucursal: activa salvo que diga lo contrario', () {
      expect(Sucursal.fromJson({'id': 's1', 'nombre': 'Centro'}).activa, isTrue);
      expect(Sucursal.fromJson({'id': 's1', 'nombre': 'Centro', 'activa': false}).activa, isFalse);
    });

    test('Empleado sin usuario es una invitación pendiente', () {
      final e = Empleado.fromJson({'id': 'e1', 'nombre': 'Ana', 'rol': 'cajero', 'codigoInvitacion': 'ABCD1234'});
      expect(e.pendiente, isTrue);
      expect(e.activo, isTrue);
    });
  });
}
