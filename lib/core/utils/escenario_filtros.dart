import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';

/// Los filtros del reporte de articulos del escenario: los usa la pantalla para
/// mostrar y el PDF para imprimir lo mismo que se ve.
///
/// [grupo] vacio es todos los grupos. [busqueda] busca sin distinguir
/// mayusculas en codigo, articulo, familia, grupo y los dos tipos.
/// [soloDisponible] deja solo los que tienen disponible mayor a cero.
List<EscenarioArticuloEntity> filtrarArticulosEscenario(
  Iterable<EscenarioArticuloEntity> articulos, {
  String grupo = '',
  String busqueda = '',
  bool soloDisponible = false,
}) {
  final q = busqueda.trim().toLowerCase();
  return [
    for (final a in articulos)
      if ((grupo.isEmpty || a.grpFam == grupo) &&
          (!soloDisponible || (a.disponible ?? 0) > 0) &&
          (q.isEmpty ||
              '${a.codArticulo} ${a.datoArt} ${a.codigoFamilia} ${a.grpFam} '
                      '${a.tipoReal} ${a.tipoEscenario}'
                  .toLowerCase()
                  .contains(q)))
        a,
  ];
}
