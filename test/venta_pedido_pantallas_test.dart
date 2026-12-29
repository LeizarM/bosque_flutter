import 'dart:typed_data';

import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_resultado_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/domain/repositories/venta_pedido_repository.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/carrito_venta_screen.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/mis_pedidos_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Falso implements VentaPedidoRepository {
  @override
  Future<VentaPerfilEntity> perfil() async => const VentaPerfilEntity(
    puedePedir: true,
    admin: false,
    empresas: [1],
    codCiudad: 1,
    nomCiudad: 'La Paz',
  );

  @override
  Future<List<VentaPedidoEntity>> listar({
    DateTime? desde,
    DateTime? hasta,
  }) async => [
    VentaPedidoEntity(
      idPedido: BigInt.one,
      codEmpresa: 5,
      tipoDoc: 'OF',
      codCliente: 'AB00150',
      datoCliente: 'ABBASE',
      razonSocial: 'GUERRERO',
      estado: 'ENV',
      docNumSap: 261310002,
      cantLineas: 2,
      total: 920,
    ),
    VentaPedidoEntity(
      idPedido: BigInt.two,
      codEmpresa: 1,
      tipoDoc: 'OV',
      codCliente: 'AB00150',
      datoCliente: 'ABBASE',
      estado: 'ERR',
      mensajeSap: 'SAP respondió con error',
    ),
    VentaPedidoEntity(
      idPedido: BigInt.from(3),
      codEmpresa: 5,
      tipoDoc: 'OF',
      codCliente: 'AB00150',
      datoCliente: 'ABBASE',
      estado: 'ENV',
      idPedidoOrden: BigInt.from(4),
      docNumSap: 261310008,
      docNumOrden: 264710009,
    ),
    VentaPedidoEntity(
      idPedido: BigInt.from(4),
      codEmpresa: 5,
      tipoDoc: 'OV',
      codCliente: 'AB00150',
      datoCliente: 'ABBASE',
      estado: 'ENV',
      idPedidoBase: BigInt.from(3),
      docNumSap: 264710009,
      docNumBase: 261310008,
    ),
  ];

  @override
  Future<VentaFacturaEntity> factura(BigInt idPedido) async =>
      const VentaFacturaEntity(
        estado: VentaFacturaEntity.facturada,
        facturas: [
          VentaFacturaDoc(
            nroFactura: '1234',
            fecha: '2026-12-23',
            conDocumento: true,
            urlDocumento: 'https://sap.test/f/1234.pdf',
          ),
        ],
      );

  @override
  noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');

  @override
  Future<List<VentaClienteEntity>> clientes(int codEmpresa) async => [];

  @override
  Future<List<VentaArticuloEntity>> articulos({String buscar = ''}) async => [];
  @override
  Future<List<VentaAlmacenStockEntity>> almacenes({
    required int codEmpresa,
    required String codArticulo,
    required int codCiudad,
  }) async => [];
  @override
  Future<Uint8List> pdfOferta(BigInt idPedido) async => Uint8List(0);
  @override
  Future<List<VentaPedidoDetalleEntity>> detalle(BigInt idPedido) async =>
      const [
        VentaPedidoDetalleEntity(
          codArticulo: 'ABC1',
          codCiudad: 1,
          codAlmacenSap: '3',
          listaPrecio: 1,
          cantidad: 2,
          precio: 10,
          datoArt: 'ARTICULO DE PRUEBA',
        ),
      ];
  @override
  Future<VentaPedidoResultadoEntity> aprobar(BigInt idOferta) =>
      throw UnimplementedError();
}

Future<void> _montar(
  WidgetTester t,
  Widget pantalla,
  Size tam, {
  void Function(CarritoVentaNotifier)? carrito,
}) async {
  t.view.physicalSize = tam;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final contenedor = ProviderContainer(
    overrides: [ventaPedidoRepositoryProvider.overrideWithValue(_Falso())],
  );
  addTearDown(contenedor.dispose);
  if (carrito != null) carrito(contenedor.read(carritoVentaProvider.notifier));
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: contenedor,
      child: MaterialApp(home: pantalla),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  const anchos = [Size(390, 800), Size(800, 900), Size(1400, 900)];

  for (final tam in anchos) {
    testWidgets('pedido vacío a ${tam.width.toInt()} px', (t) async {
      await _montar(t, const CarritoVentaScreen(), tam);
      expect(find.text('Nuevo pedido'), findsOneWidget);
      expect(find.text('Tipo de documento'), findsOneWidget);
      expect(find.text('Elegir cliente'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('pedido con líneas a ${tam.width.toInt()} px', (t) async {
      await _montar(
        t,
        const CarritoVentaScreen(),
        tam,
        carrito: (c) {
          c.agregar(
            1,
            const VentaPedidoDetalleEntity(
              codArticulo: 'QOB055067087ASE',
              codCiudad: 1,
              codAlmacenSap: '3',
              listaPrecio: 1,
              cantidad: 3,
              precio: 200,
              datoArt: 'QUIMICO ORIGINAL BLANCO 055G 067X087CM 500HJS SINCERE',
              almacen: 'Almacen Achocalla',
              disponibleNeto: 2,
            ),
          );
        },
      );
      expect(find.text('QOB055067087ASE'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('mis pedidos a ${tam.width.toInt()} px', (t) async {
      await _montar(t, const MisPedidosScreen(), tam);
      if (tam.width >= 900) {
        // tabla: acciones como iconos con tooltip
        expect(find.byTooltip('Cliente aprobó: generar orden'), findsOneWidget);
        expect(find.byTooltip('Reenviar a SAP'), findsOneWidget);
        expect(find.text('Fecha'), findsOneWidget);
        expect(find.text('GUERRERO'), findsOneWidget);
        expect(find.text('Sin oferta'), findsOneWidget); // orden directa
        await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).first);
        await t.pumpAndSettle();
        expect(find.text('Descripción'), findsOneWidget);
        expect(find.text('Oferta 261310002'), findsOneWidget);
        expect(find.text('Factura'), findsOneWidget);
        // la orden va en la fila de su oferta, no en otra
        expect(find.text('264710009'), findsOneWidget);
        // la orden ya en SAP: se consulta si se facturó
        await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).at(1));
        await t.pumpAndSettle();
        expect(find.text('Factura 1234'), findsOneWidget);
        expect(find.text('Facturada · 23/12/2026'), findsOneWidget);
      } else {
        expect(find.text('Cliente aprobó'), findsOneWidget);
        expect(find.text('Reenviar a SAP'), findsOneWidget);
        expect(find.text('Ver artículos'), findsWidgets);
        await t.dragUntilVisible(
          find.textContaining('264710009'),
          find.byType(ListView),
          const Offset(0, -200),
        );
        expect(find.textContaining('264710009'), findsOneWidget);
        await t.dragUntilVisible(
          find.text('Ver artículos').first,
          find.byType(ListView),
          const Offset(0, 200),
        );
        await t.tap(find.text('Ver artículos').first);
        await t.pumpAndSettle();
        expect(find.text('Oferta 261310002'), findsOneWidget);
        expect(find.text('Factura'), findsOneWidget);
      }
      expect(find.textContaining('/'), findsWidgets); // rango de fechas
      expect(t.takeException(), isNull);
    });
  }
}
