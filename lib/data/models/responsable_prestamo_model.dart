import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';

class ResponsablePrestamoModel {
  final int idResp;
  final int codEmpleado;
  final String nombreCompleto;
  final int puedeAprobar;
  final int puedeEntregar;
  final String cargo;

  const ResponsablePrestamoModel({
    required this.idResp,
    required this.codEmpleado,
    required this.nombreCompleto,
    required this.puedeAprobar,
    required this.puedeEntregar,
    this.cargo = '',
  });

  factory ResponsablePrestamoModel.fromJson(Map<String, dynamic> json) =>
      ResponsablePrestamoModel(
        idResp: json['idResp'] ?? 0,
        codEmpleado: json['codEmpleado'] ?? 0,
        nombreCompleto: json['nombreCompleto'] ?? '',
        puedeAprobar: json['puedeAprobar'] ?? 0,
        puedeEntregar: json['puedeEntregar'] ?? 0,
        cargo: json['cargo'] ?? '',
      );

  /// Cuerpo de registroResponsable. El usuario lo pone el backend desde el token.
  Map<String, dynamic> toJson() => {
    'idResp': idResp,
    'codEmpleado': codEmpleado,
    'puedeAprobar': puedeAprobar,
    'puedeEntregar': puedeEntregar,
  };

  ResponsablePrestamoEntity toEntity() => ResponsablePrestamoEntity(
    idResp: idResp,
    codEmpleado: codEmpleado,
    nombreCompleto: nombreCompleto,
    puedeAprobar: puedeAprobar == 1,
    puedeEntregar: puedeEntregar == 1,
    cargo: cargo,
  );

  factory ResponsablePrestamoModel.fromEntity(
    ResponsablePrestamoEntity entity,
  ) => ResponsablePrestamoModel(
    idResp: entity.idResp,
    codEmpleado: entity.codEmpleado,
    nombreCompleto: entity.nombreCompleto,
    puedeAprobar: entity.puedeAprobar ? 1 : 0,
    puedeEntregar: entity.puedeEntregar ? 1 : 0,
    cargo: entity.cargo,
  );
}
