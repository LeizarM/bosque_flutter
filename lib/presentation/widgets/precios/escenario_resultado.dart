/// Bloque "Costo promedio por tipo" del escenario: por grupo y tipo, el costo
/// real contra el del escenario con su diferencia, y las toneladas y articulos
/// que cambian de tipo.
///
/// Escritorio (cajon de 700 px o mas): una tabla por grupo. Telefono: una
/// tarjeta por tipo con las cifras en dos columnas. Solo muestra.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Desde este ancho del cajon el grupo se dibuja como tabla.
const double _anchoParaTabla = 700;

class PanelEscenarioResultado extends StatelessWidget {
  const PanelEscenarioResultado({
    super.key,
    required this.filas,
    required this.colores,
  });

  final List<EscenarioResultadoEntity> filas;
  final ColoresDeTipo colores;

  @override
  Widget build(BuildContext context) {
    final porGrupo = <BigInt, List<EscenarioResultadoEntity>>{};
    for (final f in filas) {
      (porGrupo[f.idGrpFamiliaSap] ??= []).add(f);
    }
    final grupos =
        porGrupo.values.toList()
          ..sort((a, b) => compararNatural(a.first.grpFam, b.first.grpFam));
    for (final g in grupos) {
      g.sort((a, b) => compararNatural(a.tipo, b.tipo));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in grupos.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Esp.m),
            child: _TarjetaGrupo(filas: g, colores: colores),
          ),
      ],
    );
  }
}

class _TarjetaGrupo extends StatelessWidget {
  const _TarjetaGrupo({required this.filas, required this.colores});

  final List<EscenarioResultadoEntity> filas;
  final ColoresDeTipo colores;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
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
          Text(filas.first.grpFam, style: context.tituloSeccion()),
          const SizedBox(height: Esp.s),
          LayoutBuilder(
            builder:
                (context, caja) =>
                    caja.maxWidth >= _anchoParaTabla
                        ? _Tabla(filas: filas, colores: colores)
                        : Column(
                          children: [
                            for (final f in filas)
                              _TarjetaTipo(fila: f, colores: colores),
                          ],
                        ),
          ),
        ],
      ),
    );
  }
}

// Escritorio

class _Tabla extends StatelessWidget {
  const _Tabla({required this.filas, required this.colores});

  final List<EscenarioResultadoEntity> filas;
  final ColoresDeTipo colores;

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
        1: FixedColumnWidth(130),
        2: FixedColumnWidth(150),
        3: FixedColumnWidth(110),
        4: FixedColumnWidth(120),
        5: FixedColumnWidth(190),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde,
          children: const [
            TituloColumna('Tipo'),
            TituloColumna('Artículos', derecha: true),
            TituloColumna('Toneladas', derecha: true),
            TituloColumna('Costo real', derecha: true),
            TituloColumna('Costo escenario', derecha: true),
            TituloColumna('Diferencia', derecha: true),
          ],
        ),
        for (final f in filas)
          TableRow(
            key: ValueKey('resultado-${f.idGrpFamiliaSap}-${f.idTipo}'),
            decoration: borde,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PastillaTipo(tipo: f.tipo, color: colores.de(f.tipo)),
                ),
              ),
              CifraCambio(
                real: fmtEnteroEsc(f.articulosReal),
                escenario: fmtEnteroEsc(f.articulosEscenario),
                fuerte: f.cambia,
              ),
              CifraCambio(
                real: fmtToneladasEsc(f.toneladasReal),
                escenario: fmtToneladasEsc(f.toneladasEscenario),
                fuerte: f.cambia,
              ),
              CeldaNumero(fmtCostoEsc(f.costoReal)),
              CeldaNumero(fmtCostoEsc(f.costoEscenario), fuerte: true),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.xs),
                child: DiferenciaCosto(
                  diferencia: f.diferencia,
                  porcentaje: f.diferenciaPct,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

// Telefono

class _TarjetaTipo extends StatelessWidget {
  const _TarjetaTipo({required this.fila, required this.colores});

  final EscenarioResultadoEntity fila;
  final ColoresDeTipo colores;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Card(
      key: ValueKey('resultado-${fila.idGrpFamiliaSap}-${fila.idTipo}'),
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
                PastillaTipo(tipo: fila.tipo, color: colores.de(fila.tipo)),
                const Spacer(),
                Flexible(
                  child: DiferenciaCosto(
                    diferencia: fila.diferencia,
                    porcentaje: fila.diferenciaPct,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Esp.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Dato(
                    'Costo real',
                    Text(fmtCostoEsc(fila.costoReal), style: context.numero()),
                  ),
                ),
                Expanded(
                  child: _Dato(
                    'Costo escenario',
                    Text(
                      fmtCostoEsc(fila.costoEscenario),
                      style: context.numero(fuerte: true),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Esp.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Dato(
                    'Artículos',
                    CifraCambio(
                      real: fmtEnteroEsc(fila.articulosReal),
                      escenario: fmtEnteroEsc(fila.articulosEscenario),
                      alineacion: MainAxisAlignment.start,
                    ),
                  ),
                ),
                Expanded(
                  child: _Dato(
                    'Toneladas',
                    CifraCambio(
                      real: fmtToneladasEsc(fila.toneladasReal),
                      escenario: fmtToneladasEsc(fila.toneladasEscenario),
                      alineacion: MainAxisAlignment.start,
                    ),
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

class _Dato extends StatelessWidget {
  const _Dato(this.titulo, this.valor);

  final String titulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [Text(titulo, style: context.apagado()), valor],
  );
}
