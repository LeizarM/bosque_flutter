import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Espejo de /price/catalogo/gramaje-tipo/listar (tabla tpr_gramajeTipo, mas
/// los nombres que resuelve el backend). Los bit de la base pueden llegar como
/// bool o como 0/1 segun el serializador: se leen de las dos formas.
class GramajeTipoModel {
  final BigInt idGramajeTipo;
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final BigInt idTipo;
  final String tipo;
  final BigInt idTipoBase;
  final String tipoBase;
  final bool movido;
  final bool movible;
  final bool candado;
  final String motivo;
  final int estado;
  final int articulos;
  final int familias;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const GramajeTipoModel({
    required this.idGramajeTipo,
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.idTipo,
    required this.tipo,
    required this.idTipoBase,
    required this.tipoBase,
    required this.movido,
    required this.movible,
    required this.candado,
    required this.motivo,
    required this.estado,
    required this.articulos,
    required this.familias,
    required this.audUsuario,
    this.audFecha,
  });

  factory GramajeTipoModel.fromJson(Map<String, dynamic> json) =>
      GramajeTipoModel(
        idGramajeTipo: _big(json['idGramajeTipo']),
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        grpFam: _texto(json['grpFam']),
        gramaje: _decimal(json['gramaje']) ?? 0,
        idTipo: _big(json['idTipo']),
        tipo: _texto(json['tipo']),
        idTipoBase: _big(json['idTipoBase']),
        tipoBase: _texto(json['tipoBase']),
        movido: _bool(json['movido']),
        movible: _bool(json['movible']),
        candado: _bool(json['candado']),
        motivo: _texto(json['motivo']),
        estado: _decimal(json['estado'])?.toInt() ?? 0,
        articulos: _decimal(json['articulos'])?.toInt() ?? 0,
        familias: _decimal(json['familias'])?.toInt() ?? 0,
        audUsuario: _big(json['audUsuario']),
        audFecha:
            json['audFecha'] == null
                ? null
                : DateTime.tryParse(json['audFecha'].toString()),
      );

  // Los nombres, los conteos y audFecha los calcula el backend: solo viajan las
  // columnas de la tabla.
  Map<String, dynamic> toJson() => {
    'idGramajeTipo': idGramajeTipo.toInt(),
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'gramaje': gramaje,
    'idTipo': idTipo.toInt(),
    'idTipoBase': idTipoBase.toInt(),
    'movible': movible,
    'candado': candado,
    'motivo': motivo,
    'estado': estado,
  };

  GramajeTipoEntity toEntity() => GramajeTipoEntity(
    idGramajeTipo: idGramajeTipo,
    idGrpFamiliaSap: idGrpFamiliaSap,
    grpFam: grpFam,
    gramaje: gramaje,
    idTipo: idTipo,
    tipo: tipo,
    idTipoBase: idTipoBase,
    tipoBase: tipoBase,
    movido: movido,
    movible: movible,
    candado: candado,
    motivo: motivo,
    estado: estado,
    articulos: articulos,
    familias: familias,
    audUsuario: audUsuario,
    audFecha: audFecha,
  );

  factory GramajeTipoModel.fromEntity(GramajeTipoEntity e) => GramajeTipoModel(
    idGramajeTipo: e.idGramajeTipo,
    idGrpFamiliaSap: e.idGrpFamiliaSap,
    grpFam: e.grpFam,
    gramaje: e.gramaje,
    idTipo: e.idTipo,
    tipo: e.tipo,
    idTipoBase: e.idTipoBase,
    tipoBase: e.tipoBase,
    movido: e.movido,
    movible: e.movible,
    candado: e.candado,
    motivo: e.motivo,
    estado: e.estado,
    articulos: e.articulos,
    familias: e.familias,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
  );
}

/// Espejo de /price/catalogo/gramaje-tipo/sin-tipo.
class GramajeSinTipoModel {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final int articulos;
  final int familias;

  const GramajeSinTipoModel({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.articulos,
    required this.familias,
  });

  factory GramajeSinTipoModel.fromJson(Map<String, dynamic> json) =>
      GramajeSinTipoModel(
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        grpFam: _texto(json['grpFam']),
        gramaje: _decimal(json['gramaje']) ?? 0,
        articulos: _decimal(json['articulos'])?.toInt() ?? 0,
        familias: _decimal(json['familias'])?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'gramaje': gramaje,
  };

  GramajeSinTipoEntity toEntity() => GramajeSinTipoEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    grpFam: grpFam,
    gramaje: gramaje,
    articulos: articulos,
    familias: familias,
  );

  factory GramajeSinTipoModel.fromEntity(GramajeSinTipoEntity e) =>
      GramajeSinTipoModel(
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        grpFam: e.grpFam,
        gramaje: e.gramaje,
        articulos: e.articulos,
        familias: e.familias,
      );
}

