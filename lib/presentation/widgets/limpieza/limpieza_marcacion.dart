import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';

/// Pide la observación de una marca. Devuelve null si se cancela.
Future<String?> pedirObservacion(BuildContext context, String? actual) {
  final c = TextEditingController(text: actual ?? '');
  return showDialog<String>(
    context: context,
    builder:
        (ctx) => AlertDialog(
          title: const Text('Observación'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TextField(
              controller: c,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Opcional: qué encontraste o qué falta',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Guardar'),
            ),
          ],
        ),
  );
}

/// Barra de avance «n de m» de un predio.
class AvanceLimpieza extends StatelessWidget {
  const AvanceLimpieza({super.key, required this.estado});

  final MarcacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final total = estado.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          estado.cargando && total == 0
              ? 'Cargando...'
              : '${estado.limpiados} de $total limpiados',
          style: context.numero(fuerte: true, color: cs.onSurface),
        ),
        const SizedBox(height: Esp.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(Esquina.pastilla),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: total == 0 ? 0 : estado.limpiados / total,
            backgroundColor: cs.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

/// Los elementos de un predio. Móvil: tarjetas con interruptor grande.
/// Ancho: tabla con casillas. Lo decide [compacto], que viene del contenedor.
class ElementosPredio extends ConsumerWidget {
  const ElementosPredio({
    super.key,
    required this.predio,
    required this.compacto,
  });

  final PredioEntity predio;
  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = predio.idPredio!;
    final estado = ref.watch(marcacionProvider(id));
    final notifier = ref.read(marcacionProvider(id).notifier);

    Future<void> marcar(DetLimpiezaEntity i, bool v) => notifier.marcar(i, v);
    Future<void> nota(DetLimpiezaEntity i) async {
      final obs = await pedirObservacion(context, i.obs);
      if (obs != null) await notifier.marcar(i, i.limpiado, obs: obs);
    }

    if (estado.cargando && estado.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(Esp.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (estado.errorCarga != null && estado.items.isEmpty) {
      return MensajeError(
        error: estado.errorCarga,
        onReintentar: notifier.cargar,
        compacto: true,
      );
    }
    if (estado.items.isEmpty) {
      return const VacioLimpieza(
        texto: 'Este predio no tiene elementos vigentes hoy.',
      );
    }

    final aviso =
        estado.errorMarca == null
            ? const SizedBox.shrink()
            : NotaDelDato(texto: estado.errorMarca!, tono: TonoNota.aviso);

    if (compacto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          aviso,
          for (final i in estado.items)
            _ElementoTarjeta(
              item: i,
              ocupado: estado.ocupados.contains(i.idElemento),
              onMarcar: (v) => marcar(i, v),
              onNota: () => nota(i),
            ),
        ],
      );
    }

    // Con poco ancho (600 px con el menú abierto, o letra grande) las columnas
    // de hora y observación pasan a una segunda línea bajo el nombre.
    return LayoutBuilder(
      builder: (context, c) {
        final estrecho = c.maxWidth < 400 * escalaTexto(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            aviso,
            const SizedBox(height: Esp.s),
            _EncabezadoTabla(estrecho: estrecho),
            const Divider(height: 1),
            for (final i in estado.items)
              _FilaElemento(
                item: i,
                estrecho: estrecho,
                ocupado: estado.ocupados.contains(i.idElemento),
                onMarcar: (v) => marcar(i, v),
                onNota: () => nota(i),
              ),
          ],
        );
      },
    );
  }
}

String _hora(String? fechaMarcado) =>
    (fechaMarcado != null && fechaMarcado.length >= 16)
        ? fechaMarcado.substring(11, 16)
        : '';

class _ElementoTarjeta extends StatelessWidget {
  const _ElementoTarjeta({
    required this.item,
    required this.ocupado,
    required this.onMarcar,
    required this.onNota,
  });

  final DetLimpiezaEntity item;
  final bool ocupado;
  final ValueChanged<bool> onMarcar;
  final VoidCallback onNota;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final hora = _hora(item.fechaMarcado);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.s),
      color: cs.surfaceContainerLow,
      shape: contornoSuperficie(cs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(Esquina.media),
            onTap: ocupado ? null : () => onMarcar(!item.limpiado),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Esp.l,
                  vertical: Esp.s,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nombreElemento,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: Peso.dato,
                              color: cs.onSurface,
                            ),
                          ),
                          if (item.limpiado && hora.isNotEmpty)
                            Text(
                              'Limpiado a las $hora',
                              style: context.apagado(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Esp.m),
                    ocupado
                        ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                        : Transform.scale(
                          scale: 1.25,
                          child: Switch(
                            value: item.limpiado,
                            onChanged: onMarcar,
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Esp.s, 0, Esp.s, Esp.xs),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: ocupado ? null : onNota,
                  icon: const Icon(Icons.notes_rounded, size: 18),
                  label: Text(
                    (item.obs ?? '').isEmpty ? 'Agregar nota' : 'Editar nota',
                  ),
                ),
              ],
            ),
          ),
          if ((item.obs ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, Esp.m),
              child: Text(item.obs!, style: context.apagado()),
            ),
        ],
      ),
    );
  }
}

