import 'package:bosque_flutter/domain/entities/ajuste_rango_entity.dart';

/// Cuerpo de /price/catalogo/grupo-fam-tipo-rango/impacto-ajuste y
/// /ajustar-rangos: cada elemento de `ajustes`.
class AjusteRangoModel {
  final BigInt idGrpFamiliaSap;
  final BigInt idTipo;
  final double min;
  final double max;

  const AjusteRangoModel({
    required this.idGrpFamiliaSap,
    required this.idTipo,
    required this.min,
    required this.max,
  });

  factory AjusteRangoModel.fromJson(Map<String, dynamic> json) =>
      AjusteRangoModel(
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        idTipo: _big(json['idTipo']),
        min: _decimal(json['min']) ?? 0,
        max: _decimal(json['max']) ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'idTipo': idTipo.toInt(),
    'min': min,
    'max': max,
  };

  AjusteRangoEntity toEntity() => AjusteRangoEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    idTipo: idTipo,
    min: min,
    max: max,
  );

  factory AjusteRangoModel.fromEntity(AjusteRangoEntity e) => AjusteRangoModel(
    idGrpFamiliaSap: e.idGrpFamiliaSap,
    idTipo: e.idTipo,
    min: e.min,
    max: e.max,
  );
}

/// Espejo de cada objeto que devuelve /grupo-fam-tipo-rango/impacto-ajuste.
class AjusteRangoImpactoModel {
  final BigInt idGrpFamiliaSap;
  final BigInt idTipo;
  final String grpFam;
  final String tipo;
  final double minActual;
  final double maxActual;
  final double minNuevo;
  final double maxNuevo;
  final int familias;
  final int familiasActivas;
  final int articulos;
  final int articulosFuera;
  final int solapesAntes;
  final int solapesDespues;

  const AjusteRangoImpactoModel({
    required this.idGrpFamiliaSap,
    required this.idTipo,
    required this.grpFam,
    required this.tipo,
    required this.minActual,
    required this.maxActual,
    required this.minNuevo,
    required this.maxNuevo,
    required this.familias,
    required this.familiasActivas,
    required this.articulos,
    required this.articulosFuera,
    required this.solapesAntes,
    required this.solapesDespues,
  });

  factory AjusteRangoImpactoModel.fromJson(Map<String, dynamic> json) =>
      AjusteRangoImpactoModel(
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        idTipo: _big(json['idTipo']),
        grpFam: _texto(json['grpFam']),
        tipo: _texto(json['tipo']),
        minActual: _decimal(json['minActual']) ?? 0,
        maxActual: _decimal(json['maxActual']) ?? 0,
        minNuevo: _decimal(json['minNuevo']) ?? 0,
        maxNuevo: _decimal(json['maxNuevo']) ?? 0,
        familias: _entero(json['familias']),
        familiasActivas: _entero(json['familiasActivas']),
        articulos: _entero(json['articulos']),
        articulosFuera: _entero(json['articulosFuera']),
        solapesAntes: _entero(json['solapesAntes']),
        solapesDespues: _entero(json['solapesDespues']),
      );

  // Es una respuesta de solo lectura: el backend la calcula y no se manda de
  // vuelta. toJson existe para la paridad del patron model <-> entity.
  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'idTipo': idTipo.toInt(),
    'grpFam': grpFam,
    'tipo': tipo,
    'minActual': minActual,
    'maxActual': maxActual,
    'minNuevo': minNuevo,
    'maxNuevo': maxNuevo,
    'familias': familias,
    'familiasActivas': familiasActivas,
    'articulos': articulos,
    'articulosFuera': articulosFuera,
    'solapesAntes': solapesAntes,
    'solapesDespues': solapesDespues,
  };

  AjusteRangoImpactoEntity toEntity() => AjusteRangoImpactoEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    idTipo: idTipo,
    grpFam: grpFam,
    tipo: tipo,
    minActual: minActual,
    maxActual: maxActual,
    minNuevo: minNuevo,
    maxNuevo: maxNuevo,
    familias: familias,
    familiasActivas: familiasActivas,
    articulos: articulos,
    articulosFuera: articulosFuera,
    solapesAntes: solapesAntes,
    solapesDespues: solapesDespues,
  );

  factory AjusteRangoImpactoModel.fromEntity(AjusteRangoImpactoEntity e) =>
      AjusteRangoImpactoModel(
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        idTipo: e.idTipo,
        grpFam: e.grpFam,
        tipo: e.tipo,
        minActual: e.minActual,
        maxActual: e.maxActual,
        minNuevo: e.minNuevo,
        maxNuevo: e.maxNuevo,
        familias: e.familias,
        familiasActivas: e.familiasActivas,
        articulos: e.articulos,
        articulosFuera: e.articulosFuera,
        solapesAntes: e.solapesAntes,
        solapesDespues: e.solapesDespues,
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

int _entero(Object? v) => _decimal(v)?.toInt() ?? 0;

String _texto(Object? v) => v == null ? '' : v.toString().trim();