/// Espejo de /price/catalogo/gramaje-tipo/candado: una fila por lista activa.
class CandadoListaModel {
  final int vpp;
  final String nombrePrecio;
  final double precioMasBajo;
  final double? costoTon;
  final double? costoConIvaIt;
  final double? holgura;
  final bool ok;
  final int familias;
  final int? familiaMasBarata;

  const CandadoListaModel({
    required this.vpp,
    required this.nombrePrecio,
    required this.precioMasBajo,
    required this.costoTon,
    required this.costoConIvaIt,
    required this.holgura,
    required this.ok,
    required this.familias,
    this.familiaMasBarata,
  });

  factory CandadoListaModel.fromJson(
    Map<String, dynamic> json,
  ) => CandadoListaModel(
    vpp: _decimal(json['vpp'])?.toInt() ?? 0,
    nombrePrecio: _texto(json['nombrePrecio']),
    precioMasBajo: _decimal(json['precioMasBajo']) ?? 0,
    // Sin costo en SAP (sin stock) llegan en null y no se rellenan con 0:
    // un costo 0 diria "cuesta nada" y no "no hay dato".
    costoTon: _decimal(json['costoTon']),
    costoConIvaIt: _decimal(json['costoConIvaIt']),
    holgura: _decimal(json['holgura']),
    // Sin dato de ok se asume que pasa: el backend es quien decide al mover.
    ok: json['ok'] == null ? true : _bool(json['ok']),
    familias: _decimal(json['familias'])?.toInt() ?? 0,
    familiaMasBarata: _decimal(json['familiaMasBarata'])?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'vpp': vpp,
    'nombrePrecio': nombrePrecio,
    'precioMasBajo': precioMasBajo,
    'costoTon': costoTon,
    'costoConIvaIt': costoConIvaIt,
    'holgura': holgura,
    'ok': ok,
    'familias': familias,
    'familiaMasBarata': familiaMasBarata,
  };

  CandadoListaEntity toEntity() => CandadoListaEntity(
    vpp: vpp,
    nombrePrecio: nombrePrecio,
    precioMasBajo: precioMasBajo,
    costoTon: costoTon,
    costoConIvaIt: costoConIvaIt,
    holgura: holgura,
    ok: ok,
    familias: familias,
    familiaMasBarata: familiaMasBarata,
  );

  factory CandadoListaModel.fromEntity(CandadoListaEntity e) =>
      CandadoListaModel(
        vpp: e.vpp,
        nombrePrecio: e.nombrePrecio,
        precioMasBajo: e.precioMasBajo,
        costoTon: e.costoTon,
        costoConIvaIt: e.costoConIvaIt,
        holgura: e.holgura,
        ok: e.ok,
        familias: e.familias,
        familiaMasBarata: e.familiaMasBarata,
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

bool _bool(Object? v) => switch (v) {
  bool b => b,
  num n => n != 0,
  String s => s == '1' || s.toLowerCase() == 'true',
  _ => false,
};

String _texto(Object? v) => v == null ? '' : v.toString().trim();
