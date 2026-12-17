import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';

/// Espejo de tpr_propuestaTipo (un cambio de tipo incluido en una propuesta).
class PropuestaTipoModel {
  final BigInt idPropuestaTipo;
  final BigInt idPropuesta;
  final BigInt idGrpFamiliaSap;
  final double gramaje;
  final BigInt idTipoActual;
  final BigInt idTipoNuevo;
  final String escenarioOrigen;
  final String candadoResultado;
  final bool conPerdida;
  final int estado;
  final String resultadoSap;
  final BigInt audUsuario;
  final DateTime? audFecha;
  final BigInt aplicadoPor;
  final DateTime? aplicadoFecha;

  const PropuestaTipoModel({
    required this.idPropuestaTipo,
    required this.idPropuesta,
    required this.idGrpFamiliaSap,
    required this.gramaje,
    required this.idTipoActual,
    required this.idTipoNuevo,
    required this.escenarioOrigen,
    required this.candadoResultado,
    required this.conPerdida,
    required this.estado,
    required this.resultadoSap,
    required this.audUsuario,
    this.audFecha,
    required this.aplicadoPor,
    this.aplicadoFecha,
  });

  factory PropuestaTipoModel.fromJson(Map<String, dynamic> json) =>
      PropuestaTipoModel(
        idPropuestaTipo: _big(json['idPropuestaTipo']),
        idPropuesta: _big(json['idPropuesta']),
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        gramaje: _decimal(json['gramaje']) ?? 0,
        idTipoActual: _big(json['idTipoActual']),
        idTipoNuevo: _big(json['idTipoNuevo']),
        escenarioOrigen: _texto(json['escenarioOrigen']),
        candadoResultado: _texto(json['candadoResultado']),
        conPerdida: _bool(json['conPerdida']),
        estado: _decimal(json['estado'])?.toInt() ?? 0,
        resultadoSap: _texto(json['resultadoSap']),
        audUsuario: _big(json['audUsuario']),
        audFecha: _fecha(json['audFecha']),
        aplicadoPor: _big(json['aplicadoPor']),
        aplicadoFecha: _fecha(json['aplicadoFecha']),
      );

  // La auditoria (quien y cuando) la sella el servidor con el token: no viaja.
  Map<String, dynamic> toJson() => {
    'idPropuestaTipo': idPropuestaTipo.toInt(),
    'idPropuesta': idPropuesta.toInt(),
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'gramaje': gramaje,
    'idTipoActual': idTipoActual.toInt(),
    'idTipoNuevo': idTipoNuevo.toInt(),
    'escenarioOrigen': escenarioOrigen,
    'candadoResultado': candadoResultado,
    'conPerdida': conPerdida,
    'estado': estado,
    'resultadoSap': resultadoSap,
  };

  PropuestaTipoEntity toEntity() => PropuestaTipoEntity(
    idPropuestaTipo: idPropuestaTipo,
    idPropuesta: idPropuesta,
    idGrpFamiliaSap: idGrpFamiliaSap,
    gramaje: gramaje,
    idTipoActual: idTipoActual,
    idTipoNuevo: idTipoNuevo,
    escenarioOrigen: escenarioOrigen,
    candadoResultado: candadoResultado,
    conPerdida: conPerdida,
    estado: estado,
    resultadoSap: resultadoSap,
    audUsuario: audUsuario,
    audFecha: audFecha,
    aplicadoPor: aplicadoPor,
    aplicadoFecha: aplicadoFecha,
  );

  factory PropuestaTipoModel.fromEntity(PropuestaTipoEntity e) =>
      PropuestaTipoModel(
        idPropuestaTipo: e.idPropuestaTipo,
        idPropuesta: e.idPropuesta,
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        gramaje: e.gramaje,
        idTipoActual: e.idTipoActual,
        idTipoNuevo: e.idTipoNuevo,
        escenarioOrigen: e.escenarioOrigen,
        candadoResultado: e.candadoResultado,
        conPerdida: e.conPerdida,
        estado: e.estado,
        resultadoSap: e.resultadoSap,
        audUsuario: e.audUsuario,
        audFecha: e.audFecha,
        aplicadoPor: e.aplicadoPor,
        aplicadoFecha: e.aplicadoFecha,
      );
}

