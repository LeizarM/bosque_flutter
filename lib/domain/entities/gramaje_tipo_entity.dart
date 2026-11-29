/// Tipo de papel de cada gramaje de un grupo de familia SAP (tabla
/// tpr_gramajeTipo): una fila por (grupo, gramaje).
///
/// Un grupo con filas aqui toma el tipo de cada articulo de su gramaje; uno sin
/// filas sigue usando el tipo de la familia.
class GramajeTipoEntity {
  /// PK identity de la tabla.
  final BigInt idGramajeTipo;
  final BigInt idGrpFamiliaSap;

  /// Nombre del grupo, resuelto por el backend (igual al que trae el listado
  /// de familias).
  final String grpFam;

  /// Gramaje en g/m2, con a lo sumo dos decimales.
  final double gramaje;

  /// Tipo vigente (puede ser distinto del normal si el gramaje esta movido).
  final BigInt idTipo;
  final String tipo;

  /// Tipo normal del gramaje: al que vuelve con "Volver".
  final BigInt idTipoBase;
  final String tipoBase;

  /// El tipo vigente es distinto del normal.
  final bool movido;

  /// Se puede pasar a otro tipo.
  final bool movible;

  /// Al mover se revisa que el costo real con IVA/IT no supere el precio de la
  /// lista mas baja.
  final bool candado;

  final String motivo;
  final int estado;

  /// Articulos y familias activas del grupo que tienen este gramaje.
  final int articulos;
  final int familias;

  final BigInt audUsuario;
  final DateTime? audFecha;

  const GramajeTipoEntity({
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

  /// "90" o "90,5": sin decimales cuando el gramaje es entero.
  String get gramajeLegible => gramajeATexto(gramaje);
}

/// Un gramaje con articulos en un grupo que ya usa tpr_gramajeTipo, pero sin
/// fila propia: sus articulos no tienen tipo hasta que se agregue.
class GramajeSinTipoEntity {
  final BigInt idGrpFamiliaSap;
  final String grpFam;
  final double gramaje;
  final int articulos;
  final int familias;

  const GramajeSinTipoEntity({
    required this.idGrpFamiliaSap,
    required this.grpFam,
    required this.gramaje,
    required this.articulos,
    required this.familias,
  });

  String get gramajeLegible => gramajeATexto(gramaje);
}

/// Revision del candado de un gramaje para una lista de precios activa: el
/// precio mas bajo de las familias que tienen ese gramaje contra su costo real
/// por tonelada con IVA/IT.
class CandadoListaEntity {
  final int vpp;
  final String nombrePrecio;
  final double precioMasBajo;

  /// Null cuando SAP no tiene costo (sin stock): no hay nada que comparar.
  final double? costoTon;
  final double? costoConIvaIt;
  final double? holgura;

  /// El costo con impuestos no supera el precio. Sin costo cuenta como ok.
  final bool ok;

  /// Familias con precio en esa lista.
  final int familias;

  /// Codigo de la familia que cobra ese precio mas bajo. Null si el backend no lo manda.
  final int? familiaMasBarata;

  const CandadoListaEntity({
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

  bool get sinCosto => costoTon == null;
}

/// Gramaje como texto de pantalla: "90" y "90,5" (coma decimal), sin ceros de
/// relleno.
String gramajeATexto(double g) {
  final entero = g == g.roundToDouble();
  final texto = entero ? g.toStringAsFixed(0) : g.toStringAsFixed(2);
  return (entero ? texto : texto.replaceFirst(RegExp(r'0+$'), '')).replaceAll(
    '.',
    ',',
  );
}
