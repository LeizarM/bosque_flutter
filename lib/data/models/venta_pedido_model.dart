import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';

class VentaPedidoModel {
  final BigInt idPedido;
  final int codEmpresa;
  final String tipoDoc;
  final String codCliente;
  final String datoCliente;
  final String razonSocial;
  final String estado;
  final BigInt? idPedidoBase;
  final BigInt? idPedidoOrden;
  final int? docNumSap;
  final int? docNumBase;
  final int? docNumOrden;
  final String nombreSerie;
  final String? mensajeSap;
  final String obs;
  final int cantLineas;
  final double total;
  final String fecha;

  const VentaPedidoModel({
    required this.idPedido,
    required this.codEmpresa,
    required this.tipoDoc,
    required this.codCliente,
    required this.datoCliente,
    this.razonSocial = '',
    required this.estado,
    this.idPedidoBase,
    this.idPedidoOrden,
    this.docNumSap,
    this.docNumBase,
    this.docNumOrden,
    this.nombreSerie = '',
    this.mensajeSap,
    this.obs = '',
    this.cantLineas = 0,
    this.total = 0,
    this.fecha = '',
  });

  static BigInt? _big(dynamic v) => v == null ? null : BigInt.from(v as num);

  factory VentaPedidoModel.fromJson(Map<String, dynamic> json) =>
      VentaPedidoModel(
        idPedido: BigInt.from(json['idPedido'] as num),
        codEmpresa: (json['codEmpresa'] as num).toInt(),
        tipoDoc: json['tipoDoc'] as String,
        codCliente: json['codCliente'] as String? ?? '',
        datoCliente: json['datoCliente'] as String? ?? '',
        razonSocial: json['razonSocial'] as String? ?? '',
        estado: json['estado'] as String,
        idPedidoBase: _big(json['idPedidoBase']),
        idPedidoOrden: _big(json['idPedidoOrden']),
        docNumSap: (json['docNumSap'] as num?)?.toInt(),
        docNumBase: (json['docNumBase'] as num?)?.toInt(),
        docNumOrden: (json['docNumOrden'] as num?)?.toInt(),
        nombreSerie: json['nombreSerie'] as String? ?? '',
        mensajeSap: json['mensajeSap'] as String?,
        obs: json['obs'] as String? ?? '',
        cantLineas: (json['cantLineas'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0,
        fecha: json['audFechaTxt'] as String? ?? '',
      );

  VentaPedidoEntity toEntity() => VentaPedidoEntity(
    idPedido: idPedido,
    codEmpresa: codEmpresa,
    tipoDoc: tipoDoc,
    codCliente: codCliente,
    datoCliente: datoCliente,
    razonSocial: razonSocial,
    estado: estado,
    idPedidoBase: idPedidoBase,
    idPedidoOrden: idPedidoOrden,
    docNumSap: docNumSap,
    docNumBase: docNumBase,
    docNumOrden: docNumOrden,
    nombreSerie: nombreSerie,
    mensajeSap: mensajeSap,
    obs: obs,
    cantLineas: cantLineas,
    total: total,
    fecha: fecha,
  );
}
