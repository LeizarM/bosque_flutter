import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/grupo_fam_tipo_rango_gram_entity.dart';

/// Una asignación de gramaje con sus tres descripciones ya resueltas.
///
/// La entity guarda ids (int, no BigInt: así son las columnas de
/// tpr_grupoFamTipoRangoGram); el cruce contra los catálogos se hace una vez, en
/// la pantalla, y la tabla recibe el texto listo.
@immutable
class FilaParametroGramaje {
  const FilaParametroGramaje({
    required this.parametro,
    required this.grupo,
    required this.tipo,
    required this.rango,
  });

  /// La fila tal como vino del backend: es lo que se manda de vuelta al editar
  /// o al eliminar, porque la clave natural viaja adentro.
  final GrupoFamTipoRangoGramEntity parametro;

  final String grupo;
  final String tipo;
  final String rango;

  /// Busqueda de una sola caja sobre las tres descripciones. Sin acentos ni
  /// mayusculas: quien busca "carton" tiene que encontrar "Cartón".
  bool coincideCon(String texto) {
    final buscado = _plano(texto);
    if (buscado.isEmpty) return true;
    return _plano('$grupo $tipo $rango').contains(buscado);
  }

  static String _plano(String texto) {
    const conAcento = 'áàäâãéèëêíìïîóòöôõúùüûñç';
    const sinAcento = 'aaaaaeeeeiiiiooooouuuunc';
    final buffer = StringBuffer();
    for (final letra in texto.toLowerCase().trim().split('')) {
      final i = conAcento.indexOf(letra);
      buffer.write(i >= 0 ? sinAcento[i] : letra);
    }
    return buffer.toString();
  }
}

/// El listado de parámetros de gramaje, en sus dos formas.
///
/// Escritorio: tabla con acciones en línea; móvil: tarjetas con menú contextual.
/// El corte lo decide el [Aire] sobre el ancho del cajón, no `MediaQuery`: en el
/// dashboard el sidebar se come 260 px y la ventana miente. Son cinco columnas
/// sin scroll horizontal; si se agregan más, usar el patrón de TablaLotes
/// (cabecera fija y scroll horizontal controlado), no apretar estas.
class TablaParametrosGramaje extends StatelessWidget {
  const TablaParametrosGramaje({
    super.key,
    required this.filas,
    required this.aire,
    required this.onEditar,
    required this.onEliminar,
    this.gruposARevisar = const <int>{},
    this.onCorregir,
  });

  final List<FilaParametroGramaje> filas;
  final Aire aire;
  final void Function(FilaParametroGramaje fila) onEditar;
  final void Function(FilaParametroGramaje fila) onEliminar;

  /// Ids de los grupos con tipos cuyos rangos se pisan: sus filas llevan la
  /// etiqueta "Revisar" y la accion de corregir.
  final Set<int> gruposARevisar;
  final void Function(FilaParametroGramaje fila)? onCorregir;

  bool _revisar(FilaParametroGramaje f) =>
      onCorregir != null &&
      gruposARevisar.contains(f.parametro.idGrpFamiliaSap);

