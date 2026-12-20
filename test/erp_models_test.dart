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

    test('productos antiguos sin costo ni stock mínimo se leen con 0', () {
      final p = Producto.fromJson(base);
      expect(p.costo, 0);
      expect(p.stockMinimo, 0);
      expect(p.codigoBarras, '');
      expect(p.stockBajo, isFalse);
    });

    test('guarda y recupera costo, stock mínimo y código de barras', () {
      final p = Producto.fromJson({
        ...base,
        'costo': 6.5,
        'stockMinimo': 5,
        'codigoBarras': '7771234',
      });
      expect(p.costo, 6.5);
      expect(p.stockBajo, isTrue); // stock 5 <= mínimo 5
      final otra = Producto.fromJson(p.toJson());
      expect(otra.costo, 6.5);
      expect(otra.codigoBarras, '7771234');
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

    test('Empleado sin usuario es una invitación pendiente', () {
      final e = Empleado.fromJson({'id': 'e1', 'nombre': 'Ana', 'rol': 'cajero', 'codigoInvitacion': 'ABCD1234'});
      expect(e.pendiente, isTrue);
      expect(e.activo, isTrue);
    });
  });
}
