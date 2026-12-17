/// Bloque "Gramajes" del escenario de tipos: por grupo de familia, cada gramaje
/// con su tipo real y un control para probar otro tipo en el escenario.
///
/// Escritorio (cajon de 700 px o mas): una tabla por grupo con el selector de
/// tipo y "volver" en linea. Telefono: una tarjeta por gramaje con el selector
/// a todo el ancho. Lo cambiado se marca con fondo, icono y la palabra
/// «Cambiado». Aqui no se escribe nada: las acciones salen por callbacks.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/precios/gramajes_tipo_panel.dart';

/// Desde este ancho del cajon el grupo se dibuja como tabla.
const double _anchoParaTabla = 700;

typedef CambiarTipoEscenario =
    void Function(EscenarioGramajeEntity fila, BigInt idTipo);

class PanelEscenarioGramajes extends StatelessWidget {
  const PanelEscenarioGramajes({
    super.key,
    required this.filas,
    required this.tipos,
    required this.colores,
    required this.habilitado,
    required this.onCambiar,
    required this.onVolver,
    required this.onVerArticulos,
  });

  final List<EscenarioGramajeEntity> filas;

  /// Los tipos a elegir, ya ordenados.
  final List<TipoProductoEntity> tipos;
  final ColoresDeTipo colores;

  /// Se puede cambiar: hay un escenario elegido y nada en vuelo.
  final bool habilitado;
  final CambiarTipoEscenario onCambiar;
  final ValueChanged<EscenarioGramajeEntity> onVolver;

  /// Abre la lista de articulos de ese gramaje.
  final ValueChanged<EscenarioGramajeEntity> onVerArticulos;

  @override
  Widget build(BuildContext context) {
    final porGrupo = <BigInt, List<EscenarioGramajeEntity>>{};
    for (final f in filas) {
      (porGrupo[f.idGrpFamiliaSap] ??= []).add(f);
    }
    final grupos =
        porGrupo.values.toList()
          ..sort((a, b) => compararNatural(a.first.grpFam, b.first.grpFam));
    for (final g in grupos) {
      g.sort((a, b) => a.gramaje.compareTo(b.gramaje));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in grupos.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Esp.m),
            child: _TarjetaGrupo(
              filas: g,
              tipos: tipos,
              colores: colores,
              habilitado: habilitado,
              onCambiar: onCambiar,
              onVolver: onVolver,
              onVerArticulos: onVerArticulos,
            ),
          ),
      ],
    );
  }
}

class _TarjetaGrupo extends StatelessWidget {
  const _TarjetaGrupo({
    required this.filas,
    required this.tipos,
    required this.colores,
    required this.habilitado,
    required this.onCambiar,
    required this.onVolver,
    required this.onVerArticulos,
  });

  final List<EscenarioGramajeEntity> filas;
  final List<TipoProductoEntity> tipos;
  final ColoresDeTipo colores;
  final bool habilitado;
  final CambiarTipoEscenario onCambiar;
  final ValueChanged<EscenarioGramajeEntity> onVolver;

  /// Abre la lista de articulos de ese gramaje.
  final ValueChanged<EscenarioGramajeEntity> onVerArticulos;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final grupo = filas.first;
    final cambiados = filas.where((f) => f.cambiado).length;

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(grupo.grpFam, style: context.tituloSeccion()),
          Text(
            '${filas.length} ${filas.length == 1 ? 'gramaje' : 'gramajes'}'
            '${cambiados > 0 ? ' · $cambiados ${cambiados == 1 ? 'cambiado' : 'cambiados'} en el escenario' : ''}',
            style: context.apagado(),
          ),
          const SizedBox(height: Esp.s),
          // La tira de fichas: el gramaje en el color de su tipo del escenario.
          Wrap(
            spacing: Esp.xs,
            runSpacing: Esp.xs,
            children: [
              for (final f in filas)
                Ficha(
                  texto: f.gramajeLegible,
                  color: colores.de(f.tipoEscenario),
                  movido: f.cambiado,
                  tooltip:
                      '${f.gramajeLegible} g · ${f.tipoEscenario}'
                      '${f.cambiado ? ' (real: ${f.tipoReal})' : ''}',
                ),
            ],
          ),
          const SizedBox(height: Esp.m),
          LayoutBuilder(
            builder:
                (context, caja) =>
                    caja.maxWidth >= _anchoParaTabla
                        ? _Tabla(
                          filas: filas,
                          tipos: tipos,
                          colores: colores,
                          habilitado: habilitado,
                          onCambiar: onCambiar,
                          onVolver: onVolver,
                          onVerArticulos: onVerArticulos,
                        )
                        : Column(
                          children: [
                            for (final f in filas)
                              _TarjetaGramaje(
                                fila: f,
                                tipos: tipos,
                                colores: colores,
                                habilitado: habilitado,
                                onCambiar: onCambiar,
                                onVolver: onVolver,
                                onVerArticulos: onVerArticulos,
                              ),
                          ],
                        ),
          ),
        ],
      ),
    );
  }
}

