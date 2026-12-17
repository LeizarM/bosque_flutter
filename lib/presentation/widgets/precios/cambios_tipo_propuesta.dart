/// Seccion "Cambios de tipo incluidos" de una propuesta de precios: los cambios
/// de tipo de gramaje que viajan con ella (tpr_propuestaTipo), con el resultado
/// del candado y el estado de cada uno. Quien arma puede quitar un cambio
/// mientras la propuesta siga Pendiente.
///
/// La usan el armado (ultimo paso) y el detalle de la propuesta (donde se
/// aprueba). Sin cambios incluidos no ocupa nada. El tipo no cambia al aprobar:
/// se aplica despues, en Parametros de precios.
///
/// Escritorio (cajon de 700 px o mas): tabla. Telefono: una tarjeta por cambio.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/propuesta_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Desde este ancho del cajon los cambios se dibujan como tabla.
const double _anchoParaTabla = 700;

class CambiosTipoPropuesta extends ConsumerWidget {
  const CambiosTipoPropuesta({
    super.key,
    required this.idPropuesta,
    required this.puedeQuitar,
    this.margen = EdgeInsets.zero,
  });

  final BigInt idPropuesta;

  /// La propuesta sigue Pendiente: se puede quitar un cambio.
  final bool puedeQuitar;

  /// Aire alrededor; solo cuenta cuando hay algo que mostrar.
  final EdgeInsets margen;

