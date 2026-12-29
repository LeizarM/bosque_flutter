import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';

class VentaPerfilModel {
  final bool puedePedir;
  final bool admin;
  final List<int> empresas;
  final int? codCiudad;
  final String? nomCiudad;

  const VentaPerfilModel({
    required this.puedePedir,
    required this.admin,
    required this.empresas,
    this.codCiudad,
    this.nomCiudad,
  });

  factory VentaPerfilModel.fromJson(Map<String, dynamic> json) =>
      VentaPerfilModel(
        puedePedir: json['puedePedir'] as bool? ?? false,
        admin: json['admin'] as bool? ?? false,
        empresas: [
          for (final e in (json['empresas'] as List<dynamic>? ?? const []))
            (e as num).toInt(),
        ],
        codCiudad: (json['codCiudad'] as num?)?.toInt(),
        nomCiudad: json['nomCiudad'] as String?,
      );

  VentaPerfilEntity toEntity() => VentaPerfilEntity(
    puedePedir: puedePedir,
    admin: admin,
    empresas: empresas,
    codCiudad: codCiudad,
    nomCiudad: nomCiudad,
  );
}