  @override
  Widget build(BuildContext context) {
    if (aire.esChico) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final fila in filas)
            Padding(
              padding: const EdgeInsets.only(bottom: Esp.s),
              child: _Tarjeta(
                fila: fila,
                onEditar: () => onEditar(fila),
                onEliminar: () => onEliminar(fila),
                onCorregir: _revisar(fila) ? () => onCorregir!(fila) : null,
              ),
            ),
        ],
      );
    }

    // La fecha de auditoria es la primera que se va cuando el cajon aprieta:
    // ayuda, pero no es por lo que alguien entra a esta pantalla.
    final conFecha = aire == Aire.amplio;
    final cs = Theme.of(context).colorScheme;
    // Con la accion de corregir hay un boton mas: se ensancha la columna.
    final anchoAcciones =
        filas.any(_revisar) ? _anchoAcciones + 40 : _anchoAcciones;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Cabecera(conFecha: conFecha, anchoAcciones: anchoAcciones),
        for (var i = 0; i < filas.length; i++)
          Container(
            decoration: BoxDecoration(
              // Franjas alternadas con el contenedor mas bajo del tema: sigue
              // siendo el color del usuario, en claro y en oscuro.
              color: i.isEven ? null : cs.surfaceContainerLow,
              border: Border(
                bottom: BorderSide(color: cs.outlineVariant, width: 0.5),
              ),
            ),
            child: _Fila(
              fila: filas[i],
              conFecha: conFecha,
              anchoAcciones: anchoAcciones,
              onEditar: () => onEditar(filas[i]),
              onEliminar: () => onEliminar(filas[i]),
              onCorregir:
                  _revisar(filas[i]) ? () => onCorregir!(filas[i]) : null,
            ),
          ),
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.conFecha, required this.anchoAcciones});

  final bool conFecha;
  final double anchoAcciones;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final estilo = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: Peso.titulo,
      color: cs.onSurfaceVariant,
      letterSpacing: 0.4,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Esquina.chica),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text('GRUPO DE FAMILIA', style: estilo)),
          Expanded(flex: 3, child: Text('TIPO', style: estilo)),
          Expanded(flex: 3, child: Text('RANGO DE GRAMAJE', style: estilo)),
          if (conFecha)
            Expanded(
              flex: 3,
              child: Text('ÚLTIMA MODIFICACIÓN', style: estilo),
            ),
          SizedBox(
            width: anchoAcciones,
            child: Text('ACCIONES', style: estilo, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.fila,
    required this.conFecha,
    required this.anchoAcciones,
    required this.onEditar,
    required this.onEliminar,
    this.onCorregir,
  });

  final FilaParametroGramaje fila;
  final bool conFecha;
  final double anchoAcciones;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  /// Null cuando el grupo no tiene rangos que se pisen.
  final VoidCallback? onCorregir;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final parametro = fila.parametro;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    fila.grupo,
                    style: tt.bodyMedium?.copyWith(fontWeight: Peso.titulo),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onCorregir != null) ...[
                  const SizedBox(width: Esp.s),
                  const Etiqueta(texto: 'Revisar', tono: TonoEtiqueta.aviso),
                ],
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Etiqueta(texto: fila.tipo),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              parametro.tieneRangoAsignado ? fila.rango : 'Sin rango asignado',
              style: context.numero(fuerte: parametro.tieneRangoAsignado),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (conFecha)
            Expanded(
              flex: 3,
              child: Text(
                parametro.audFechaLegible,
                style: context.apagado(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          SizedBox(
            width: anchoAcciones,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onCorregir != null)
                  IconButton(
                    onPressed: onCorregir,
                    icon: const Icon(Icons.auto_fix_high, size: 20),
                    tooltip: 'Corregir rangos del grupo',
                    visualDensity: VisualDensity.compact,
                  ),
                IconButton(
                  onPressed: onEditar,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Editar rango',
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: onEliminar,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'Eliminar parámetro',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La misma fila en un telefono: tarjeta, sin columnas y con las acciones en un
/// menu contextual, que es lo unico que entra sin scroll horizontal.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.fila,
    required this.onEditar,
    required this.onEliminar,
    this.onCorregir,
  });

  final FilaParametroGramaje fila;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  /// Null cuando el grupo no tiene rangos que se pisen.
  final VoidCallback? onCorregir;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final parametro = fila.parametro;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEditar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fila.grupo,
                      style: tt.bodyLarge?.copyWith(fontWeight: Peso.titulo),
                    ),
                    const SizedBox(height: Esp.s),
                    Wrap(
                      spacing: Esp.s,
                      runSpacing: Esp.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Etiqueta(texto: fila.tipo),
                        Text(
                          parametro.tieneRangoAsignado
                              ? fila.rango
                              : 'Sin rango asignado',
                          style: context.numero(
                            fuerte: parametro.tieneRangoAsignado,
                          ),
                        ),
                        if (onCorregir != null)
                          const Etiqueta(
                            texto: 'Revisar',
                            tono: TonoEtiqueta.aviso,
                          ),
                      ],
                    ),
                    if (parametro.audFecha != null) ...[
                      const SizedBox(height: Esp.xs),
                      Text(
                        'Modificado el ${parametro.audFechaLegible}',
                        style: context.apagado(),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<_AccionFila>(
                tooltip: 'Acciones',
                onSelected: (accion) {
                  switch (accion) {
                    case _AccionFila.editar:
                      onEditar();
                    case _AccionFila.corregir:
                      onCorregir?.call();
                    case _AccionFila.eliminar:
                      onEliminar();
                  }
                },
                itemBuilder:
                    (_) => [
                      const PopupMenuItem(
                        value: _AccionFila.editar,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Editar rango'),
                        ),
                      ),
                      if (onCorregir != null)
                        const PopupMenuItem(
                          value: _AccionFila.corregir,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.auto_fix_high),
                            title: Text('Corregir rangos'),
                          ),
                        ),
                      const PopupMenuItem(
                        value: _AccionFila.eliminar,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.delete_outline),
                          title: Text('Eliminar'),
                        ),
                      ),
                    ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _AccionFila { editar, corregir, eliminar }

/// Los dos botones de accion mas su respiro. Es fijo a proposito: si fuera
/// `Expanded` los iconos se moverian de lugar segun el largo del nombre del
/// grupo, y el ojo los busca siempre en el mismo borde.
const double _anchoAcciones = 96;
