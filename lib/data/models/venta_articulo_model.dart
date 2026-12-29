import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';

class VentaArticuloModel {
  final String codArticulo;
  final String datoArt;
  final String unidadMedida;

  const VentaArticuloModel({
    required this.codArticulo,
    required this.datoArt,
    required this.unidadMedida,
  });

  factory VentaArticuloModel.fromJson(Map<String, dynamic> json) =>
      VentaArticuloModel(
        codArticulo: (json['codArticulo'] as String).trim(),
        datoArt: json['datoArt'] as String? ?? '',
        unidadMedida: json['unidadMedida'] as String? ?? '',
      );

  VentaArticuloEntity toEntity() => VentaArticuloEntity(
    codArticulo: codArticulo,
    datoArt: datoArt,
    unidadMedida: unidadMedida,
  );
}
