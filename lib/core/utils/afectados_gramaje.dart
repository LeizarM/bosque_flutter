/// Que familias y articulos toca un gramaje de un grupo.
///
/// Lo usa el dialogo de mover un gramaje de tipo para decir, antes de confirmar,
/// cuantos articulos y de que familias se trata. Logica pura: la pantalla le pasa
/// lo que ya cargo.
library;

import 'package:flutter/foundation.dart';

import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';

/// Lo minimo de una familia para este calculo.
typedef FamiliaBasica = ({
  int codigo,
  String proveedor,
  double costoTM,
});

/// Una familia con articulos de ese gramaje.
@immutable
class FamiliaAfectada {
  const FamiliaAfectada({
    required this.codigo,
    required this.proveedor,
    required this.costoTM,
    required this.deEsteGramaje,
    required this.total,
  });

  final int codigo;
  final String proveedor;
  final double costoTM;

  /// Los articulos de la familia que tienen ese gramaje, ordenados por codigo.
  final List<ArticuloPrecioEntity> deEsteGramaje;

  /// Todos los articulos de la familia, sin importar el gramaje.
  final int total;

  /// Los que tiene la familia con otros gramajes. El precio es por familia:
  /// esos se reprecian junto con los de este gramaje.
  int get otros => total - deEsteGramaje.length;
}

/// Las familias de [familias] que tienen articulos de [gramaje], con esos
/// articulos. El gramaje se compara a centesimas, como lo guarda la base; un
/// articulo sin gramaje (0) no cuenta. Ordenadas por codigo de familia.
List<FamiliaAfectada> familiasAfectadas({
  required List<FamiliaBasica> familias,
  required Map<int, List<ArticuloPrecioEntity>> articulosPorFamilia,
  required double gramaje,
}) {
  final clave = (gramaje * 100).round();
  final r = <FamiliaAfectada>[];
  for (final f in familias) {
    final todos = articulosPorFamilia[f.codigo] ?? const <ArticuloPrecioEntity>[];
    final dentro =
        [
          for (final a in todos)
            if (a.gramajeSap > 0 && (a.gramajeSap * 100).round() == clave) a,
        ]..sort((a, b) => a.codArticulo.compareTo(b.codArticulo));
    if (dentro.isEmpty) continue;
    r.add(
      FamiliaAfectada(
        codigo: f.codigo,
        proveedor: f.proveedor,
        costoTM: f.costoTM,
        deEsteGramaje: dentro,
        total: todos.length,
      ),
    );
  }
  r.sort((a, b) => a.codigo.compareTo(b.codigo));
  return r;
}
