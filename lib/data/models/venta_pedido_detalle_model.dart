import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';

class VentaPedidoDetalleModel {
  final BigInt? idDetalle;
  final String codArticulo;
  final int codCiudad;
  final String codAlmacenSap;
  final double listaPrecio;
  final int cantidad;
  final double precio;
  final String datoArt;
  final String unidadMedida;
  final String almacen;
  final int disponibleNeto;

  const VentaPedidoDetalleModel({
    this.idDetalle,
    required this.codArticulo,
    required this.codCiudad,
    required this.codAlmacenSap,
    required this.listaPrecio,
    required this.cantidad,
    required this.precio,
    this.datoArt = '',
    this.unidadMedida = '',
    this.almacen = '',
    this.disponibleNeto = 0,
  });

  factory VentaPedidoDetalleModel.fromJson(Map<String, dynamic> json) =>
      VentaPedidoDetalleModel(
        idDetalle:
            json['idDetalle'] == null
                ? null
                : BigInt.from(json['idDetalle'] as num),
        codArticulo: json['codArticulo'] as String,
        codCiudad: (json['codCiudad'] as num).toInt(),
        codAlmacenSap: json['codAlmacenSap'].toString(),
        listaPrecio: (json['listaPrecio'] as num).toDouble(),
        cantidad: (json['cantidad'] as num).toInt(),
        precio: (json['precio'] as num).toDouble(),
        datoArt: json['datoArt'] as String? ?? '',
        unidadMedida: json['unidadMedida'] as String? ?? '',
        almacen: json['almacen'] as String? ?? '',
        disponibleNeto: (json['disponibleNeto'] as num?)?.toInt() ?? 0,
      );

  factory VentaPedidoDetalleModel.fromEntity(VentaPedidoDetalleEntity e) =>
      VentaPedidoDetalleModel(
        idDetalle: e.idDetalle,
        codArticulo: e.codArticulo,
        codCiudad: e.codCiudad,
        codAlmacenSap: e.codAlmacenSap,
        listaPrecio: e.listaPrecio,
        cantidad: e.cantidad,
        precio: e.precio,
        datoArt: e.datoArt,
        unidadMedida: e.unidadMedida,
        almacen: e.almacen,
        disponibleNeto: e.disponibleNeto,
      );

  /// Lo que el backend lee de cada línea. Sin precio, el backend usa el de la lista exacta.
  Map<String, dynamic> toJson({bool conPrecio = true}) => {
    'codArticulo': codArticulo,
    'codCiudad': codCiudad,
    'codAlmacenSap': codAlmacenSap,
    'listaPrecio': listaPrecio,
    'cantidad': cantidad,
    if (conPrecio) 'precio': precio,
  };

  VentaPedidoDetalleEntity toEntity() => VentaPedidoDetalleEntity(
    idDetalle: idDetalle,
    codArticulo: codArticulo,
    codCiudad: codCiudad,
    codAlmacenSap: codAlmacenSap,
    listaPrecio: listaPrecio,
    cantidad: cantidad,
    precio: precio,
    datoArt: datoArt,
    unidadMedida: unidadMedida,
    almacen: almacen,
    disponibleNeto: disponibleNeto,
  );
}
