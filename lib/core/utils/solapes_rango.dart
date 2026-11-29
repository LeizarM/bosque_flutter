/// Rangos de gramaje que se pisan entre los tipos de un mismo grupo de familia.
///
/// El catalogo (grupo, tipo) -> rango tiene que dejar que un gramaje caiga en un
/// solo tipo. Cuando dos tipos se pisan, el tipo de ese gramaje es ambiguo. Aqui
/// se detectan esos grupos y se propone una correccion: subir el "Desde" del
/// tipo mas pesado hasta justo despues del "Hasta" del mas liviano.
///
/// Logica pura, sin Flutter ni red: la pantalla le pasa lo que ya cargo. Las
/// comparaciones se hacen en centesimas enteras (la base guarda decimal(16,2)),
/// asi 65,01 contra 65,01 no depende del ruido del double.
library;

import 'package:flutter/foundation.dart';

import 'package:bosque_flutter/core/utils/orden_natural.dart';

/// El rango de un tipo dentro de un grupo.
@immutable
class RangoTipo {
  const RangoTipo({
    required this.idGrpFamiliaSap,
    required this.grupo,
    required this.idTipo,
    required this.tipo,
    required this.min,
    required this.max,
  });

  final int idGrpFamiliaSap;
  final String grupo;
  final int idTipo;
  final String tipo;
  final double min;
  final double max;

  /// Clave natural de la fila del catalogo.
  String get clave => '$idGrpFamiliaSap-$idTipo';

  /// OTROS no cuenta para detectar solapes ni se corrige.
  bool get esOtros => _nombre == 'OTROS';

  /// Posicion entre los tres tipos que se saben ordenar: 0 liviano, 1 mediano,
  /// 2 pesado. Null para cualquier otro nombre (queda en correccion manual).
  int? get peso => switch (_nombre) {
    'LIVIANO' => 0,
    'MEDIANO' => 1,
    'PESADO' => 2,
    _ => null,
  };

  String get _nombre => tipo.trim().toUpperCase();

  RangoTipo conRango(double min, double max) => RangoTipo(
    idGrpFamiliaSap: idGrpFamiliaSap,
    grupo: grupo,
    idTipo: idTipo,
    tipo: tipo,
    min: min,
    max: max,
  );
}

int _c(double x) => (x * 100).round();

/// Dos tipos se pisan si sus rangos comparten algun valor (inclusive: tocarse en
/// un extremo cuenta). Un par con el mismo rango exacto no cuenta: es un grupo
/// de "todos los gramajes" a proposito. OTROS nunca cuenta.
bool rangosSePisan(RangoTipo a, RangoTipo b) {
  if (a.esOtros || b.esOtros) return false;
  if (_c(a.min) == _c(b.min) && _c(a.max) == _c(b.max)) return false;
  return _c(a.min) <= _c(b.max) && _c(b.min) <= _c(a.max);
}

/// Cantidad de pares de [filas] (todas del mismo grupo) que se pisan.
int contarSolapes(List<RangoTipo> filas) {
  var n = 0;
  for (var i = 0; i < filas.length; i++) {
    for (var j = i + 1; j < filas.length; j++) {
      if (rangosSePisan(filas[i], filas[j])) n++;
    }
  }
  return n;
}

/// El cambio propuesto para una fila: solo sube el "Desde", el "Hasta" no se toca.
@immutable
class SugerenciaRango {
  const SugerenciaRango({required this.fila, required this.minNuevo});

  final RangoTipo fila;
  final double minNuevo;

  RangoTipo get nuevo => fila.conRango(minNuevo, fila.max);
}

/// Sugerencias para un grupo. Se ordenan los tipos LIVIANO < MEDIANO < PESADO y,
/// por cada par consecutivo (bajo, alto) que se pisa, el "Desde" del alto pasa a
/// bajo.max + 0,01. Si eso quedaria por encima del "Hasta" del alto, no hay
/// sugerencia y el par se corrige a mano. Un tipo fuera de esos tres nombres (u
/// OTROS) nunca recibe sugerencia.
List<SugerenciaRango> sugerirCorreccion(List<RangoTipo> grupo) {
  final ordenados = [
    for (final f in grupo)
      if (f.peso != null) f,
  ]..sort((a, b) => a.peso!.compareTo(b.peso!));

  final r = <SugerenciaRango>[];
  for (var i = 1; i < ordenados.length; i++) {
    final bajo = ordenados[i - 1];
    final alto = ordenados[i];
    if (!rangosSePisan(bajo, alto)) continue;
    final minNuevo = _c(bajo.max) + 1;
    if (minNuevo <= _c(alto.max)) {
      r.add(SugerenciaRango(fila: alto, minNuevo: minNuevo / 100));
    }
  }
  return r;
}

/// Un grupo con al menos un par de tipos que se pisan.
@immutable
class GrupoARevisar {
  const GrupoARevisar({
    required this.idGrpFamiliaSap,
    required this.grupo,
    required this.filas,
    required this.solapes,
    required this.sugerencias,
  });

  final int idGrpFamiliaSap;
  final String grupo;

  /// Todos los tipos del grupo: liviano, mediano, pesado, el resto por nombre y
  /// OTROS al final.
  final List<RangoTipo> filas;

  /// Pares que se pisan hoy.
  final int solapes;

  /// Vacia cuando ninguna se puede proponer: el grupo queda para corregir a mano.
  final List<SugerenciaRango> sugerencias;

  bool get tieneSugerencia => sugerencias.isNotEmpty;

  /// Pares que seguirian pisandose si se aplican todas las sugerencias.
  int get solapesConSugerencias {
    final nuevo = {for (final s in sugerencias) s.fila.clave: s.nuevo};
    return contarSolapes([for (final f in filas) nuevo[f.clave] ?? f]);
  }

  SugerenciaRango? sugerenciaDe(RangoTipo fila) {
    for (final s in sugerencias) {
      if (s.fila.clave == fila.clave) return s;
    }
    return null;
  }
}

/// Los grupos de [filas] con tipos que se pisan, en orden alfabetico natural.
/// Un grupo con un solo tipo no puede pisarse a si mismo.
List<GrupoARevisar> detectarGruposARevisar(Iterable<RangoTipo> filas) {
  final porGrupo = <int, List<RangoTipo>>{};
  for (final f in filas) {
    porGrupo.putIfAbsent(f.idGrpFamiliaSap, () => []).add(f);
  }

  final r = <GrupoARevisar>[];
  for (final entry in porGrupo.entries) {
    final solapes = contarSolapes(entry.value);
    if (solapes == 0) continue;
    final ordenadas = [...entry.value]..sort((a, b) {
      final c = _posicion(a).compareTo(_posicion(b));
      return c != 0 ? c : compararNatural(a.tipo, b.tipo);
    });
    r.add(
      GrupoARevisar(
        idGrpFamiliaSap: entry.key,
        grupo: entry.value.first.grupo,
        filas: ordenadas,
        solapes: solapes,
        sugerencias: sugerirCorreccion(entry.value),
      ),
    );
  }
  return ordenadosPor<GrupoARevisar>(r, (g) => g.grupo);
}

int _posicion(RangoTipo f) => f.peso ?? (f.esOtros ? 99 : 50);
