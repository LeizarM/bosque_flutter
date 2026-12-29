import 'dart:typed_data';

import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_resultado_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';

abstract class VentaPedidoRepository {
  /// Crea la oferta (`OF`) o la orden (`OV`) en SAP con todo el carrito.
  Future<VentaPedidoResultadoEntity> enviar({
    required int codEmpresa,
    required String tipoDoc,
    required String codCliente,
    required String obs,
    required List<VentaPedidoDetalleEntity> lineas,
  });

  /// Cambia una oferta ya enviada: [lineas] es la lista completa que debe quedar.
  Future<VentaPedidoResultadoEntity> modificar({
    required BigInt idPedido,
    required String obs,
    required List<VentaPedidoDetalleEntity> lineas,
  });

  /// El cliente dio el visto bueno: crea la orden desde la oferta.
  Future<VentaPedidoResultadoEntity> aprobar(BigInt idOferta);

  Future<VentaPedidoResultadoEntity> reenviar(BigInt idPedido);

  Future<Uint8List> pdfOferta(BigInt idPedido);

  /// Si el usuario puede pedir (ejecutivo comercial o administrador).
  Future<VentaPerfilEntity> perfil();

  /// Pedidos del usuario entre [desde] y [hasta] (ambos días incluidos).
  Future<List<VentaPedidoEntity>> listar({DateTime? desde, DateTime? hasta});

  Future<List<VentaPedidoDetalleEntity>> detalle(BigInt idPedido);

  /// Si la orden del pedido ya se facturó en SAP (consulta al Service Layer).
  Future<VentaFacturaEntity> factura(BigInt idPedido);

  Future<List<VentaAlmacenStockEntity>> almacenes({
    required int codEmpresa,
    required String codArticulo,
    required int codCiudad,
  });

  Future<List<VentaClienteEntity>> clientes(int codEmpresa);

  /// Catálogo local de PRODUCTIVA (sin precios ni stock); [buscar] filtra por código o descripción.
  Future<List<VentaArticuloEntity>> articulos({String buscar = ''});

  /// Ejecutivos comerciales: vínculos usuario-vendedor-ciudad.
  Future<List<VentaVinculoEntity>> vinculos();

  /// Vendedores de SAP que se pueden vincular.
  Future<List<VentaVinculoEntity>> vendedores();

  /// Alta ([idVU] nulo, con [codUsuario]) o cambio de vendedor y ciudad.
  Future<void> guardarVinculo({
    int? idVU,
    int? codUsuario,
    required int idVendedor,
    required int codCiudad,
  });

  Future<void> eliminarVinculo(int idVU);
}
