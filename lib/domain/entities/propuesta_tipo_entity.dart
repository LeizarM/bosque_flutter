import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Un cambio de tipo de un gramaje incluido en una propuesta de precios (tabla
/// tpr_propuestaTipo). Es una FOTO del escenario al incluirlo: si el escenario
/// cambia despues, la propuesta no se altera. El tipo solo cambia de verdad
/// cuando la propuesta se aprueba y alguien aplica los cambios.
class PropuestaTipoEntity {
  static const int estadoIncluido = 0;
  static const int estadoAplicado = 1;
  static const int estadoAnulado = 2;

  final BigInt idPropuestaTipo;
  final BigInt idPropuesta;
  final BigInt idGrpFamiliaSap;
  final double gramaje;

  /// Tipo real del gramaje al momento de incluir.
  final BigInt idTipoActual;
  final BigInt idTipoNuevo;

  /// Nombre del escenario de donde se copio.
  final String escenarioOrigen;

  /// Resultado del candado de utilidad al incluir (texto corto).
  final String candadoResultado;

  /// El candado dejo algun precio por debajo del costo.
  final bool conPerdida;

  /// 0 incluido, 1 aplicado, 2 anulado.
  final int estado;

  /// Resultado de la escritura en SAP por empresa.
  final String resultadoSap;
  final BigInt audUsuario;
  final DateTime? audFecha;
  final BigInt aplicadoPor;
  final DateTime? aplicadoFecha;

  const PropuestaTipoEntity({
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

  bool get estaIncluido => estado == estadoIncluido;
  bool get estaAplicado => estado == estadoAplicado;
  bool get estaAnulado => estado == estadoAnulado;
}

/// Una fila de /propuesta-tipo/listar o /pendientes: el cambio con los nombres y
/// los conteos que resuelve el backend.
class PropuestaTipoListadoEntity {
  final BigInt idPropuestaTipo;
  final BigInt idPropuesta;
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final BigInt idTipoActual;
  final String tipoActual;
  final BigInt idTipoNuevo;
  final String tipoNuevo;
  final String escenarioOrigen;
  final String candadoResultado;
  final bool conPerdida;
  final int estado;
  final String estadoTexto;
  final String resultadoSap;
  final BigInt idGramajeTipo;

  /// Articulos y familias del grupo que tienen este gramaje.
  final int articulos;
  final int familias;

  /// La propuesta ya fue aprobada: el cambio espera que lo apliquen.
  final bool propuestaAprobada;
  final BigInt audUsuario;
  final DateTime? audFecha;
  final BigInt aplicadoPor;
  final DateTime? aplicadoFecha;

  const PropuestaTipoListadoEntity({
    required this.idPropuestaTipo,
    required this.idPropuesta,
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.idTipoActual,
    required this.tipoActual,
    required this.idTipoNuevo,
    required this.tipoNuevo,
    required this.escenarioOrigen,
    required this.candadoResultado,
    required this.conPerdida,
    required this.estado,
    required this.estadoTexto,
    required this.resultadoSap,
    required this.idGramajeTipo,
    required this.articulos,
    required this.familias,
    required this.propuestaAprobada,
    required this.audUsuario,
    this.audFecha,
    required this.aplicadoPor,
    this.aplicadoFecha,
  });

  bool get estaIncluido => estado == PropuestaTipoEntity.estadoIncluido;
  bool get estaAplicado => estado == PropuestaTipoEntity.estadoAplicado;
  bool get estaAnulado => estado == PropuestaTipoEntity.estadoAnulado;

  String get gramajeLegible => gramajeATexto(gramaje);

  /// «MEDIANO A pasa a LIVIANO»: sin flechas, que no siempre se dibujan.
  String get cambioTexto => '$tipoActual pasa a $tipoNuevo';

  /// El estado para mostrar: el texto del backend, o el del codigo si falta.
  String get estadoLegible =>
      estadoTexto.isNotEmpty
          ? estadoTexto
          : switch (estado) {
            PropuestaTipoEntity.estadoIncluido => 'Incluido',
            PropuestaTipoEntity.estadoAplicado => 'Aplicado',
            PropuestaTipoEntity.estadoAnulado => 'Anulado',
            _ => 'Desconocido',
          };
}

/// Una fila del cruce del escenario (/escenario-tipo/cruce): por cada gramaje
/// cambiado y cada familia con articulos de ese gramaje.
class CruceEscenarioEntity {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final String tipoReal;
  final String tipoEscenario;

  /// Null: articulos que SAP tiene y Bosque no asigna a ninguna familia.
  final int? codigoFamilia;
  final int articulos;

  /// Propuestas por familia Pendientes o En Espera que ya incluyen la familia.
  final int propuestasAbiertas;

  const CruceEscenarioEntity({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.codigoFamilia,
    required this.articulos,
    required this.propuestasAbiertas,
  });

  String get gramajeLegible => gramajeATexto(gramaje);
}

/// Lo que paso en una empresa de SAP al aplicar un cambio.
class EmpresaAplicarEntity {
  final String empresa;
  final int escritos;
  final int yaEstaban;
  final int errores;

  const EmpresaAplicarEntity({
    required this.empresa,
    required this.escritos,
    required this.yaEstaban,
    required this.errores,
  });
}

/// El resultado de un cambio al aplicar.
class DetalleAplicarEntity {
  final BigInt idPropuestaTipo;
  final String grpFam;
  final double gramaje;
  final String estado;
  final String mensaje;
  final List<EmpresaAplicarEntity> empresas;

  const DetalleAplicarEntity({
    required this.idPropuestaTipo,
    required this.grpFam,
    required this.gramaje,
    required this.estado,
    required this.mensaje,
    required this.empresas,
  });

  String get gramajeLegible => gramajeATexto(gramaje);
}

/// La respuesta de /propuesta-tipo/aplicar.
class ResultadoAplicarTipoEntity {
  /// Fue una simulacion: no se escribio nada en SAP ni en Bosque.
  final bool simulado;
  final int aplicados;
  final int fallidos;
  final List<DetalleAplicarEntity> detalle;

  /// El ambiente de SAP que se uso (PRUEBA o PRODUCCION), tambien al simular.
  /// Vacio si el servidor no lo manda.
  final String ambiente;

  const ResultadoAplicarTipoEntity({
    required this.simulado,
    required this.aplicados,
    required this.fallidos,
    required this.detalle,
    this.ambiente = '',
  });
}
