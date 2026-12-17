import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';

/// Espejo de tpr_escenarioTipo (un cambio de tipo probado en un escenario).
class EscenarioTipoModel {
  final BigInt idEscenarioTipo;
  final BigInt idUsuario;
  final String nombre;
  final BigInt idGrpFamiliaSap;
  final double gramaje;
  final BigInt idTipo;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const EscenarioTipoModel({
    required this.idEscenarioTipo,
    required this.idUsuario,
    required this.nombre,
    required this.idGrpFamiliaSap,
    required this.gramaje,
    required this.idTipo,
    required this.audUsuario,
    this.audFecha,
  });

  factory EscenarioTipoModel.fromJson(Map<String, dynamic> json) =>
      EscenarioTipoModel(
        idEscenarioTipo: _big(json['idEscenarioTipo']),
        idUsuario: _big(json['idUsuario']),
        nombre: _texto(json['nombre']),
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        gramaje: _decimal(json['gramaje']) ?? 0,
        idTipo: _big(json['idTipo']),
        audUsuario: _big(json['audUsuario']),
        audFecha: _fecha(json['audFecha']),
      );

  // El usuario y la auditoria los toma el servidor del token: no viajan.
  Map<String, dynamic> toJson() => {
    'idEscenarioTipo': idEscenarioTipo.toInt(),
    'nombre': nombre,
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'gramaje': gramaje,
    'idTipo': idTipo.toInt(),
  };

  EscenarioTipoEntity toEntity() => EscenarioTipoEntity(
    idEscenarioTipo: idEscenarioTipo,
    idUsuario: idUsuario,
    nombre: nombre,
    idGrpFamiliaSap: idGrpFamiliaSap,
    gramaje: gramaje,
    idTipo: idTipo,
    audUsuario: audUsuario,
    audFecha: audFecha,
  );

  factory EscenarioTipoModel.fromEntity(EscenarioTipoEntity e) =>
      EscenarioTipoModel(
        idEscenarioTipo: e.idEscenarioTipo,
        idUsuario: e.idUsuario,
        nombre: e.nombre,
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        gramaje: e.gramaje,
        idTipo: e.idTipo,
        audUsuario: e.audUsuario,
        audFecha: e.audFecha,
      );
}

/// Espejo de /price/escenario-tipo/escenarios.
class EscenarioResumenModel {
  final String nombre;
  final int cambios;
  final DateTime? ultimoCambio;

  const EscenarioResumenModel({
    required this.nombre,
    required this.cambios,
    required this.ultimoCambio,
  });

  factory EscenarioResumenModel.fromJson(Map<String, dynamic> json) =>
      EscenarioResumenModel(
        nombre: _texto(json['nombre']),
        cambios: _decimal(json['cambios'])?.toInt() ?? 0,
        ultimoCambio: _fecha(json['ultimoCambio']),
      );

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'cambios': cambios,
    'ultimoCambio': ultimoCambio?.toIso8601String(),
  };

  EscenarioResumenEntity toEntity() => EscenarioResumenEntity(
    nombre: nombre,
    cambios: cambios,
    ultimoCambio: ultimoCambio,
  );

  factory EscenarioResumenModel.fromEntity(EscenarioResumenEntity e) =>
      EscenarioResumenModel(
        nombre: e.nombre,
        cambios: e.cambios,
        ultimoCambio: e.ultimoCambio,
      );
}

/// Espejo de /price/escenario-tipo/gramajes.
class EscenarioGramajeModel {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final BigInt idTipoReal;
  final String tipoReal;
  final BigInt idTipoEscenario;
  final String tipoEscenario;
  final int articulos;
  final double toneladas;
  final double dolares;
  final double? costoTon;

  const EscenarioGramajeModel({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.idTipoReal,
    required this.tipoReal,
    required this.idTipoEscenario,
    required this.tipoEscenario,
    required this.articulos,
    required this.toneladas,
    required this.dolares,
    required this.costoTon,
  });

