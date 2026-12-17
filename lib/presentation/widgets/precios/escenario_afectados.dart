/// Panel "A quién afecta" del escenario de tipos: por cada gramaje cambiado, las
/// familias con articulos de ese gramaje, cuantos articulos tiene cada una y
/// cuantas propuestas abiertas ya la incluyen.
///
/// Escritorio (cajon de 700 px o mas): una tabla por gramaje. Telefono: una
/// tarjeta por gramaje con una linea por familia. Solo muestra.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Desde este ancho del cajon cada gramaje se dibuja como tabla.
const double _anchoParaTabla = 700;

/// El texto de una familia sin codigo: la tiene SAP y Bosque no.
const String textoSinFamiliaAfectada = 'Sin familia en Bosque';

/// Los cambios del cruce agrupados por gramaje, en el orden recibido.
List<List<CruceEscenarioEntity>> agruparCruce(
  List<CruceEscenarioEntity> filas,
) {
  final grupos = <String, List<CruceEscenarioEntity>>{};
  for (final f in filas) {
    (grupos['${f.idGrpFamiliaSap}|${f.gramaje}'] ??= []).add(f);
  }
  return grupos.values.toList();
}

class PanelEscenarioAfectados extends StatelessWidget {
  const PanelEscenarioAfectados({super.key, required this.filas});

  final List<CruceEscenarioEntity> filas;

  @override
  Widget build(BuildContext context) {
    final grupos = agruparCruce(filas);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in grupos.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Esp.m),
            child: _TarjetaGramaje(filas: g),
          ),
      ],
    );
  }
}

class _TarjetaGramaje extends StatelessWidget {
  const _TarjetaGramaje({required this.filas});

  final List<CruceEscenarioEntity> filas;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final p = filas.first;
    final familias = filas.where((f) => f.codigoFamilia != null).length;
    final articulos = filas.fold<int>(0, (s, f) => s + f.articulos);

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
          Text(
            '${p.grpFam} ${p.gramajeLegible} g: ${p.tipoReal} pasa a '
            '${p.tipoEscenario}',
            style: context.tituloSeccion(),
          ),
          Text(
            '${familias == 1 ? '1 familia' : '$familias familias'} · '
            '${textoArticulos(articulos)}',
            style: context.apagado(),
          ),
          const SizedBox(height: Esp.s),
          LayoutBuilder(
            builder:
                (context, caja) =>
                    caja.maxWidth >= _anchoParaTabla
                        ? _Tabla(filas: filas)
                        : _Lista(filas: filas),
          ),
        ],
      ),
    );
  }
}

/// «2 propuestas abiertas» o «Ninguna propuesta»: el aviso de que otra propuesta
/// ya toca esa familia.
Widget _abiertas(CruceEscenarioEntity f) =>
    f.propuestasAbiertas > 0
        ? Etiqueta(
          texto:
              f.propuestasAbiertas == 1
                  ? '1 propuesta abierta'
                  : '${f.propuestasAbiertas} propuestas abiertas',
          tono: TonoEtiqueta.aviso,
        )
        : const Etiqueta(texto: 'Ninguna propuesta');

Widget _familia(BuildContext context, CruceEscenarioEntity f) =>
    f.codigoFamilia == null
        ? const Etiqueta(
          texto: textoSinFamiliaAfectada,
          tono: TonoEtiqueta.aviso,
        )
        : Text(
          'Familia ${f.codigoFamilia}',
          style: context.numero(fuerte: true),
        );

class _Tabla extends StatelessWidget {
  const _Tabla({required this.filas});

  final List<CruceEscenarioEntity> filas;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final borde = BoxDecoration(
      border: Border(
        bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
    );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(),
        1: FixedColumnWidth(120),
        2: FixedColumnWidth(220),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde,
          children: const [
            TituloColumna('Familia'),
            TituloColumna('Artículos', derecha: true),
            TituloColumna('Propuestas abiertas'),
          ],
        ),
        for (final f in filas)
          TableRow(
            key: ValueKey(
              'cruce-${f.idGrpFamiliaSap}-${f.gramaje}-${f.codigoFamilia}',
            ),
            decoration: borde,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _familia(context, f),
                ),
              ),
              CeldaNumero(fmtEnteroEsc(f.articulos)),
              Padding(
                padding: const EdgeInsets.only(left: Esp.s),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _abiertas(f),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.filas});

  final List<CruceEscenarioEntity> filas;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Column(
      children: [
        for (final f in filas)
          Card(
            key: ValueKey(
              'cruce-${f.idGrpFamiliaSap}-${f.gramaje}-${f.codigoFamilia}',
            ),
            elevation: 0,
            margin: const EdgeInsets.only(bottom: Esp.s),
            color: cs.surface,
            shape: contornoSuperficie(cs),
            child: Padding(
              padding: const EdgeInsets.all(Esp.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _familia(context, f),
                        ),
                      ),
                      Text(
                        textoArticulos(f.articulos),
                        style: context.numero(),
                      ),
                    ],
                  ),
                  const SizedBox(height: Esp.xs),
                  Align(alignment: Alignment.centerLeft, child: _abiertas(f)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