/// Espejo de /price/propuesta-tipo/listar y /pendientes.
class PropuestaTipoListadoModel {
  final PropuestaTipoModel base;
  final String grpFam;
  final String tipoActual;
  final String tipoNuevo;
  final String estadoTexto;
  final BigInt idGramajeTipo;
  final int articulos;
  final int familias;
  final bool propuestaAprobada;

  const PropuestaTipoListadoModel({
    required this.base,
    required this.grpFam,
    required this.tipoActual,
    required this.tipoNuevo,
    required this.estadoTexto,
    required this.idGramajeTipo,
    required this.articulos,
    required this.familias,
    required this.propuestaAprobada,
  });

  factory PropuestaTipoListadoModel.fromJson(Map<String, dynamic> json) =>
      PropuestaTipoListadoModel(
        base: PropuestaTipoModel.fromJson(json),
        grpFam: _texto(json['grpFam']),
        tipoActual: _texto(json['tipoActual']),
        tipoNuevo: _texto(json['tipoNuevo']),
        estadoTexto: _texto(json['estadoTexto']),
        idGramajeTipo: _big(json['idGramajeTipo']),
        articulos: _decimal(json['articulos'])?.toInt() ?? 0,
        familias: _decimal(json['familias'])?.toInt() ?? 0,
        propuestaAprobada: _bool(json['propuestaAprobada']),
      );

  Map<String, dynamic> toJson() => {
    ...base.toJson(),
    'grpFam': grpFam,
    'tipoActual': tipoActual,
    'tipoNuevo': tipoNuevo,
    'estadoTexto': estadoTexto,
    'idGramajeTipo': idGramajeTipo.toInt(),
    'articulos': articulos,
    'familias': familias,
    'propuestaAprobada': propuestaAprobada,
  };

  PropuestaTipoListadoEntity toEntity() => PropuestaTipoListadoEntity(
    idPropuestaTipo: base.idPropuestaTipo,
    idPropuesta: base.idPropuesta,
    idGrpFamiliaSap: base.idGrpFamiliaSap,
    grpFam: grpFam,
    gramaje: base.gramaje,
    idTipoActual: base.idTipoActual,
    tipoActual: tipoActual,
    idTipoNuevo: base.idTipoNuevo,
    tipoNuevo: tipoNuevo,
    escenarioOrigen: base.escenarioOrigen,
    candadoResultado: base.candadoResultado,
    conPerdida: base.conPerdida,
    estado: base.estado,
    estadoTexto: estadoTexto,
    resultadoSap: base.resultadoSap,
    idGramajeTipo: idGramajeTipo,
    articulos: articulos,
    familias: familias,
    propuestaAprobada: propuestaAprobada,
    audUsuario: base.audUsuario,
    audFecha: base.audFecha,
    aplicadoPor: base.aplicadoPor,
    aplicadoFecha: base.aplicadoFecha,
  );

  factory PropuestaTipoListadoModel.fromEntity(PropuestaTipoListadoEntity e) =>
      PropuestaTipoListadoModel(
        base: PropuestaTipoModel(
          idPropuestaTipo: e.idPropuestaTipo,
          idPropuesta: e.idPropuesta,
          idGrpFamiliaSap: e.idGrpFamiliaSap,
          gramaje: e.gramaje,
          idTipoActual: e.idTipoActual,
          idTipoNuevo: e.idTipoNuevo,
          escenarioOrigen: e.escenarioOrigen,
          candadoResultado: e.candadoResultado,
          conPerdida: e.conPerdida,
          estado: e.estado,
          resultadoSap: e.resultadoSap,
          audUsuario: e.audUsuario,
          audFecha: e.audFecha,
          aplicadoPor: e.aplicadoPor,
          aplicadoFecha: e.aplicadoFecha,
        ),
        grpFam: e.grpFam,
        tipoActual: e.tipoActual,
        tipoNuevo: e.tipoNuevo,
        estadoTexto: e.estadoTexto,
        idGramajeTipo: e.idGramajeTipo,
        articulos: e.articulos,
        familias: e.familias,
        propuestaAprobada: e.propuestaAprobada,
      );
}

/// Espejo de /price/escenario-tipo/cruce.
class CruceEscenarioModel {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final String tipoReal;
  final String tipoEscenario;
  final int? codigoFamilia;
  final int articulos;
  final int propuestasAbiertas;

  const CruceEscenarioModel({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.codigoFamilia,
    required this.articulos,
    required this.propuestasAbiertas,
  });

