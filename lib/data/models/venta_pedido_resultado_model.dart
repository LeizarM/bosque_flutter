import 'package:bosque_flutter/domain/entities/venta_pedido_resultado_entity.dart';

class VentaPedidoResultadoModel {
  final BigInt idPedido;
  final int docEntrySap;
  final int docNumSap;

  const VentaPedidoResultadoModel({
    required this.idPedido,
    required this.docEntrySap,
    required this.docNumSap,
  });

  factory VentaPedidoResultadoModel.fromJson(Map<String, dynamic> json) =>
      VentaPedidoResultadoModel(
        idPedido: BigInt.from(json['idPedido'] as num),
        docEntrySap: (json['docEntrySap'] as num).toInt(),
        docNumSap: (json['docNumSap'] as num).toInt(),
      );

  VentaPedidoResultadoEntity toEntity() => VentaPedidoResultadoEntity(
    idPedido: idPedido,
    docEntrySap: docEntrySap,
    docNumSap: docNumSap,
  );
}