  Future<void> _quitar(
    BuildContext context,
    WidgetRef ref,
    PropuestaTipoListadoEntity c,
  ) async {
    final ok = await confirmar(
      context,
      titulo: '¿Quitar el cambio de tipo?',
      detalle:
          '${c.grpFam} ${c.gramajeLegible} g (${c.cambioTexto}) deja de viajar '
          'con esta propuesta. El escenario no se toca.',
      textoConfirmar: 'Quitar',
      destructiva: true,
    );
    if (!ok || !context.mounted) return;
    final hecho = await ref
        .read(propuestaTipoAccionesProvider.notifier)
        .quitar(idPropuesta: idPropuesta, idPropuestaTipo: c.idPropuestaTipo);
    if (hecho && context.mounted) avisar(context, 'Cambio de tipo quitado.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final async = ref.watch(cambiosTipoPropuestaProvider(idPropuesta));
    final estado = ref.watch(propuestaTipoAccionesProvider);

    return async.when(
      // Mientras carga no se reserva lugar: casi siempre no hay cambios.
      loading: () => const SizedBox.shrink(),
      error:
          (e, _) => Padding(
            padding: margen,
            child: MensajeError(
              compacto: true,
              error: e,
              onReintentar:
                  () =>
                      ref.invalidate(cambiosTipoPropuestaProvider(idPropuesta)),
            ),
          ),
      data: (filas) {
        if (filas.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: margen,
          child: Container(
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
                    Icon(Icons.layers_outlined, color: cs.primary, size: 20),
                    const SizedBox(width: Esp.s),
                    Expanded(
                      child: Text(
                        'Cambios de tipo incluidos (${filas.length})',
                        style: context.tituloSeccion(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Esp.xs),
                Text(
                  'El tipo no cambia al aprobar la propuesta: se aplica después, '
                  'en Parámetros de precios, y escribe en SAP.',
                  style: context.apagado(),
                ),
                if (estado.error != null) ...[
                  const SizedBox(height: Esp.s),
                  NotaDelDato(
                    tono: TonoNota.error,
                    texto: estado.error!,
                    accion: IconButton(
                      tooltip: 'Descartar el aviso',
                      visualDensity: VisualDensity.compact,
                      onPressed:
                          () =>
                              ref
                                  .read(propuestaTipoAccionesProvider.notifier)
                                  .descartarError(),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
                const SizedBox(height: Esp.s),
                LayoutBuilder(
                  builder:
                      (context, caja) =>
                          caja.maxWidth >= _anchoParaTabla
                              ? _Tabla(
                                filas: filas,
                                puedeQuitar: puedeQuitar && !estado.ocupado,
                                onQuitar: (c) => _quitar(context, ref, c),
                              )
                              : _Tarjetas(
                                filas: filas,
                                puedeQuitar: puedeQuitar && !estado.ocupado,
                                onQuitar: (c) => _quitar(context, ref, c),
                              ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// El resultado del candado de la inclusion: la perdida va marcada con texto.
Widget _candado(BuildContext context, PropuestaTipoListadoEntity c) {
  final texto =
      c.candadoResultado.isEmpty ? 'Sin revisión' : c.candadoResultado;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (c.conPerdida)
        const Padding(
          padding: EdgeInsets.only(bottom: 2),
          child: Etiqueta(texto: 'Con pérdida', tono: TonoEtiqueta.error),
        ),
      Text(texto, style: context.apagado()),
    ],
  );
}

Widget _estado(PropuestaTipoListadoEntity c) => Etiqueta(
  texto: c.estadoLegible,
  tono:
      c.estaAplicado
          ? TonoEtiqueta.exito
          : c.estaAnulado
          ? TonoEtiqueta.error
          : TonoEtiqueta.neutro,
);

typedef _AlQuitar = void Function(PropuestaTipoListadoEntity c);

class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.filas,
    required this.puedeQuitar,
    required this.onQuitar,
  });

  final List<PropuestaTipoListadoEntity> filas;
  final bool puedeQuitar;
  final _AlQuitar onQuitar;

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
        0: FixedColumnWidth(120),
        1: FixedColumnWidth(80),
        2: FlexColumnWidth(1.2),
        3: FixedColumnWidth(80),
        4: FixedColumnWidth(70),
        5: FlexColumnWidth(1.4),
        6: FixedColumnWidth(96),
        7: FixedColumnWidth(96),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde,
          children: const [
            TituloColumna('Grupo'),
            TituloColumna('Gramaje'),
            TituloColumna('Cambio de tipo'),
            TituloColumna('Artículos', derecha: true),
            TituloColumna('Familias', derecha: true),
            TituloColumna('Candado'),
            TituloColumna('Estado'),
            TituloColumna(''),
          ],
        ),
        for (final c in filas)
          TableRow(
            key: ValueKey('cambio-tipo-${c.idPropuestaTipo}'),
            decoration: borde,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Text(
                  c.grpFam,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text(
                '${c.gramajeLegible} g',
                style: context.numero(fuerte: true),
              ),
              Text(
                c.cambioTexto,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              CeldaNumero(fmtEnteroEsc(c.articulos)),
              CeldaNumero(fmtEnteroEsc(c.familias)),
              Padding(
                padding: const EdgeInsets.only(right: Esp.s),
                child: _candado(context, c),
              ),
              Align(alignment: Alignment.centerLeft, child: _estado(c)),
              Align(
                alignment: Alignment.centerRight,
                child:
                    c.estaIncluido && puedeQuitar
                        ? TextButton.icon(
                          onPressed: () => onQuitar(c),
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 18,
                          ),
                          label: const Text('Quitar'),
                        )
                        : null,
              ),
            ],
          ),
      ],
    );
  }
}

class _Tarjetas extends StatelessWidget {
  const _Tarjetas({
    required this.filas,
    required this.puedeQuitar,
    required this.onQuitar,
  });

  final List<PropuestaTipoListadoEntity> filas;
  final bool puedeQuitar;
  final _AlQuitar onQuitar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final c in filas)
          Card(
            key: ValueKey('cambio-tipo-${c.idPropuestaTipo}'),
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
                        child: Text(
                          '${c.grpFam} ${c.gramajeLegible} g',
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: Peso.titulo,
                          ),
                        ),
                      ),
                      _estado(c),
                    ],
                  ),
                  Text(c.cambioTexto, style: tt.bodyMedium),
                  const SizedBox(height: Esp.xs),
                  Text(
                    '${textoArticulos(c.articulos)} · '
                    '${c.familias == 1 ? '1 familia' : '${c.familias} familias'}',
                    style: context.apagado(),
                  ),
                  const SizedBox(height: Esp.xs),
                  _candado(context, c),
                  if (c.estaIncluido && puedeQuitar)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => onQuitar(c),
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                        label: const Text('Quitar'),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
