/// Alcance de un cambio de precios: que familias y articulos entran segun grupo,
/// tipo, proveedor y gramaje.
///
/// El precio se fija por FAMILIA. Un filtro de articulos (tipo o gramaje) puede
/// dejar una familia a medias: parte de sus articulos dentro y parte fuera. Esa
/// familia es "parcial", y cambiarle el precio cambia tambien a los de fuera.
///
/// Logica pura, sin Flutter ni red: la pantalla le pasa lo que ya cargo.
library;

import 'package:flutter/foundation.dart';

import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Lo que el alcance necesita saber de una familia.
@immutable
class FamiliaAlcance {
  const FamiliaAlcance({
    required this.codigo,
    required this.grupo,
    required this.tipo,
    required this.proveedor,
    this.idGrupo,
  });

  final int codigo;

  /// Nombre del grupo de familia SAP. El listado de familias no trae el id, asi
  /// que el cruce con tpr_gramajeTipo es por nombre cuando [idGrupo] es null.
  final String grupo;
  final BigInt? idGrupo;

  /// Tipo de la familia: solo cuenta en los grupos sin filas en tpr_gramajeTipo.
  final String tipo;
  final String proveedor;
}

/// Los criterios del panel "Alcance". Todo en null o vacio = sin filtro.
@immutable
class FiltroAlcance {
  const FiltroAlcance({
    this.grupo,
    this.tipo,
    this.proveedores = const <String>{},
    this.gramajeDesde,
    this.gramajeHasta,
    this.soloCompletas = false,
  });

  final String? grupo;
  final String? tipo;

  /// Varios a la vez. SUZANO y SUZANO 2 son dos proveedores distintos: se
  /// comparan por nombre completo, no por prefijo.
  final Set<String> proveedores;

  /// Gramaje exacto: mismo valor en [gramajeDesde] y [gramajeHasta].
  final double? gramajeDesde;
  final double? gramajeHasta;

  /// Descarta las familias parciales.
  final bool soloCompletas;

  /// Hay algun criterio puesto.
  bool get activo =>
      grupo != null ||
      tipo != null ||
      proveedores.isNotEmpty ||
      tieneGramaje ||
      soloCompletas;

  bool get tieneGramaje => gramajeDesde != null || gramajeHasta != null;

  /// El resultado depende de los articulos (tipo por gramaje, rango o parciales)
  /// y no solo de la familia.
  bool get filtraArticulos => tipo != null || tieneGramaje || soloCompletas;

  /// Cada campo con su bandera de limpieza: un null no distingue «no lo toques»
  /// de «quitalo».
  FiltroAlcance copyWith({
    String? grupo,
    String? tipo,
    Set<String>? proveedores,
    double? gramajeDesde,
    double? gramajeHasta,
    bool? soloCompletas,
    bool limpiarGrupo = false,
    bool limpiarTipo = false,
    bool limpiarGramajeDesde = false,
    bool limpiarGramajeHasta = false,
  }) => FiltroAlcance(
    grupo: limpiarGrupo ? null : (grupo ?? this.grupo),
    tipo: limpiarTipo ? null : (tipo ?? this.tipo),
    proveedores: proveedores ?? this.proveedores,
    gramajeDesde:
        limpiarGramajeDesde ? null : (gramajeDesde ?? this.gramajeDesde),
    gramajeHasta:
        limpiarGramajeHasta ? null : (gramajeHasta ?? this.gramajeHasta),
    soloCompletas: soloCompletas ?? this.soloCompletas,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiltroAlcance &&
          other.grupo == grupo &&
          other.tipo == tipo &&
          setEquals(other.proveedores, proveedores) &&
          other.gramajeDesde == gramajeDesde &&
          other.gramajeHasta == gramajeHasta &&
          other.soloCompletas == soloCompletas;

  @override
  int get hashCode => Object.hash(
    grupo,
    tipo,
    Object.hashAllUnordered(proveedores),
    gramajeDesde,
    gramajeHasta,
    soloCompletas,
  );
}

/// Que familias quedaron y cuantos articulos entran.
@immutable
class ResultadoAlcance {
  const ResultadoAlcance({
    required this.familias,
    required this.articulos,
    required this.parciales,
  });

  /// Codigos de las familias en alcance, en el orden en que llegaron.
  final List<int> familias;

  /// Articulos dentro del alcance. En una familia parcial solo cuentan los de
  /// dentro.
  final int articulos;

  /// Solo las parciales: codigo -> articulos dentro y total de la familia.
  final Map<int, ({int dentro, int total})> parciales;