/// El tipo que tiene el gramaje en el escenario, a elegir entre [tipos].
class _SelectorTipo extends StatelessWidget {
  const _SelectorTipo({
    required this.fila,
    required this.tipos,
    required this.habilitado,
    required this.onCambiar,
  });

  final EscenarioGramajeEntity fila;
  final List<TipoProductoEntity> tipos;
  final bool habilitado;
  final CambiarTipoEscenario onCambiar;

  @override
  Widget build(BuildContext context) {
    final hay = tipos.any((t) => t.idTipo == fila.idTipoEscenario);
    return Semantics(
      label: 'Tipo en el escenario, ${fila.gramajeLegible} g',
      child: DropdownButton<BigInt>(
        key: ValueKey('tipo-${fila.idGrpFamiliaSap}-${fila.gramaje}'),
        isExpanded: true,
        isDense: true,
        value: hay ? fila.idTipoEscenario : null,
        hint: Text(fila.tipoEscenario, overflow: TextOverflow.ellipsis),
        onChanged:
            habilitado && tipos.isNotEmpty
                ? (id) {
                  if (id != null && id != fila.idTipoEscenario) {
                    onCambiar(fila, id);
                  }
                }
                : null,
        items: [
          for (final t in tipos)
            DropdownMenuItem(
              value: t.idTipo,
              child: Text(t.nombreLegible, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    );
  }
}

/// La cifra de articulos de un gramaje, tocable: abre la lista de articulos.
class _CifraArticulos extends StatelessWidget {
  const _CifraArticulos({required this.fila, required this.onVer});

  final EscenarioGramajeEntity fila;
  final ValueChanged<EscenarioGramajeEntity> onVer;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Tooltip(
      message: 'Ver los artículos de ${fila.gramajeLegible} g',
      child: InkWell(
        borderRadius: BorderRadius.circular(Esquina.chica),
        onTap: () => onVer(fila),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.list_alt_outlined,
                size: 14,
                color: context.cs.primary,
              ),
              const SizedBox(width: Esp.xs),
              Text(
                fmtEnteroEsc(fila.articulos),
                style: context
                    .numero(color: context.cs.primary)
                    ?.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: context.cs.primary,
                    ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// Escritorio

class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.filas,
    required this.tipos,
    required this.colores,
    required this.habilitado,
    required this.onCambiar,
    required this.onVolver,
    required this.onVerArticulos,
  });

  final List<EscenarioGramajeEntity> filas;
  final List<TipoProductoEntity> tipos;
  final ColoresDeTipo colores;
  final bool habilitado;
  final CambiarTipoEscenario onCambiar;
  final ValueChanged<EscenarioGramajeEntity> onVolver;

  /// Abre la lista de articulos de ese gramaje.
  final ValueChanged<EscenarioGramajeEntity> onVerArticulos;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    BoxDecoration borde({Color? fondo}) => BoxDecoration(
      color: fondo,
      border: Border(
        bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
    );

    return Table(
      columnWidths: const {
        0: FixedColumnWidth(96),
        1: FlexColumnWidth(),
        2: FixedColumnWidth(210),
        3: FixedColumnWidth(110),
        4: FixedColumnWidth(96),
        5: FixedColumnWidth(120),
        6: FixedColumnWidth(48),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde(),
          children: const [
            TituloColumna('Gramaje'),
            TituloColumna('Tipo real'),
            TituloColumna('Tipo en el escenario'),
            TituloColumna('Artículos', derecha: true),
            TituloColumna('Toneladas', derecha: true),
            TituloColumna('Costo / ton', derecha: true),
            TituloColumna(''),
          ],
        ),
        for (final f in filas)
          TableRow(
            key: ValueKey('fila-${f.idGrpFamiliaSap}-${f.gramaje}'),
            decoration: borde(
              fondo:
                  f.cambiado
                      ? cs.primaryContainer.withValues(alpha: 0.35)
                      : null,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Esp.s),
                  child: Ficha(
                    texto: '${f.gramajeLegible} g',
                    color: colores.de(f.tipoEscenario),
                    movido: f.cambiado,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.tipoReal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: Esp.m),
                child: Row(
                  children: [
                    Expanded(
                      child: _SelectorTipo(
                        fila: f,
                        tipos: tipos,
                        habilitado: habilitado,
                        onCambiar: onCambiar,
                      ),
                    ),
                    if (f.cambiado) ...[
                      const SizedBox(width: Esp.xs),
                      const Etiqueta(texto: 'Cambiado'),
                    ],
                  ],
                ),
              ),
              _CifraArticulos(fila: f, onVer: onVerArticulos),
              CeldaNumero(fmtToneladasEsc(f.toneladas)),
              CeldaNumero(fmtCostoEsc(f.costoTon)),
              IconButton(
                tooltip:
                    f.cambiado
                        ? 'Volver a ${f.tipoReal} (real)'
                        : 'Ya está en su tipo real',
                onPressed: habilitado && f.cambiado ? () => onVolver(f) : null,
                icon: const Icon(Icons.undo),
              ),
            ],
          ),
      ],
    );
  }
}

// Telefono

class _TarjetaGramaje extends StatelessWidget {
  const _TarjetaGramaje({
    required this.fila,
    required this.tipos,
    required this.colores,
    required this.habilitado,
    required this.onCambiar,
    required this.onVolver,
    required this.onVerArticulos,
  });

