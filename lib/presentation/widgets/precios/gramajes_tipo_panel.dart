/// Cuerpo de la seccion "Gramajes por tipo" de Parametros de precios: por grupo
/// de familia, el tipo de papel de cada gramaje (tpr_gramajeTipo).
///
/// Escritorio: una tabla por grupo con las acciones en linea. Telefono: una
/// tarjeta por gramaje con las acciones en un menu. Las dos llevan la misma
/// tira de fichas coloreadas por tipo. Aqui no se escribe nada: las acciones
/// salen por callbacks y la pantalla las ejecuta.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Desde este ancho del cajon el grupo se dibuja como tabla.
const double _anchoParaTabla = 700;

/// Cuantos gramajes sin tipo se listan antes de decir «y N mas».
const int _maxSinTipoVisibles = 12;

typedef CambiarBandera =
    void Function(GramajeTipoEntity fila, {bool? movible, bool? candado});

typedef AgregarGramaje = void Function({BigInt? idGrupo, double? gramaje});

class PanelGramajesTipo extends StatelessWidget {
  const PanelGramajesTipo({
    super.key,
    required this.filas,
    required this.sinTipo,
    required this.ocupado,
    required this.onMover,
    required this.onVolver,
    required this.onBandera,
    required this.onAgregar,
  });

  final List<GramajeTipoEntity> filas;
  final List<GramajeSinTipoEntity> sinTipo;

  /// Hay una escritura en vuelo: los controles quedan apagados.
  final bool ocupado;
  final ValueChanged<GramajeTipoEntity> onMover;
  final ValueChanged<GramajeTipoEntity> onVolver;
  final CambiarBandera onBandera;
  final AgregarGramaje onAgregar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    // Un color por tipo, el mismo en todos los grupos: se asigna por la
    // posicion del nombre entre todos los tipos que aparecen.
    final nombres =
        {
            for (final f in filas) ...[f.tipo, f.tipoBase],
          }.toList()
          ..sort();
    final colores = {
      for (var i = 0; i < nombres.length; i++)
        nombres[i]: colorDeCatalogo(cs, i),
    };

    final porGrupo = <BigInt, List<GramajeTipoEntity>>{};
    for (final f in filas) {
      (porGrupo[f.idGrpFamiliaSap] ??= []).add(f);
    }
    final grupos =
        porGrupo.values.toList()
          ..sort((a, b) => a.first.grpFam.compareTo(b.first.grpFam));
    for (final g in grupos) {
      g.sort((a, b) => a.gramaje.compareTo(b.gramaje));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sinTipo.isNotEmpty)
          _AvisoSinTipo(sinTipo: sinTipo, onAgregar: onAgregar),
        if (grupos.isEmpty)
          const SizedBox(
            height: 200,
            child: MensajeVacio(
              icono: Icons.layers_outlined,
              titulo: 'Ningún grupo usa el tipo por gramaje',
              detalle:
                  'Mientras un grupo no tenga gramajes aquí, sus artículos '
                  'toman el tipo de la familia. Agregue el primero con '
                  '«Agregar gramaje».',
            ),
          )
        else
          for (final g in grupos)
            Padding(
              padding: const EdgeInsets.only(top: Esp.m),
              child: _TarjetaGrupo(
                filas: g,
                colores: colores,
                ocupado: ocupado,
                onMover: onMover,
                onVolver: onVolver,
                onBandera: onBandera,
                onAgregar: onAgregar,
              ),
            ),
      ],
    );
  }
}

/// «Hay gramajes sin tipo»: cada uno es una ficha que abre el alta ya llena.
class _AvisoSinTipo extends StatelessWidget {
  const _AvisoSinTipo({required this.sinTipo, required this.onAgregar});

  final List<GramajeSinTipoEntity> sinTipo;
  final AgregarGramaje onAgregar;