  factory EscenarioGramajeModel.fromJson(
    Map<String, dynamic> json,
  ) => EscenarioGramajeModel(
    idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
    grpFam: _texto(json['grpFam']),
    gramaje: _decimal(json['gramaje']) ?? 0,
    idTipoReal: _big(json['idTipoReal']),
    tipoReal: _texto(json['tipoReal']),
    idTipoEscenario: _big(json['idTipoEscenario']),
    tipoEscenario: _texto(json['tipoEscenario']),
    articulos: _decimal(json['articulos'])?.toInt() ?? 0,
    toneladas: _decimal(json['toneladas']) ?? 0,
    dolares: _decimal(json['dolares']) ?? 0,
    // Null se queda null: un costo 0 diria "cuesta nada" y no "no hay dato".
    costoTon: _decimal(json['costoTon']),
  );

  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'grpFam': grpFam,
    'gramaje': gramaje,
    'idTipoReal': idTipoReal.toInt(),
    'tipoReal': tipoReal,
    'idTipoEscenario': idTipoEscenario.toInt(),
    'tipoEscenario': tipoEscenario,
    'articulos': articulos,
    'toneladas': toneladas,
    'dolares': dolares,
    'costoTon': costoTon,
  };

  EscenarioGramajeEntity toEntity() => EscenarioGramajeEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    grpFam: grpFam,
    gramaje: gramaje,
    idTipoReal: idTipoReal,
    tipoReal: tipoReal,
    idTipoEscenario: idTipoEscenario,
    tipoEscenario: tipoEscenario,
    articulos: articulos,
    toneladas: toneladas,
    dolares: dolares,
    costoTon: costoTon,
  );

  factory EscenarioGramajeModel.fromEntity(EscenarioGramajeEntity e) =>
      EscenarioGramajeModel(
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        grpFam: e.grpFam,
        gramaje: e.gramaje,
        idTipoReal: e.idTipoReal,
        tipoReal: e.tipoReal,
        idTipoEscenario: e.idTipoEscenario,
        tipoEscenario: e.tipoEscenario,
        articulos: e.articulos,
        toneladas: e.toneladas,
        dolares: e.dolares,
        costoTon: e.costoTon,
      );
}

/// Espejo de /price/escenario-tipo/resultado.
class EscenarioResultadoModel {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final BigInt idTipo;
  final String tipo;
  final int articulosReal;
  final int articulosEscenario;
  final double toneladasReal;
  final double toneladasEscenario;
  final double? costoReal;
  final double? costoEscenario;
  final double? diferencia;

  const EscenarioResultadoModel({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.idTipo,
    required this.tipo,
    required this.articulosReal,
    required this.articulosEscenario,
    required this.toneladasReal,
    required this.toneladasEscenario,
    required this.costoReal,
    required this.costoEscenario,
    required this.diferencia,
  });

  factory EscenarioResultadoModel.fromJson(Map<String, dynamic> json) =>
      EscenarioResultadoModel(
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        grpFam: _texto(json['grpFam']),
        idTipo: _big(json['idTipo']),
        tipo: _texto(json['tipo']),
        articulosReal: _decimal(json['articulosReal'])?.toInt() ?? 0,
        articulosEscenario: _decimal(json['articulosEscenario'])?.toInt() ?? 0,
        toneladasReal: _decimal(json['toneladasReal']) ?? 0,
        toneladasEscenario: _decimal(json['toneladasEscenario']) ?? 0,
        costoReal: _decimal(json['costoReal']),
        costoEscenario: _decimal(json['costoEscenario']),
        diferencia: _decimal(json['diferencia']),
      );

  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'grpFam': grpFam,
    'idTipo': idTipo.toInt(),
    'tipo': tipo,
    'articulosReal': articulosReal,
    'articulosEscenario': articulosEscenario,
    'toneladasReal': toneladasReal,
    'toneladasEscenario': toneladasEscenario,
    'costoReal': costoReal,
    'costoEscenario': costoEscenario,
    'diferencia': diferencia,
  };

  EscenarioResultadoEntity toEntity() => EscenarioResultadoEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    grpFam: grpFam,
    idTipo: idTipo,
    tipo: tipo,
    articulosReal: articulosReal,
    articulosEscenario: articulosEscenario,
    toneladasReal: toneladasReal,
    toneladasEscenario: toneladasEscenario,
    costoReal: costoReal,
    costoEscenario: costoEscenario,
    diferencia: diferencia,
  );

  factory EscenarioResultadoModel.fromEntity(EscenarioResultadoEntity e) =>
      EscenarioResultadoModel(
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        grpFam: e.grpFam,
        idTipo: e.idTipo,
        tipo: e.tipo,
        articulosReal: e.articulosReal,
        articulosEscenario: e.articulosEscenario,
        toneladasReal: e.toneladasReal,
        toneladasEscenario: e.toneladasEscenario,
        costoReal: e.costoReal,
        costoEscenario: e.costoEscenario,
        diferencia: e.diferencia,
      );
}

/// Espejo de /price/escenario-tipo/articulos. Los 12 precios llegan como
/// precio1..precio12 y aqui se guardan en una lista.
class EscenarioArticuloModel {
  final int codigoFamilia;
  final String grpFam;
  final String tipoReal;
  final String tipoEscenario;
  final double? costoTM;
  final double? costoPromedioReal;
  final double? costoPromedioEscenario;
  final String codArticulo;
  final String datoArt;
  final double? utm;
  final double? disponible;
  final double? disponiblePorTonelada;
  final List<double?> precios;

  const EscenarioArticuloModel({
    required this.codigoFamilia,
    required this.grpFam,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.costoTM,
    required this.costoPromedioReal,
    required this.costoPromedioEscenario,
    required this.codArticulo,
    required this.datoArt,
    required this.utm,
    required this.disponible,
    required this.disponiblePorTonelada,
    required this.precios,
  });