  factory CruceEscenarioModel.fromJson(Map<String, dynamic> json) =>
      CruceEscenarioModel(
        idGrpFamiliaSap: _big(json['idGrpFamiliaSap']),
        grpFam: _texto(json['grpFam']),
        gramaje: _decimal(json['gramaje']) ?? 0,
        tipoReal: _texto(json['tipoReal']),
        tipoEscenario: _texto(json['tipoEscenario']),
        codigoFamilia: _decimal(json['codigoFamilia'])?.toInt(),
        articulos: _decimal(json['articulos'])?.toInt() ?? 0,
        propuestasAbiertas: _decimal(json['propuestasAbiertas'])?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'idGrpFamiliaSap': idGrpFamiliaSap.toInt(),
    'grpFam': grpFam,
    'gramaje': gramaje,
    'tipoReal': tipoReal,
    'tipoEscenario': tipoEscenario,
    'codigoFamilia': codigoFamilia,
    'articulos': articulos,
    'propuestasAbiertas': propuestasAbiertas,
  };

  CruceEscenarioEntity toEntity() => CruceEscenarioEntity(
    idGrpFamiliaSap: idGrpFamiliaSap,
    grpFam: grpFam,
    gramaje: gramaje,
    tipoReal: tipoReal,
    tipoEscenario: tipoEscenario,
    codigoFamilia: codigoFamilia,
    articulos: articulos,
    propuestasAbiertas: propuestasAbiertas,
  );

  factory CruceEscenarioModel.fromEntity(CruceEscenarioEntity e) =>
      CruceEscenarioModel(
        idGrpFamiliaSap: e.idGrpFamiliaSap,
        grpFam: e.grpFam,
        gramaje: e.gramaje,
        tipoReal: e.tipoReal,
        tipoEscenario: e.tipoEscenario,
        codigoFamilia: e.codigoFamilia,
        articulos: e.articulos,
        propuestasAbiertas: e.propuestasAbiertas,
      );
}

/// Espejo de /price/propuesta-tipo/aplicar. Solo lectura: nunca se escribe.
class ResultadoAplicarTipoModel {
  final bool simulado;
  final int aplicados;
  final int fallidos;
  final List<DetalleAplicarEntity> detalle;
  final String ambiente;

  const ResultadoAplicarTipoModel({
    required this.simulado,
    required this.aplicados,
    required this.fallidos,
    required this.detalle,
    this.ambiente = '',
  });

  factory ResultadoAplicarTipoModel.fromJson(Map<String, dynamic> json) =>
      ResultadoAplicarTipoModel(
        simulado: _bool(json['simulado']),
        aplicados: _decimal(json['aplicados'])?.toInt() ?? 0,
        fallidos: _decimal(json['fallidos'])?.toInt() ?? 0,
        ambiente: _texto(json['ambiente']).toUpperCase(),
        detalle: [
          for (final d in (json['detalle'] as List?) ?? const [])
            if (d is Map<String, dynamic>) _detalle(d),
        ],
      );

  ResultadoAplicarTipoEntity toEntity() => ResultadoAplicarTipoEntity(
    simulado: simulado,
    aplicados: aplicados,
    fallidos: fallidos,
    detalle: detalle,
    ambiente: ambiente,
  );

  static DetalleAplicarEntity _detalle(Map<String, dynamic> d) =>
      DetalleAplicarEntity(
        idPropuestaTipo: _big(d['idPropuestaTipo']),
        grpFam: _texto(d['grpFam']),
        gramaje: _decimal(d['gramaje']) ?? 0,
        estado: _texto(d['estado']),
        mensaje: _texto(d['mensaje']),
        empresas: [
          for (final e in (d['empresas'] as List?) ?? const [])
            if (e is Map<String, dynamic>)
              EmpresaAplicarEntity(
                empresa: _texto(e['empresa']),
                escritos: _conteo(e['escritos']),
                yaEstaban: _conteo(e['yaEstaban']),
                errores: _conteo(e['errores']),
              ),
        ],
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

/// Las fechas del backend llegan como milisegundos desde epoch o como texto ISO.
DateTime? _fecha(Object? v) => switch (v) {
  null => null,
  num n => DateTime.fromMillisecondsSinceEpoch(n.toInt()),
  _ => DateTime.tryParse('$v'),
};

/// Un conteo que puede llegar como numero o como lista (los errores pueden
/// venir como la lista de mensajes): en ese caso se cuentan.
int _conteo(Object? v) => switch (v) {
  List l => l.length,
  _ => _decimal(v)?.toInt() ?? 0,
};
