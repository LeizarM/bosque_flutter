import 'package:bosque_flutter/domain/entities/costo_articulo_entity.dart';

/// Espejo de tpr_costoArticulo (foto del costo de cada articulo en SAP).
class CostoArticuloModel {
  final String empresa;
  final String codArticulo;
  final BigInt idGrpFamiliaSap;
  final double? gramaje;
  final double toneladas;
  final double dolares;
  final double disponible;
  final DateTime? fechaCorte;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const CostoArticuloModel({
    required this.empresa,
    required this.codArticulo,
    required this.idGrpFamiliaSap,
    required this.gramaje,
    required this.toneladas,
    required this.dolares,
    required this.disponible,
    required this.fechaCorte,
    required this.audUsuario,
    this.audFecha,
  });

  factory CostoArticuloModel.fromJson(Map<String, dynamic> json) =>
      CostoArticuloModel(
        empresa: _texto(json['empresa']),
        codArticulo: _texto(json['codArticulo']),
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        gramaje: _decimal(json['gramaje']),
        toneladas: _decimal(json['toneladas']) ?? 0,
        dolares: _decimal(json['dolares']) ?? 0,
        disponible: _decimal(json['disponible']) ?? 0,
        fechaCorte: _fecha(json['fechaCorte']),
        audUsuario: _big(json['audUsuario']),
        audFecha: _fecha(json['audFecha']),
      );

  // La auditoria la sella el servidor con el token: no viaja.
  Map<String, dynamic> toJson() => {
    'empresa': empresa,
    'codArticulo': codArticulo,
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'gramaje': gramaje,
    'toneladas': toneladas,
    'dolares': dolares,
    'disponible': disponible,
    'fechaCorte': fechaCorte?.toIso8601String(),
  };

  CostoArticuloEntity toEntity() => CostoArticuloEntity(
    empresa: empresa,
    codArticulo: codArticulo,
    idGrpFamiliaSap: idGrpFamiliaSap,
    gramaje: gramaje,
    toneladas: toneladas,
    dolares: dolares,
    disponible: disponible,
    fechaCorte: fechaCorte,
    audUsuario: audUsuario,
    audFecha: audFecha,
  );

  factory CostoArticuloModel.fromEntity(CostoArticuloEntity e) =>
      CostoArticuloModel(
        empresa: e.empresa,
        codArticulo: e.codArticulo,
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        gramaje: e.gramaje,
        toneladas: e.toneladas,
        dolares: e.dolares,
        disponible: e.disponible,
        fechaCorte: e.fechaCorte,
        audUsuario: e.audUsuario,
        audFecha: e.audFecha,
      );
}

/// Espejo de /price/escenario-tipo/corte. fechaCorte en null: la foto nunca se
/// cargo (no es un error).
class CorteCostosModel {
  final DateTime? fechaCorte;
  final int articulos;
  final int filas;
  final int empresas;

  const CorteCostosModel({
    required this.fechaCorte,
    required this.articulos,
    required this.filas,
    required this.empresas,
  });

  factory CorteCostosModel.fromJson(Map<String, dynamic> json) =>
      CorteCostosModel(
        fechaCorte: _fecha(json['fechaCorte']),
        articulos: _decimal(json['articulos'])?.toInt() ?? 0,
        filas: _decimal(json['filas'])?.toInt() ?? 0,
        empresas: _decimal(json['empresas'])?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'fechaCorte': fechaCorte?.toIso8601String(),
    'articulos': articulos,
    'filas': filas,
    'empresas': empresas,
  };

  CorteCostosEntity toEntity() => CorteCostosEntity(
    fechaCorte: fechaCorte,
    articulos: articulos,
    filas: filas,
    empresas: empresas,
  );

  factory CorteCostosModel.fromEntity(CorteCostosEntity e) => CorteCostosModel(
    fechaCorte: e.fechaCorte,
    articulos: e.articulos,
    filas: e.filas,
    empresas: e.empresas,
  );
}

// Lectura defensiva: el mismo campo llega como numero o como cadena segun por
// donde pase, y las columnas nulables llegan en null.

BigInt _big(Object? v) => switch (v) {
  BigInt b => b,
  num n => BigInt.from(n.toInt()),
  String s => BigInt.tryParse(s.trim()) ?? BigInt.zero,
  _ => BigInt.zero,
};

double? _decimal(Object? v) => switch (v) {
  num n => n.toDouble(),
  String s => double.tryParse(s.trim().replaceAll(',', '.')),
  _ => null,
};

String _texto(Object? v) => v == null ? '' : v.toString().trim();

DateTime? _fecha(Object? v) => v == null ? null : DateTime.tryParse('$v');