  @override
  Widget build(BuildContext context) {
    final articulos = sinTipo.fold<int>(0, (s, g) => s + g.articulos);
    final visibles = sinTipo.take(_maxSinTipoVisibles).toList();
    final resto = sinTipo.length - visibles.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NotaDelDato(
          tono: TonoNota.aviso,
          texto:
              '${sinTipo.length == 1 ? '1 gramaje no tiene' : '${sinTipo.length} gramajes no tienen'} '
              'tipo ($articulos artículos). Esos artículos no entran en '
              'ningún filtro por tipo. Toque uno para agregarlo.',
        ),
        const SizedBox(height: Esp.s),
        Wrap(
          spacing: Esp.s,
          runSpacing: Esp.xs,
          children: [
            for (final g in visibles)
              ActionChip(
                avatar: const Icon(Icons.add, size: 16),
                label: Text(
                  '${g.grpFam} · ${g.gramajeLegible} g · ${g.articulos} art.',
                ),
                onPressed:
                    () => onAgregar(
                      idGrupo: g.idGrpFamiliaSap,
                      gramaje: g.gramaje,
                    ),
              ),
            if (resto > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Text('y $resto más', style: context.apagado()),
              ),
          ],
        ),
      ],
    );
  }
}

/// Un grupo: nombre, leyenda de tipos, tira de fichas y el detalle por gramaje.
class _TarjetaGrupo extends StatelessWidget {
  const _TarjetaGrupo({
    required this.filas,
    required this.colores,
    required this.ocupado,
    required this.onMover,
    required this.onVolver,
    required this.onBandera,
    required this.onAgregar,
  });

  final List<GramajeTipoEntity> filas;
  final Map<String, ColorDeEstado> colores;
  final bool ocupado;
  final ValueChanged<GramajeTipoEntity> onMover;
  final ValueChanged<GramajeTipoEntity> onVolver;
  final CambiarBandera onBandera;
  final AgregarGramaje onAgregar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final grupo = filas.first;
    final movidos = filas.where((f) => f.movido).length;
    final porTipo = <String, int>{};
    for (final f in filas) {
      porTipo[f.tipo] = (porTipo[f.tipo] ?? 0) + 1;
    }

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(grupo.grpFam, style: context.tituloSeccion()),
                    Text(
                      '${filas.length} ${filas.length == 1 ? 'gramaje' : 'gramajes'}'
                      '${movidos > 0 ? ' · $movidos ${movidos == 1 ? 'movido' : 'movidos'}' : ''}',
                      style: context.apagado(),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Agregar un gramaje a ${grupo.grpFam}',
                onPressed:
                    ocupado
                        ? null
                        : () => onAgregar(idGrupo: grupo.idGrpFamiliaSap),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: Esp.s),
          Wrap(
            spacing: Esp.m,
            runSpacing: Esp.xs,
            children: [
              for (final e in porTipo.entries)
                _PuntoLeyenda(
                  color: colores[e.key]!,
                  texto: '${e.key} (${e.value})',
                ),
            ],
          ),
          const SizedBox(height: Esp.s),
          Wrap(
            spacing: Esp.xs,
            runSpacing: Esp.xs,
            children: [
              for (final f in filas)
                Ficha(
                  texto: f.gramajeLegible,
                  color: colores[f.tipo]!,
                  movido: f.movido,
                  tooltip:
                      '${f.gramajeLegible} g · ${f.tipo}'
                      '${f.movido ? ' (normal: ${f.tipoBase})' : ''}',
                ),
            ],
          ),
          const SizedBox(height: Esp.m),
          LayoutBuilder(
            builder:
                (context, caja) =>
                    caja.maxWidth >= _anchoParaTabla
                        ? _TablaGramajes(
                          filas: filas,
                          colores: colores,
                          ocupado: ocupado,
                          onMover: onMover,
                          onVolver: onVolver,
                          onBandera: onBandera,
                        )
                        : Column(
                          children: [
                            for (final f in filas)
                              _TarjetaGramaje(
                                fila: f,
                                color: colores[f.tipo]!,
                                ocupado: ocupado,
                                onMover: onMover,
                                onVolver: onVolver,
                                onBandera: onBandera,
                              ),
                          ],
                        ),
          ),
        ],
      ),
    );
  }
}

