import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';

class VentaClienteModel {
  final String codCliente;
  final String datoCliente;
  final String razonSocial;
  final String nit;
  final String datoCiudad;
  final String esVigente;

  const VentaClienteModel({
    required this.codCliente,
    required this.datoCliente,
    required this.razonSocial,
    required this.nit,
    required this.datoCiudad,
    required this.esVigente,
  });

  factory VentaClienteModel.fromJson(Map<String, dynamic> json) =>
      VentaClienteModel(
        codCliente: json['codCliente'] as String,
        datoCliente: json['datoCliente'] as String? ?? '',
        razonSocial: json['razonSocial'] as String? ?? '',
        nit: (json['nit'] as String? ?? '').trim(),
        datoCiudad: json['datoCiudad'] as String? ?? '',
        esVigente: json['esVigente'] as String? ?? '',
      );

  VentaClienteEntity toEntity() => VentaClienteEntity(
    codCliente: codCliente,
    datoCliente: datoCliente,
    razonSocial: razonSocial,
    nit: nit,
    datoCiudad: datoCiudad,
    esVigente: esVigente,
  );
}
