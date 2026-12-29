import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/data/models/venta_pedido_detalle_model.dart';
import 'package:bosque_flutter/data/models/venta_pedido_model.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter_test/flutter_test.dart';

VentaPedidoDetalleEntity _linea(
  String cod, {
  int cant = 1,
  double precio = 10,
}) => VentaPedidoDetalleEntity(
  codArticulo: cod,
  codCiudad: 1,
  codAlmacenSap: '3',
  listaPrecio: 1,
  cantidad: cant,
  precio: precio,
);

void main() {
  group('carrito', () {
    test('cambiar de almacén conserva precio y topa la cantidad al stock', () {
      final c = CarritoVentaNotifier();
      c.agregar(5, _linea('A', cant: 8, precio: 100));
      c.cambiarAlmacen(
        'A',
        const VentaAlmacenStockEntity(
          codAlmacenSap: 'S7',
          almacen: 'Sucursal 07',
          disponible: 5,
          reservado: 0,
          disponibleNeto: 5,
        ),
      );
      final l = c.state.lineas.single;
      expect(
        (l.codAlmacenSap, l.almacen, l.cantidad, l.precio),
        ('S7', 'Sucursal 07', 5, 100),
      );
    });

    test('un artículo repetido reemplaza su línea', () {
      final c = CarritoVentaNotifier();
      c.agregar(5, _linea('A', cant: 1));
      c.agregar(5, _linea('A', cant: 4));
      expect(c.state.lineas.length, 1);
      expect(c.state.lineas.single.cantidad, 4);
    });

    test('rechaza otra empresa mientras hay líneas, y la acepta vacío', () {
      final c = CarritoVentaNotifier();
      c.agregar(5, _linea('A'));
      expect(c.agregar(1, _linea('B')), isFalse);
      expect(c.state.codEmpresa, 5);
      c.vaciar();
      expect(c.agregar(1, _linea('B')), isTrue);
    });

    test('cambiar y total', () {
      final c = CarritoVentaNotifier();
      c.agregar(5, _linea('A', cant: 2, precio: 100));
      c.cambiar('A', cantidad: 3, precio: 50);
      expect(c.state.total, 150);
      c.quitar('A');
      expect(c.state.vacio, isTrue);
    });
  });

  group('JSON', () {
    test('la orden no manda precio; la oferta sí', () {
      final m = VentaPedidoDetalleModel.fromEntity(_linea('A', precio: 99));
      expect(m.toJson(conPrecio: false).containsKey('precio'), isFalse);
      expect(m.toJson()['precio'], 99);
    });

    test('pedido de /listar', () {
      final p =
          VentaPedidoModel.fromJson({
            'idPedido': 18,
            'codEmpresa': 5,
            'tipoDoc': 'OF',
            'estado': 'ENV',
            'docNumSap': 261310002,
            'idPedidoOrden': null,
            'datoCliente': 'ABBASE',
            'total': 600.0,
          }).toEntity();
      expect(p.ofertaAbierta, isTrue);
      expect(p.docNumSap, 261310002);
    });
  });

  group('empresa manual (PRODUCTIVA)', () {
    test('lista 0 se muestra como Manual y la empresa 8 tiene nombre', () {
      expect(etiquetaLista(0), 'Manual');
      expect(nombreEmpresa(codEmpresaManual), 'PRODPAP');
      expect(colorEmpresa(8), isNot(colorEmpresa(5)));
    });
  });

  group('lista prorrateada', () {
    const escala = [
      PrecioLista(1, 254.84),
      PrecioLista(2, 258.85),
      PrecioLista(3, 262.86),
      PrecioLista(4, 266.88),
    ];

    test('precio exacto de una lista', () {
      expect(listaProrrateada(262.86, escala), 3);
      expect(etiquetaLista(3), 'L3');
    });

    test('entre dos listas se reparte en proporción', () {
      expect(listaProrrateada(264.87, escala), closeTo(3.5, 0.01));
      expect(etiquetaLista(3.5), 'L3.5');
      expect(etiquetaLista(3.25), 'L3.25');
    });

    test('fuera de la escala queda en la punta', () {
      expect(listaProrrateada(200, escala), 1);
      expect(listaProrrateada(300, escala), 4);
    });

    test('cambiar el precio de una línea recalcula su lista', () {
      final l = VentaPedidoDetalleEntity(
        codArticulo: 'A',
        codCiudad: 1,
        codAlmacenSap: '3',
        listaPrecio: 1,
        cantidad: 1,
        precio: 254.84,
        escala: escala,
      );
      expect(l.copyWith(precio: 258.85).listaPrecio, 2);
      expect(l.copyWith(cantidad: 5).listaPrecio, 1);
    });
  });
}
