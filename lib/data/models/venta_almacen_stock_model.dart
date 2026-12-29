import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';

class VentaAlmacenStockModel {
  final String codAlmacenSap;
  final String almacen;
  final int disponible;
  final int reservado;
  final int disponibleNeto;

  const VentaAlmacenStockModel({
    required this.codAlmacenSap,
    required this.almacen,
    required this.disponible,
    required this.reservado,
    required this.disponibleNeto,
  });

  factory VentaAlmacenStockModel.fromJson(Map<String, dynamic> json) =>
      VentaAlmacenStockModel(
        codAlmacenSap: json['codAlmacenSap'].toString(),
        almacen: json['almacen'] as String? ?? '',
        disponible: (json['disponible'] as num?)?.toInt() ?? 0,
        reservado: (json['reservado'] as num?)?.toInt() ?? 0,
        disponibleNeto: (json['disponibleNeto'] as num?)?.toInt() ?? 0,
      );

  VentaAlmacenStockEntity toEntity() => VentaAlmacenStockEntity(
    codAlmacenSap: codAlmacenSap,
    almacen: almacen,
    disponible: disponible,
    reservado: reservado,
    disponibleNeto: disponibleNeto,
  );
}
