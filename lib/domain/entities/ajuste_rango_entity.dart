/// Un cambio de rango del catalogo de gramaje (tpr_grupoFamTipoRangoGram): el
/// par (grupo de familia, tipo) pasa a tener el rango [min] - [max].
///
/// Es lo que se manda al backend para ver el impacto de un ajuste y para
/// aplicarlo. El backend busca (o crea) el rango en tpr_RangoGramaje.
class AjusteRangoEntity {
  final BigInt idGrpFamiliaSap;
  final BigInt idTipo;

  /// En g/m2, con a lo sumo dos decimales (decimal(16,2) en la base).
  final double min;
  final double max;

  const AjusteRangoEntity({
    required this.idGrpFamiliaSap,
    required this.idTipo,
    required this.min,
    required this.max,
  });

  /// Clave natural del par, igual que la de la tabla.
  String get clave => '$idGrpFamiliaSap-$idTipo';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AjusteRangoEntity &&
          other.idGrpFamiliaSap == idGrpFamiliaSap &&
          other.idTipo == idTipo &&
          other.min == min &&
          other.max == max;

  @override
  int get hashCode => Object.hash(idGrpFamiliaSap, idTipo, min, max);
}

/// Lo que cambiaria un ajuste para un par (grupo, tipo): rango de hoy y nuevo,
/// cuantas familias y articulos toca y como quedan los rangos que se pisan.
class AjusteRangoImpactoEntity {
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

  /// Articulos cuyo gramaje queda fuera del rango nuevo.
  final int articulosFuera;

  /// Pares de tipos del grupo que se pisan antes y despues del ajuste.
  final int solapesAntes;
  final int solapesDespues;

  const AjusteRangoImpactoEntity({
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

  String get clave => '$idGrpFamiliaSap-$idTipo';

  /// El ajuste dejaria mas pares que se pisan que hoy: el backend lo rechaza.
  bool get empeora => solapesDespues > solapesAntes;
}