  factory EscenarioArticuloModel.fromJson(Map<String, dynamic> json) =>
      EscenarioArticuloModel(
        codigoFamilia: _decimal(json['codigoFamilia'])?.toInt() ?? 0,
        grpFam: _texto(json['grpFam']),
        tipoReal: _texto(json['tipoReal']),
        tipoEscenario: _texto(json['tipoEscenario']),
        costoTM: _decimal(json['costoTM']),
        costoPromedioReal: _decimal(json['costoPromedioReal']),
        costoPromedioEscenario: _decimal(json['costoPromedioEscenario']),
        codArticulo: _texto(json['codArticulo']),
        datoArt: _texto(json['datoArt']),
        utm: _decimal(json['utm']),
        disponible: _decimal(json['disponible']),
        disponiblePorTonelada: _decimal(json['disponiblePorTonelada']),
        precios: [for (var i = 1; i <= 12; i++) _decimal(json['precio$i'])],
      );

  Map<String, dynamic> toJson() => {
    'codigoFamilia': codigoFamilia,
    'grpFam': grpFam,
    'tipoReal': tipoReal,
    'tipoEscenario': tipoEscenario,
    'costoTM': costoTM,
    'costoPromedioReal': costoPromedioReal,
    'costoPromedioEscenario': costoPromedioEscenario,
    'codArticulo': codArticulo,
    'datoArt': datoArt,
    'utm': utm,
    'disponible': disponible,
    'disponiblePorTonelada': disponiblePorTonelada,
    for (var i = 0; i < precios.length; i++) 'precio${i + 1}': precios[i],
  };

  EscenarioArticuloEntity toEntity() => EscenarioArticuloEntity(
    codigoFamilia: codigoFamilia,
    grpFam: grpFam,
    tipoReal: tipoReal,
    tipoEscenario: tipoEscenario,
    costoTM: costoTM,
    costoPromedioReal: costoPromedioReal,
    costoPromedioEscenario: costoPromedioEscenario,
    codArticulo: codArticulo,
    datoArt: datoArt,
    utm: utm,
    disponible: disponible,
    disponiblePorTonelada: disponiblePorTonelada,
    precios: precios,
  );

  factory EscenarioArticuloModel.fromEntity(EscenarioArticuloEntity e) =>
      EscenarioArticuloModel(
        codigoFamilia: e.codigoFamilia,
        grpFam: e.grpFam,
        tipoReal: e.tipoReal,
        tipoEscenario: e.tipoEscenario,
        costoTM: e.costoTM,
        costoPromedioReal: e.costoPromedioReal,
        costoPromedioEscenario: e.costoPromedioEscenario,
        codArticulo: e.codArticulo,
        datoArt: e.datoArt,
        utm: e.utm,
        disponible: e.disponible,
        disponiblePorTonelada: e.disponiblePorTonelada,
        precios: e.precios,
      );
}

/// Espejo de /price/escenario-tipo/articulos-gramaje.
class EscenarioArticuloGramajeModel {
  final String codArticulo;
  final String datoArt;
  final int? codigoFamilia;
  final String grpFam;
  final String tipoReal;
  final String tipoEscenario;
  final double? disponible;
  final double? toneladas;

  const EscenarioArticuloGramajeModel({
    required this.codArticulo,
    required this.datoArt,
    required this.codigoFamilia,
    required this.grpFam,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.disponible,
    required this.toneladas,
  });

  factory EscenarioArticuloGramajeModel.fromJson(Map<String, dynamic> json) =>
      EscenarioArticuloGramajeModel(
        codArticulo: _texto(json['codArticulo']),
        datoArt: _texto(json['datoArt']),
        // Null se queda null: es un articulo sin familia, no la familia 0.
        codigoFamilia: _decimal(json['codigoFamilia'])?.toInt(),
        grpFam: _texto(json['grpFam']),
        tipoReal: _texto(json['tipoReal']),
        tipoEscenario: _texto(json['tipoEscenario']),
        disponible: _decimal(json['disponible']),
        toneladas: _decimal(json['toneladas']),
      );

  Map<String, dynamic> toJson() => {
    'codArticulo': codArticulo,
    'datoArt': datoArt,
    'codigoFamilia': codigoFamilia,
    'grpFam': grpFam,
    'tipoReal': tipoReal,
    'tipoEscenario': tipoEscenario,
    'disponible': disponible,
    'toneladas': toneladas,
  };

  EscenarioArticuloGramajeEntity toEntity() => EscenarioArticuloGramajeEntity(
    codArticulo: codArticulo,
    datoArt: datoArt,
    codigoFamilia: codigoFamilia,
    grpFam: grpFam,
    tipoReal: tipoReal,
    tipoEscenario: tipoEscenario,
    disponible: disponible,
    toneladas: toneladas,
  );

  factory EscenarioArticuloGramajeModel.fromEntity(
    EscenarioArticuloGramajeEntity e,
  ) => EscenarioArticuloGramajeModel(
    codArticulo: e.codArticulo,
    datoArt: e.datoArt,
    codigoFamilia: e.codigoFamilia,
    grpFam: e.grpFam,
    tipoReal: e.tipoReal,
    tipoEscenario: e.tipoEscenario,
    disponible: e.disponible,
    toneladas: e.toneladas,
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
