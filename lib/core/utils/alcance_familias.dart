/// Alcance de un cambio de precios: que familias y articulos entran segun grupo,
/// tipo, proveedor y gramaje.
///
/// El precio se fija por FAMILIA. Un filtro de articulos (el gramaje) puede
/// dejar una familia a medias: parte de sus articulos dentro y parte fuera. Esa
/// familia es "parcial", y cambiarle el precio cambia tambien a los de fuera.
///
/// Logica pura, sin Flutter ni red: la pantalla le pasa lo que ya cargo.
library;

import 'package:flutter/foundation.dart';

import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';

/// Lo que el alcance necesita saber de una familia.
@immutable
class FamiliaAlcance {
  const FamiliaAlcance({
    required this.codigo,
    required this.grupo,
    required this.tipo,
    required this.proveedor,
  });

  final int codigo;

  /// Nombre del grupo de familia SAP.
  final String grupo;

  /// Tipo de la familia: es el de todos sus articulos.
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

  /// El resultado depende de los articulos (gramaje o parciales) y no solo de
  /// la familia.
  bool get filtraArticulos => tieneGramaje || soloCompletas;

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
/// **Tipo.** El de la familia: todos sus articulos lo comparten, asi que el
/// filtro de tipo decide por la familia y no deja familias parciales.
///
/// **Gramaje.** Un articulo sin gramaje (0) no entra en un filtro por gramaje.
///
/// **Familia sin articulos.** Sin nada que contradiga, entra: solo la deja
/// fuera un filtro de gramaje.
ResultadoAlcance aplicarAlcance({
  required List<FamiliaAlcance> familias,
  required Map<int, List<ArticuloPrecioEntity>> articulosPorFamilia,
  required FiltroAlcance filtro,
}) {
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

    if (tipoBuscado != null && _normal(f.tipo) != tipoBuscado) continue;

    bool entra(ArticuloPrecioEntity a) {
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
      enAlcance = !filtro.tieneGramaje;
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

/// Los tipos que se pueden elegir en el filtro: los de las familias. Con
/// [grupo] solo los de ese grupo. Sin repetidos (sin importar mayusculas) y
/// ordenados.
List<String> tiposDisponibles({
  required List<FamiliaAlcance> familias,
  String? grupo,
}) {
  final grupoN = grupo == null ? null : _normal(grupo);
  final vistos = <String, String>{};
  for (final f in familias) {
    if (grupoN != null && _normal(f.grupo) != grupoN) continue;
    final n = _normal(f.tipo);
    if (n.isNotEmpty) vistos.putIfAbsent(n, () => f.tipo.trim());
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

/// Para comparar nombres: sin espacios de mas y sin importar mayusculas.
String _normal(String s) =>
    s.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