class _PuntoLeyenda extends StatelessWidget {
  const _PuntoLeyenda({required this.color, required this.texto});

  final ColorDeEstado color;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color.fondo,
          shape: BoxShape.circle,
          border: Border.all(color: context.cs.outline, width: 0.5),
        ),
      ),
      const SizedBox(width: Esp.xs),
      Text(texto, style: context.apagado()),
    ],
  );
}

/// El gramaje en una pastilla del color de su tipo. El color no va solo: el
/// tipo esta en el tooltip, en la leyenda y en la fila de abajo.
class Ficha extends StatelessWidget {
  const Ficha({
    super.key,
    required this.texto,
    required this.color,
    this.movido = false,
    this.tooltip,
  });

  final String texto;
  final ColorDeEstado color;

  /// Esta fuera de su tipo normal: lleva el icono de cambio.
  final bool movido;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final ficha = Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m - 2, vertical: 4),
      decoration: BoxDecoration(
        color: color.fondo,
        borderRadius: BorderRadius.circular(Esquina.chica),
        border: Border.all(color: color.texto.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(texto, style: context.numero(fuerte: true, color: color.texto)),
          if (movido) ...[
            const SizedBox(width: 4),
            Icon(Icons.swap_horiz, size: 14, color: color.texto),
          ],
        ],
      ),
    );
    return tooltip == null ? ficha : Tooltip(message: tooltip!, child: ficha);
  }
}

// Escritorio

class _TablaGramajes extends StatelessWidget {
  const _TablaGramajes({
    required this.filas,
    required this.colores,
    required this.ocupado,
    required this.onMover,
    required this.onVolver,
    required this.onBandera,
  });

  final List<GramajeTipoEntity> filas;
  final Map<String, ColorDeEstado> colores;
  final bool ocupado;
  final ValueChanged<GramajeTipoEntity> onMover;
  final ValueChanged<GramajeTipoEntity> onVolver;
  final CambiarBandera onBandera;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final borde = BoxDecoration(
      border: Border(
        bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
    );

    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.only(bottom: Esp.xs),
      child: Text(
        t,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: Peso.titulo,
        ),
      ),
    );

    return Table(
      columnWidths: const {
        0: FixedColumnWidth(96),
        1: FlexColumnWidth(),
        2: FixedColumnWidth(136),
        3: FixedColumnWidth(88),
        4: FixedColumnWidth(88),
        5: FixedColumnWidth(104),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde,
          children: [
            titulo('Gramaje'),
            titulo('Tipo'),
            titulo('Artículos'),
            titulo('Movible'),
            titulo('Candado'),
            titulo(''),
          ],
        ),
        for (final f in filas)
          TableRow(
            decoration: borde,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Ficha(
                  texto: '${f.gramajeLegible} g',
                  color: colores[f.tipo]!,
                  movido: f.movido,
                ),
              ),
              _CeldaTipo(fila: f),
              Text(
                '${f.articulos} art. · ${f.familias} fam.',
                style: context.numero(),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: 'Movible, ${f.gramajeLegible} g',
                  child: Switch(
                    value: f.movible,
                    onChanged: ocupado ? null : (v) => onBandera(f, movible: v),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: 'Candado, ${f.gramajeLegible} g',
                  child: Switch(
                    value: f.candado,
                    onChanged: ocupado ? null : (v) => onBandera(f, candado: v),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip:
                        f.movible
                            ? 'Mover a otro tipo'
                            : 'Márquelo como movible para poder moverlo',
                    onPressed: ocupado || !f.movible ? null : () => onMover(f),
                    icon: const Icon(Icons.swap_horiz),
                  ),
                  IconButton(
                    tooltip:
                        f.movido
                            ? 'Volver a ${f.tipoBase}'
                            : 'Ya está en su tipo normal',
                    onPressed: ocupado || !f.movido ? null : () => onVolver(f),
                    icon: const Icon(Icons.undo),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

/// El tipo vigente y, si esta movido, el normal y el motivo del cambio.
class _CeldaTipo extends StatelessWidget {
  const _CeldaTipo({required this.fila});

  final GramajeTipoEntity fila;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final contenido = Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fila.tipo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium?.copyWith(fontWeight: Peso.titulo),
          ),
          if (fila.movido)
            Text(
              'normal: ${fila.tipoBase}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.apagado(),
            ),
        ],
      ),
    );
    return fila.movido && fila.motivo.isNotEmpty
        ? Tooltip(message: 'Motivo: ${fila.motivo}', child: contenido)
        : contenido;
  }
}