  final EscenarioGramajeEntity fila;
  final List<TipoProductoEntity> tipos;
  final ColoresDeTipo colores;
  final bool habilitado;
  final CambiarTipoEscenario onCambiar;
  final ValueChanged<EscenarioGramajeEntity> onVolver;

  /// Abre la lista de articulos de ese gramaje.
  final ValueChanged<EscenarioGramajeEntity> onVerArticulos;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    return Card(
      key: ValueKey('gramaje-${fila.idGrpFamiliaSap}-${fila.gramaje}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.s),
      color:
          fila.cambiado
              ? cs.primaryContainer.withValues(alpha: 0.35)
              : cs.surface,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Ficha(
                  texto: '${fila.gramajeLegible} g',
                  color: colores.de(fila.tipoEscenario),
                  movido: fila.cambiado,
                ),
                const SizedBox(width: Esp.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Real: ${fila.tipoReal}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: Peso.titulo,
                        ),
                      ),
                      Text(
                        '${textoArticulos(fila.articulos)} · '
                        '${fmtToneladasEsc(fila.toneladas)} t',
                        style: context.apagado(),
                      ),
                      Text(
                        '${fmtCostoEsc(fila.costoTon)} USD por tonelada',
                        style: context.apagado(),
                      ),
                      TextButton.icon(
                        onPressed: () => onVerArticulos(fila),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: Alignment.centerLeft,
                        ),
                        icon: const Icon(Icons.list_alt_outlined, size: 18),
                        label: const Text('Ver artículos'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Esp.s),
            Text('Tipo en el escenario', style: context.apagado()),
            _SelectorTipo(
              fila: fila,
              tipos: tipos,
              habilitado: habilitado,
              onCambiar: onCambiar,
            ),
            if (fila.cambiado)
              Row(
                children: [
                  const Etiqueta(texto: 'Cambiado'),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: habilitado ? () => onVolver(fila) : null,
                    icon: const Icon(Icons.undo, size: 18),
                    label: Text('Volver a ${fila.tipoReal}'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
