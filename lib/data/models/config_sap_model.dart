import 'package:bosque_flutter/domain/entities/config_sap_entity.dart';

/// Espejo de tpr_configSap (clave, valor, descripcion y auditoria).
class ConfigSapModel {
  final String clave;
  final String valor;
  final String descripcion;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const ConfigSapModel({
    required this.clave,
    required this.valor,
    required this.descripcion,
    required this.audUsuario,
    this.audFecha,
  });

  factory ConfigSapModel.fromJson(Map<String, dynamic> json) => ConfigSapModel(
    clave: _texto(json['clave']),
    valor: _texto(json['valor']),
    descripcion: _texto(json['descripcion']),
    audUsuario: _big(json['audUsuario']),
    audFecha: _fecha(json['audFecha']),
  );

  // Lo unico que se escribe es clave y valor (/guardar): la descripcion y la
  // auditoria las pone el servidor.
  Map<String, dynamic> toJson() => {'clave': clave, 'valor': valor};

  ConfigSapEntity toEntity() => ConfigSapEntity(
    clave: clave,
    valor: valor,
    descripcion: descripcion,
    audUsuario: audUsuario,
    audFecha: audFecha,
  );

  factory ConfigSapModel.fromEntity(ConfigSapEntity e) => ConfigSapModel(
    clave: e.clave,
    valor: e.valor,
    descripcion: e.descripcion,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
  );
}

BigInt _big(Object? v) => switch (v) {
  BigInt b => b,
  num n => BigInt.from(n.toInt()),
  String s => BigInt.tryParse(s.trim()) ?? BigInt.zero,
  _ => BigInt.zero,
};

String _texto(Object? v) => v == null ? '' : v.toString().trim();

/// Las fechas llegan como milisegundos desde epoch o como texto ISO.
DateTime? _fecha(Object? v) => switch (v) {
  null => null,
  num n => DateTime.fromMillisecondsSinceEpoch(n.toInt()),
  _ => DateTime.tryParse('$v'),
};
