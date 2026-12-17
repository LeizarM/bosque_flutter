/// Foto del costo de un articulo en SAP (tabla tpr_costoArticulo): una fila por
/// (empresa, articulo) con las toneladas y los dolares de su stock al momento
/// del corte. De aqui sale el costo promedio por tipo del escenario.
class CostoArticuloEntity {
  /// Base de SAP de donde salio el articulo.
  final String empresa;
  final String codArticulo;
  final BigInt idGrpFamiliaSap;

  /// Gramaje del articulo en g/m2. Null si SAP no lo trae.
  final double? gramaje;
  final double toneladas;
  final double dolares;

  /// Unidades disponibles (stock menos comprometido).
  final double disponible;

  /// Cuando se tomo la foto.
  final DateTime? fechaCorte;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const CostoArticuloEntity({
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

  /// Costo por tonelada del articulo; null si no hay toneladas.
  double? get costoTon => toneladas > 0 ? dolares / toneladas : null;
}

/// Estado de la foto de costos (/escenario-tipo/corte).
class CorteCostosEntity {
  /// Null: la foto nunca se cargo.
  final DateTime? fechaCorte;
  final int articulos;
  final int filas;
  final int empresas;

  const CorteCostosEntity({
    required this.fechaCorte,
    required this.articulos,
    required this.filas,
    required this.empresas,
  });

  bool get nuncaCargado => fechaCorte == null;

  /// Dias enteros desde el corte hasta [ahora]; null si nunca se cargo.
  int? diasDesde(DateTime ahora) =>
      fechaCorte == null ? null : ahora.difference(fechaCorte!).inDays;

  /// Pasados 7 dias la foto ya no representa el costo de hoy.
  bool estaVieja(DateTime ahora) => (diasDesde(ahora) ?? 0) > 7;
}