// Telefono

enum _Accion { mover, volver }

class _TarjetaGramaje extends StatelessWidget {
  const _TarjetaGramaje({
    required this.fila,
    required this.color,
    required this.ocupado,
    required this.onMover,
    required this.onVolver,
    required this.onBandera,
  });

  final GramajeTipoEntity fila;
  final ColorDeEstado color;
  final bool ocupado;
  final ValueChanged<GramajeTipoEntity> onMover;
  final ValueChanged<GramajeTipoEntity> onVolver;
  final CambiarBandera onBandera;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;

    return Card(
      key: ValueKey('gramaje-${fila.idGramajeTipo}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.s),
      color: cs.surface,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Esp.m, Esp.s, Esp.xs, Esp.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Ficha(
                  texto: '${fila.gramajeLegible} g',
                  color: color,
                  movido: fila.movido,
                ),
                const SizedBox(width: Esp.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fila.tipo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(fontWeight: Peso.titulo),
                      ),
                      Text(
                        fila.movido
                            ? 'normal: ${fila.tipoBase}'
                            : '${fila.articulos} art. · ${fila.familias} fam.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.apagado(),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<_Accion>(
                  tooltip: 'Acciones del gramaje',
                  enabled: !ocupado && (fila.movible || fila.movido),
                  onSelected:
                      (a) => switch (a) {
                        _Accion.mover => onMover(fila),
                        _Accion.volver => onVolver(fila),
                      },
                  itemBuilder:
                      (_) => [
                        PopupMenuItem(
                          value: _Accion.mover,
                          enabled: fila.movible,
                          child: const Text('Mover a otro tipo'),
                        ),
                        PopupMenuItem(
                          value: _Accion.volver,
                          enabled: fila.movido,
                          child: Text('Volver a ${fila.tipoBase}'),
                        ),
                      ],
                ),
              ],
            ),
            if (fila.movido && fila.motivo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: Esp.m, bottom: Esp.xs),
                child: Text(
                  'Motivo: ${fila.motivo}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.apagado(),
                ),
              ),
            if (fila.movido)
              Padding(
                padding: const EdgeInsets.only(bottom: Esp.xs),
                child: Text(
                  '${fila.articulos} art. · ${fila.familias} fam.',
                  style: context.apagado(),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: _Interruptor(
                    etiqueta: 'Movible',
                    valor: fila.movible,
                    onChanged:
                        ocupado ? null : (v) => onBandera(fila, movible: v),
                  ),
                ),
                Expanded(
                  child: _Interruptor(
                    etiqueta: 'Candado',
                    valor: fila.candado,
                    onChanged:
                        ocupado ? null : (v) => onBandera(fila, candado: v),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Interruptor extends StatelessWidget {
  const _Interruptor({
    required this.etiqueta,
    required this.valor,
    required this.onChanged,
  });

  final String etiqueta;
  final bool valor;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Switch(value: valor, onChanged: onChanged),
      const SizedBox(width: Esp.xs),
      Flexible(
        child: Text(
          etiqueta,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    ],
  );
}
