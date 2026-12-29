import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';

class VentaFacturaModel {
  final String estado;
  final List<VentaFacturaDoc> facturas;

  const VentaFacturaModel({required this.estado, required this.facturas});

  factory VentaFacturaModel.fromJson(Map<String, dynamic> json) =>
      VentaFacturaModel(
        estado: json['estado'] as String? ?? VentaFacturaEntity.sinFactura,
        facturas: [
          for (final f in (json['facturas'] as List? ?? const []))
            VentaFacturaDoc(
              docNum: ((f as Map)['docNum'] as num?)?.toInt(),
              nroFactura: f['nroFactura'] as String? ?? '',
              fecha: f['fecha'] as String? ?? '',
              conDocumento: f['conDocumento'] as bool? ?? false,
              urlDocumento: f['urlDocumento'] as String? ?? '',
            ),
        ],
      );

  VentaFacturaEntity toEntity() =>
      VentaFacturaEntity(estado: estado, facturas: facturas);
}
