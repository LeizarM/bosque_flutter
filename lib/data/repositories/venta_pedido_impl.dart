import 'dart:typed_data';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:bosque_flutter/data/models/venta_articulo_model.dart';
import 'package:bosque_flutter/data/models/venta_cliente_model.dart';
import 'package:bosque_flutter/data/models/venta_almacen_stock_model.dart';
import 'package:bosque_flutter/data/models/venta_factura_model.dart';
import 'package:bosque_flutter/data/models/venta_pedido_detalle_model.dart';
import 'package:bosque_flutter/data/models/venta_pedido_model.dart';
import 'package:bosque_flutter/data/models/venta_pedido_resultado_model.dart';
import 'package:bosque_flutter/data/models/venta_perfil_model.dart';
import 'package:bosque_flutter/data/models/venta_vinculo_model.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_resultado_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';
import 'package:bosque_flutter/domain/repositories/venta_pedido_repository.dart';

class VentaPedidoImpl extends BaseApiRepository
    implements VentaPedidoRepository {
  static List<Map<String, dynamic>> _lineas(
    List<VentaPedidoDetalleEntity> lineas, {
    required bool conPrecio,
  }) =>
      lineas
          .map(
            (l) => VentaPedidoDetalleModel.fromEntity(
              l,
            ).toJson(conPrecio: conPrecio),
          )
          .toList();

  Future<VentaPedidoResultadoEntity> _resultado(
    String endpoint,
    Map<String, dynamic> data,
    String error,
  ) async {
    final m = await postAndReturnObject<VentaPedidoResultadoModel>(
      endpoint: endpoint,
      data: data,
      fromJson: VentaPedidoResultadoModel.fromJson,
      errorMessage: error,
    );
    if (m == null) throw Exception(error);
    return m.toEntity();
  }

  @override
  Future<VentaPedidoResultadoEntity> enviar({
    required int codEmpresa,
    required String tipoDoc,
    required String codCliente,
    required String obs,
    required List<VentaPedidoDetalleEntity> lineas,
  }) => _resultado(AppConstants.ventaPedidoEnviar, {
    'codEmpresa': codEmpresa,
    'tipoDoc': tipoDoc,
    'codCliente': codCliente,
    'obs': obs,
    'lineas': _lineas(lineas, conPrecio: true),
  }, 'No se pudo enviar el pedido');

  @override
  Future<VentaPedidoResultadoEntity> modificar({
    required BigInt idPedido,
    required String obs,
    required List<VentaPedidoDetalleEntity> lineas,
  }) => _resultado(AppConstants.ventaPedidoModificar, {
    'idPedido': idPedido.toInt(),
    'obs': obs,
    'lineas': _lineas(lineas, conPrecio: true),
  }, 'No se pudo modificar la oferta');

  @override
  Future<VentaPedidoResultadoEntity> aprobar(BigInt idOferta) => _resultado(
    AppConstants.ventaPedidoAprobar,
    {'idPedido': idOferta.toInt()},
    'No se pudo generar la orden de venta',
  );

  @override
  Future<VentaPedidoResultadoEntity> reenviar(BigInt idPedido) => _resultado(
    AppConstants.ventaPedidoReenviar,
    {'idPedido': idPedido.toInt()},
    'No se pudo reenviar el pedido',
  );

  @override
  Future<Uint8List> pdfOferta(BigInt idPedido) => DioClient.descargarReportePdf(
    endpoint: AppConstants.ventaPedidoPdf,
    data: {'idPedido': idPedido.toInt()},
  );

  @override
  Future<VentaPerfilEntity> perfil() async {
    final m = await postAndReturnObject<VentaPerfilModel>(
      endpoint: AppConstants.ventaPedidoPerfil,
      data: const {},
      fromJson: VentaPerfilModel.fromJson,
      errorMessage: 'No se pudo consultar tu perfil de pedidos',
    );
    return m?.toEntity() ?? VentaPerfilEntity.ninguno;
  }

  @override
  Future<List<VentaPedidoEntity>> listar({
    DateTime? desde,
    DateTime? hasta,
  }) async {
    String dia(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final lista = await postAndReturnList<VentaPedidoModel>(
      endpoint: AppConstants.ventaPedidoListar,
      data: {
        if (desde != null) 'fechaDesde': dia(desde),
        if (hasta != null) 'fechaHasta': dia(hasta),
      },
      fromJson: VentaPedidoModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<VentaPedidoDetalleEntity>> detalle(BigInt idPedido) async {
    final lista = await postAndReturnList<VentaPedidoDetalleModel>(
      endpoint: AppConstants.ventaPedidoDetalle,
      data: {'idPedido': idPedido.toInt()},
      fromJson: VentaPedidoDetalleModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  @override
  Future<VentaFacturaEntity> factura(BigInt idPedido) async {
    final m = await postAndReturnObject<VentaFacturaModel>(
      endpoint: AppConstants.ventaPedidoFactura,
      data: {'idPedido': idPedido.toInt()},
      fromJson: VentaFacturaModel.fromJson,
      errorMessage: 'No se pudo consultar la factura',
    );
    if (m == null) throw Exception('No se pudo consultar la factura');
    return m.toEntity();
  }

  @override
  Future<List<VentaAlmacenStockEntity>> almacenes({
    required int codEmpresa,
    required String codArticulo,
    required int codCiudad,
  }) async {
    final lista = await postAndReturnList<VentaAlmacenStockModel>(
      endpoint: AppConstants.ventaPedidoAlmacenes,
      data: {
        'codEmpresa': codEmpresa,
        'codArticulo': codArticulo,
        'codCiudad': codCiudad,
      },
      fromJson: VentaAlmacenStockModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<VentaArticuloEntity>> articulos({String buscar = ''}) async {
    final lista = await postAndReturnList<VentaArticuloModel>(
      endpoint: AppConstants.ventaPedidoArticulos,
      data: {'codEmpresa': codEmpresaManual, 'buscar': buscar.trim()},
      fromJson: VentaArticuloModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<VentaClienteEntity>> clientes(int codEmpresa) async {
    final lista = await postAndReturnList<VentaClienteModel>(
      endpoint: AppConstants.ventaPedidoClientes,
      data: {'codEmpresa': codEmpresa},
      fromJson: VentaClienteModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  Future<List<VentaVinculoEntity>> _vinculos(String endpoint) async {
    final lista = await postAndReturnList<VentaVinculoModel>(
      endpoint: endpoint,
      data: const {},
      fromJson: VentaVinculoModel.fromJson,
    );
    return lista.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<VentaVinculoEntity>> vinculos() =>
      _vinculos(AppConstants.ventaVinculos);

  @override
  Future<List<VentaVinculoEntity>> vendedores() =>
      _vinculos(AppConstants.ventaVendedores);

  @override
  Future<void> guardarVinculo({
    int? idVU,
    int? codUsuario,
    required int idVendedor,
    required int codCiudad,
  }) async {
    await postAndReturnId(
      endpoint: AppConstants.ventaVinculoGuardar,
      data: {
        if (idVU != null) 'idVU': idVU,
        if (idVU == null) 'codUsuario': codUsuario,
        'idVendedor': idVendedor,
        'codCiudad': codCiudad,
      },
      errorMessage: 'No se pudo guardar el ejecutivo comercial',
    );
  }

  @override
  Future<void> eliminarVinculo(int idVU) async {
    await postAndReturnId(
      endpoint: AppConstants.ventaVinculoEliminar,
      data: {'idVU': idVU},
      errorMessage: 'No se pudo quitar el ejecutivo comercial',
    );
  }
}
