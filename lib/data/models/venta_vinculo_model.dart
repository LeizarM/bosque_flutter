import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';

class VentaVinculoModel {
  final VentaVinculoEntity entity;
  const VentaVinculoModel(this.entity);

  factory VentaVinculoModel.fromJson(Map<String, dynamic> json) {
    int? n(String k) => (json[k] as num?)?.toInt();
    return VentaVinculoModel(
      VentaVinculoEntity(
        idVU: n('idVU'),
        codUsuario: n('codUsuario') ?? 0,
        login: json['login'] as String? ?? '',
        idVendedor: n('idVendedor') ?? 0,
        nomVenSAP: (json['nomVenSAP'] as String? ?? '').trim(),
        codCiudad: n('codCiudad'),
        nomCiudad: json['nomCiudad'] as String? ?? '',
        codVenIMPEXPAP: n('codVenIMPEXPAP'),
        codVenESPPAPEL: n('codVenESPPAPEL'),
        codVenPRODPAP: n('codVenPRODPAP'),
      ),
    );
  }

  VentaVinculoEntity toEntity() => entity;
}