  int get cantidadParciales => parciales.length;
}

/// Aplica [filtro] a [familias].
///
/// **Tipo de un articulo.** Si el grupo de la familia tiene filas en
/// [gramajesTipo], el tipo sale de la fila de SU gramaje (a dos decimales); un
/// gramaje sin fila no tiene tipo y no entra en ningun filtro de tipo. Si el
/// grupo no tiene filas, el tipo es el de la familia.
///
/// **Gramaje.** Un articulo sin gramaje (0) no entra en un filtro por gramaje.
///
/// **Familia sin articulos.** Sin nada que contradiga, entra: solo la dejan
/// fuera un filtro de gramaje, o un filtro de tipo que no se pueda decidir por
/// la familia (grupo con filas) o que sea de otro tipo.
ResultadoAlcance aplicarAlcance({
  required List<FamiliaAlcance> familias,
  required Map<int, List<ArticuloPrecioEntity>> articulosPorFamilia,
  required List<GramajeTipoEntity> gramajesTipo,
  required FiltroAlcance filtro,
}) {
  final porId = <int, Map<int, String>>{};
  final porNombre = <String, Map<int, String>>{};
  for (final r in gramajesTipo) {
    final clave = _claveGramaje(r.gramaje);
    final tipo = _normal(r.tipo);
    (porId[r.idGrpFamiliaSap.toInt()] ??= {})[clave] = tipo;
    (porNombre[_normal(r.grpFam)] ??= {})[clave] = tipo;
  }

  final grupoBuscado = filtro.grupo == null ? null : _normal(filtro.grupo!);
  final tipoBuscado = filtro.tipo == null ? null : _normal(filtro.tipo!);
  final proveedores = {for (final p in filtro.proveedores) _normal(p)};
  final desde = filtro.gramajeDesde;
  final hasta = filtro.gramajeHasta;

  final codigos = <int>[];
  final parciales = <int, ({int dentro, int total})>{};
  var articulosDentro = 0;

  for (final f in familias) {
    if (grupoBuscado != null && _normal(f.grupo) != grupoBuscado) continue;
    if (proveedores.isNotEmpty && !proveedores.contains(_normal(f.proveedor))) {
      continue;
    }

    // Null = el grupo no usa tpr_gramajeTipo: manda el tipo de la familia.
    final tiposDelGrupo =
        (f.idGrupo == null ? null : porId[f.idGrupo!.toInt()]) ??
        porNombre[_normal(f.grupo)];

    bool entra(ArticuloPrecioEntity a) {
      if (tipoBuscado != null) {
        final tipo =
            tiposDelGrupo == null
                ? _normal(f.tipo)
                : tiposDelGrupo[_claveGramaje(a.gramajeSap)];
        if (tipo != tipoBuscado) return false;
      }
      if (desde != null || hasta != null) {
        final g = a.gramajeSap;
        if (g <= 0) return false;
        if (desde != null && g < desde - _tolerancia) return false;
        if (hasta != null && g > hasta + _tolerancia) return false;
      }
      return true;
    }

    final articulos = articulosPorFamilia[f.codigo] ?? const [];
    final dentro = articulos.where(entra).length;
    final total = articulos.length;

    final bool enAlcance;
    if (total > 0) {
      enAlcance = dentro > 0;
    } else {
      enAlcance =
          !filtro.tieneGramaje &&
          (tipoBuscado == null ||
              (tiposDelGrupo == null && _normal(f.tipo) == tipoBuscado));
    }
    if (!enAlcance) continue;

    final parcial = dentro < total;
    if (parcial && filtro.soloCompletas) continue;

    codigos.add(f.codigo);
    articulosDentro += dentro;
    if (parcial) parciales[f.codigo] = (dentro: dentro, total: total);
  }

  return ResultadoAlcance(
    familias: codigos,
    articulos: articulosDentro,
    parciales: parciales,
  );
}

/// Los tipos que se pueden elegir en el filtro: los de las filas de
/// tpr_gramajeTipo y los de las familias de los grupos que no tienen filas.
/// Con [grupo] solo los de ese grupo. Sin repetidos (sin importar mayusculas) y
/// ordenados.
List<String> tiposDisponibles({
  required List<FamiliaAlcance> familias,
  required List<GramajeTipoEntity> gramajesTipo,
  String? grupo,
}) {
  final grupoN = grupo == null ? null : _normal(grupo);
  final gruposConFilas = {for (final r in gramajesTipo) _normal(r.grpFam)};
  final vistos = <String, String>{};
  void agregar(String tipo) {
    final n = _normal(tipo);
    if (n.isNotEmpty) vistos.putIfAbsent(n, () => tipo.trim());
  }

  for (final r in gramajesTipo) {
    if (grupoN == null || _normal(r.grpFam) == grupoN) agregar(r.tipo);
  }
  for (final f in familias) {
    final g = _normal(f.grupo);
    if (!gruposConFilas.contains(g) && (grupoN == null || g == grupoN)) {
      agregar(f.tipo);
    }
  }
  final claves = vistos.keys.toList()..sort();
  return [for (final k in claves) vistos[k]!];
}

/// Los proveedores que se pueden elegir: los de las familias, sin repetidos y
/// ordenados. SUZANO y SUZANO 2 salen como dos.
List<String> proveedoresDisponibles(List<FamiliaAlcance> familias) {
  final vistos = <String, String>{};
  for (final f in familias) {
    final n = _normal(f.proveedor);
    if (n.isNotEmpty) vistos.putIfAbsent(n, () => f.proveedor.trim());
  }
  final claves = vistos.keys.toList()..sort();
  return [for (final k in claves) vistos[k]!];
}

/// Un articulo con gramaje de 0.004 g de diferencia es el mismo gramaje: la
/// base guarda dos decimales.
const double _tolerancia = 0.005;

/// El gramaje a centesimas, como en la base (decimal con dos decimales).
int _claveGramaje(double g) => (g * 100).round();

/// Para comparar nombres: sin espacios de mas y sin importar mayusculas.
String _normal(String s) =>
    s.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