const _colCasilla = 96.0;
const _colCasillaCorta = 80.0;
const _colHora = 80.0;
const _colNota = 56.0;

class _EncabezadoTabla extends StatelessWidget {
  const _EncabezadoTabla({required this.estrecho});

  final bool estrecho;

  @override
  Widget build(BuildContext context) {
    final estilo = context.tituloSeccion()?.copyWith(
      fontSize: 11,
      color: context.cs.onSurfaceVariant,
      letterSpacing: 0.4,
    );
    final k = escalaTexto(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.s, horizontal: Esp.s),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('ELEMENTO', style: estilo)),
          SizedBox(
            width: estrecho ? _colCasillaCorta : _colCasilla * k,
            child: Text('LIMPIADO', style: estilo, textAlign: TextAlign.center),
          ),
          if (!estrecho) ...[
            SizedBox(width: _colHora * k, child: Text('HORA', style: estilo)),
            Expanded(flex: 2, child: Text('OBSERVACION', style: estilo)),
          ],
          const SizedBox(width: _colNota),
        ],
      ),
    );
  }
}

class _FilaElemento extends StatelessWidget {
  const _FilaElemento({
    required this.item,
    required this.estrecho,
    required this.ocupado,
    required this.onMarcar,
    required this.onNota,
  });

  final DetLimpiezaEntity item;
  final bool estrecho;
  final bool ocupado;
  final ValueChanged<bool> onMarcar;
  final VoidCallback onNota;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final k = escalaTexto(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: Esp.s),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Esp.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nombreElemento,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: Peso.dato,
                      color: cs.onSurface,
                    ),
                  ),
                  if (estrecho &&
                      (item.limpiado || (item.obs ?? '').isNotEmpty))
                    Text(
                      [
                        if (item.limpiado &&
                            _hora(item.fechaMarcado).isNotEmpty)
                          _hora(item.fechaMarcado),
                        if ((item.obs ?? '').isNotEmpty) item.obs!,
                      ].join(' · '),
                      style: context.apagado(),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: estrecho ? _colCasillaCorta : _colCasilla * k,
            child: Center(
              child:
                  ocupado
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Checkbox(
                        value: item.limpiado,
                        onChanged: (v) => onMarcar(v ?? false),
                      ),
            ),
          ),
          if (!estrecho) ...[
            SizedBox(
              width: _colHora * k,
              child: Text(
                item.limpiado ? _hora(item.fechaMarcado) : '',
                style: context.numero(color: cs.onSurface),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                item.obs ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.apagado(),
              ),
            ),
          ],
          SizedBox(
            width: _colNota,
            child: IconButton(
              tooltip: 'Observación',
              icon: Icon(
                (item.obs ?? '').isEmpty
                    ? Icons.notes_rounded
                    : Icons.edit_note_rounded,
                size: 20,
              ),
              onPressed: ocupado ? null : onNota,
            ),
          ),
        ],
      ),
    );
  }
}

/// Predio de la columna izquierda (ancho): nombre y avance; marca el elegido.
class ItemPredioLista extends ConsumerWidget {
  const ItemPredioLista({
    super.key,
    required this.predio,
    required this.elegido,
    required this.onTap,
  });

  final PredioEntity predio;
  final bool elegido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final estado = ref.watch(marcacionProvider(predio.idPredio!));
    return Material(
      color: elegido ? cs.secondaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(Esquina.chica),
      child: InkWell(
        borderRadius: BorderRadius.circular(Esquina.chica),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                predio.nombre,
                style: TextStyle(
                  fontWeight: Peso.dato,
                  fontSize: 13,
                  color: elegido ? cs.onSecondaryContainer : cs.onSurface,
                ),
              ),
              const SizedBox(height: Esp.s),
              AvanceLimpieza(estado: estado),
            ],
          ),
        ),
      ),
    );
  }
}

/// Acordeón de un predio (móvil): cabecera con avance y los elementos adentro.
class TarjetaPredioMovil extends ConsumerWidget {
  const TarjetaPredioMovil({
    super.key,
    required this.predio,
    required this.abierto,
  });

  final PredioEntity predio;
  final bool abierto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final estado = ref.watch(marcacionProvider(predio.idPredio!));
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.m),
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: abierto,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: Esp.l),
        childrenPadding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.m),
        title: Text(
          predio.nombre,
          style: TextStyle(
            fontWeight: Peso.dato,
            fontSize: 15,
            color: cs.onSurface,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: Esp.s),
          child: AvanceLimpieza(estado: estado),
        ),
        children: [ElementosPredio(predio: predio, compacto: true)],
      ),
    );
  }
}
