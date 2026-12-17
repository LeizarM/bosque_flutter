import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Un cambio de tipo probado en un escenario (tabla tpr_escenarioTipo): el
/// gramaje de un grupo de familia pasa al tipo [idTipo] solo dentro del
/// escenario [nombre] de [idUsuario]. No toca tpr_gramajeTipo ni SAP.
class EscenarioTipoEntity {
  final BigInt idEscenarioTipo;
  final BigInt idUsuario;
  final String nombre;
  final BigInt idGrpFamiliaSap;
  final double gramaje;
  final BigInt idTipo;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const EscenarioTipoEntity({
    required this.idEscenarioTipo,
    required this.idUsuario,
    required this.nombre,
    required this.idGrpFamiliaSap,
    required this.gramaje,
    required this.idTipo,
    required this.audUsuario,
    this.audFecha,
  });
}

/// Un escenario del usuario con cuantos cambios lleva (/escenarios).
class EscenarioResumenEntity {
  final String nombre;
  final int cambios;
  final DateTime? ultimoCambio;

  const EscenarioResumenEntity({
    required this.nombre,
    required this.cambios,
    required this.ultimoCambio,
  });
}

/// Un gramaje de un grupo que se separa por tipo, con su tipo real y el del
/// escenario (/gramajes).
class EscenarioGramajeEntity {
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

  /// Null si SAP no tiene costo para el gramaje.
  final double? costoTon;

  const EscenarioGramajeEntity({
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

  /// El escenario lo tiene en un tipo distinto del real.
  bool get cambiado => idTipoReal != idTipoEscenario;

  String get gramajeLegible => gramajeATexto(gramaje);
}

/// Costo promedio de un tipo dentro de un grupo, real contra escenario
/// (/resultado).
class EscenarioResultadoEntity {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final BigInt idTipo;
  final String tipo;
  final int articulosReal;
  final int articulosEscenario;
  final double toneladasReal;
  final double toneladasEscenario;

  /// Null: el tipo no tiene toneladas con costo.
  final double? costoReal;
  final double? costoEscenario;
  final double? _diferencia;

  const EscenarioResultadoEntity({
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
    double? diferencia,
  }) : _diferencia = diferencia;

  /// Escenario menos real. Si el servidor no la manda se calcula.
  double? get diferencia =>
      _diferencia ??
      (costoReal == null || costoEscenario == null
          ? null
          : costoEscenario! - costoReal!);

  /// Diferencia contra el costo real, en porcentaje; null si no se puede.
  double? get diferenciaPct {
    final d = diferencia;
    final r = costoReal;
    return d == null || r == null || r == 0 ? null : d / r * 100;
  }

  /// El tipo cambia de articulos o de toneladas con el escenario.
  bool get cambia =>
      articulosReal != articulosEscenario ||
      (toneladasReal - toneladasEscenario).abs() > 0.0005;
}

/// Una fila del reporte de articulos (/articulos): lo del reporte
/// "Precios por tonelada de todos los articulos" mas el tipo real y el del
/// escenario y el costo promedio de cada tipo.
class EscenarioArticuloEntity {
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

  /// Precio de las 12 listas, en orden; null donde la lista no tiene precio.
  final List<double?> precios;

  const EscenarioArticuloEntity({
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

  /// El articulo cambia de tipo en el escenario.
  bool get cambiaDeTipo => tipoReal != tipoEscenario;

  /// Costo promedio del escenario menos el real.
  double? get diferencia =>
      costoPromedioReal == null || costoPromedioEscenario == null
          ? null
          : costoPromedioEscenario! - costoPromedioReal!;
}

/// Un articulo de un gramaje de un grupo (/articulos-gramaje), para ver que hay
/// detras del conteo de la tabla de gramajes.
class EscenarioArticuloGramajeEntity {
  final String codArticulo;
  final String datoArt;

  /// Null: el articulo existe en SAP pero no tiene familia en Bosque.
  final int? codigoFamilia;
  final String grpFam;
  final String tipoReal;
  final String tipoEscenario;
  final double? disponible;
  final double? toneladas;

  const EscenarioArticuloGramajeEntity({
    required this.codArticulo,
    required this.datoArt,
    required this.codigoFamilia,
    required this.grpFam,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.disponible,
    required this.toneladas,
  });

  bool get sinFamilia => codigoFamilia == null;

  /// El articulo cambia de tipo en el escenario.
  bool get cambiaDeTipo => tipoReal != tipoEscenario;
}
