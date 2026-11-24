import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';

/// Acciones que la pantalla resuelve (diálogos, escrituras, invalidar).
typedef AccionRevision = void Function(RevisionMensualEntity r);

String _porcentaje(RevisionMensualEntity r) => '${r.porcentaje.round()} %';

// ── Ancho: tabla ──────────────────────────────────────────────────────────

const _colNum = 84.0;
const _colPct = 70.0;
const _colEstado = 128.0;
const _colAcc = 152.0;

class TablaRevision extends StatelessWidget {
  const TablaRevision({
    super.key,
    required this.lista,
    required this.onRevisar,
    required this.onDetalle,
    required this.onEliminar,
  });

  final List<RevisionMensualEntity> lista;
  final AccionRevision onRevisar;
  final AccionRevision onDetalle;
  final AccionRevision onEliminar;

  @override
  Widget build(BuildContext context) {
    final k = escalaTexto(context);
    final fijo = (_colNum * 2 + _colPct + _colEstado) * k + _colAcc;
    final minAncho = fijo + 220;
    return LayoutBuilder(
      builder: (context, c) {
        final tabla = SizedBox(
          width: math.max(c.maxWidth, minAncho),
          child: Column(
            children: [
              _Encabezado(k: k),
              const Divider(height: 1),
              for (final r in lista)
                _Fila(
                  r: r,
                  k: k,
                  onRevisar: () => onRevisar(r),
                  onDetalle: () => onDetalle(r),
                  onEliminar: () => onEliminar(r),
                ),
            ],
          ),
        );
        // Con menos ancho que el mínimo la tabla conserva el suyo y se desplaza.
        if (c.maxWidth >= minAncho) return tabla;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: tabla,
        );
      },
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.k});

  final double k;

  @override
  Widget build(BuildContext context) {
    final estilo = context.tituloSeccion()?.copyWith(
      fontSize: 11,
      color: context.cs.onSurfaceVariant,
      letterSpacing: 0.4,
    );
    Widget num(String t, double w) => SizedBox(
      width: w * k,
      child: Text(t, style: estilo, textAlign: TextAlign.end),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.s, horizontal: Esp.s),
      child: Row(
        children: [
          Expanded(child: Text('PREDIO', style: estilo)),
          num('ESPERADOS', _colNum),
          num('CUMPLIDOS', _colNum),
          num('%', _colPct),
          SizedBox(
            width: _colEstado * k,
            child: Text('ESTADO', style: estilo, textAlign: TextAlign.center),
          ),
          const SizedBox(width: _colAcc),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.r,
    required this.k,
    required this.onRevisar,
    required this.onDetalle,
    required this.onEliminar,
  });

  final RevisionMensualEntity r;
  final double k;
  final VoidCallback onRevisar;
  final VoidCallback onDetalle;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    Widget num(String t, double w, {bool fuerte = false}) => SizedBox(
      width: w * k,
      child: Text(
        t,
        textAlign: TextAlign.end,
        style: context.numero(fuerte: fuerte, color: cs.onSurface),
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: Esp.s),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Esp.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.nombrePredio,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: Peso.dato,
                      color: cs.onSurface,
                    ),
                  ),
                  if (r.nombreSucursal.isNotEmpty)
                    Text(r.nombreSucursal, style: context.apagado()),
                  if ((r.obs ?? '').isNotEmpty)
                    Text(
                      r.obs!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.apagado(),
                    ),
                ],
              ),
            ),
          ),
          num('${r.esperados}', _colNum),
          num('${r.cumplidos}', _colNum),
          num(_porcentaje(r), _colPct, fuerte: true),
          SizedBox(
            width: _colEstado * k,
            child: Center(child: InsigniaRevision(estado: r.estado)),
          ),
          SizedBox(
            width: _colAcc,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Revisar',
                  icon: const Icon(Icons.rate_review_outlined, size: 20),
                  onPressed: onRevisar,
                ),
                IconButton(
                  tooltip: 'Ver detalle',
                  icon: const Icon(Icons.visibility_outlined, size: 20),
                  onPressed: onDetalle,
                ),
                IconButton(
                  tooltip: 'Eliminar revisión',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: r.idRevision == null ? null : cs.error,
                  ),
                  onPressed: r.idRevision == null ? null : onEliminar,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Móvil: tarjetas ───────────────────────────────────────────────────────

class TarjetaRevisionMovil extends StatelessWidget {
  const TarjetaRevisionMovil({
    super.key,
    required this.r,
    required this.onRevisar,
    required this.onDetalle,
    required this.onEliminar,
  });

  final RevisionMensualEntity r;
  final VoidCallback onRevisar;
  final VoidCallback onDetalle;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.m),
      color: cs.surface,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.all(Esp.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.nombrePredio,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: Peso.dato,
                          color: cs.onSurface,
                        ),
                      ),
                      if (r.nombreSucursal.isNotEmpty)
                        Text(r.nombreSucursal, style: context.apagado()),
                    ],
                  ),
                ),
                const SizedBox(width: Esp.s),
                PopupMenuButton<String>(
                  tooltip: 'Más acciones',
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected:
                      (v) => v == 'detalle' ? onDetalle() : onEliminar(),
                  itemBuilder:
                      (_) => [
                        const PopupMenuItem(
                          value: 'detalle',
                          child: Text('Ver detalle'),
                        ),
                        if (r.idRevision != null)
                          const PopupMenuItem(
                            value: 'eliminar',
                            child: Text('Eliminar revisión'),
                          ),
                      ],
                ),
              ],
            ),
            const SizedBox(height: Esp.m),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _porcentaje(r),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: Peso.dato,
                    fontFeatures: cifrasTabulares,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(width: Esp.m),
                Expanded(
                  child: Text(
                    '${r.cumplidos} de ${r.esperados} limpiezas',
                    style: context.apagado(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Esp.s),
            ClipRRect(
              borderRadius: BorderRadius.circular(Esquina.pastilla),
              child: LinearProgressIndicator(
                minHeight: 6,
                value:
                    r.esperados == 0
                        ? 0
                        : (r.cumplidos / r.esperados).clamp(0, 1),
                backgroundColor: cs.surfaceContainerHighest,
              ),
            ),
            if ((r.obs ?? '').isNotEmpty) ...[
              const SizedBox(height: Esp.s),
              Text(r.obs!, style: context.apagado()),
            ],
            const SizedBox(height: Esp.m),
            Wrap(
              spacing: Esp.m,
              runSpacing: Esp.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InsigniaRevision(estado: r.estado),
                FilledButton.tonalIcon(
                  onPressed: onRevisar,
                  icon: const Icon(Icons.rate_review_outlined, size: 18),
                  label: const Text('Revisar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Diálogo de revisión ───────────────────────────────────────────────────

/// Devuelve true si la revisión se guardó.
Future<bool?> mostrarDialogoRevision(
  BuildContext context, {
  required bool compacto,
  required RevisionMensualEntity revision,
  BigInt? idBitTarea,
}) => mostrarFormularioLimpieza<bool>(
  context,
  compacto: compacto,
  builder:
      (_) => _FormularioRevision(revision: revision, idBitTarea: idBitTarea),
);

class _FormularioRevision extends ConsumerStatefulWidget {
  const _FormularioRevision({required this.revision, this.idBitTarea});

  final RevisionMensualEntity revision;

  /// Ocurrencia mensual del revisor; null si se entra sin tarea.
  final BigInt? idBitTarea;

  @override
  ConsumerState<_FormularioRevision> createState() =>
      _FormularioRevisionState();
}

class _FormularioRevisionState extends ConsumerState<_FormularioRevision> {
  late int _estado =
      widget.revision.estado == RevisionMensualEntity.pendiente
          ? RevisionMensualEntity.aprobado
          : widget.revision.estado;
  late final _obs = TextEditingController(text: widget.revision.obs ?? '');
  bool _ocupado = false;

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final r = widget.revision;
    setState(() => _ocupado = true);
    final ok = await ejecutarEscritura(
      context,
      () => ref
          .read(limpiezaRepoProvider)
          .registrarRevision(
            idRevision: r.idRevision,
            idPredio: r.idPredio,
            anio: r.anio,
            mes: r.mes,
            estado: _estado,
            obs: _obs.text,
            idBitTarea: widget.idBitTarea,
          ),
      exito: 'Revisión registrada',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _ocupado = false);
    }
  }

  Widget _opcion(int valor, String texto) {
    final sel = _estado == valor;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: sel ? context.cs.primary : context.cs.onSurfaceVariant,
      ),
      title: Row(
        children: [
          Icon(iconoRevision(valor), size: 18),
          const SizedBox(width: Esp.s),
          Flexible(child: Text(texto)),
        ],
      ),
      onTap: _ocupado ? null : () => setState(() => _estado = valor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.revision;
    return MarcoFormulario(
      titulo: 'Revisar ${r.nombrePredio}',
      ocupado: _ocupado,
      onGuardar: _guardar,
      children: [
        Text(
          '${mesesLimpieza[(r.mes - 1).clamp(0, 11)]} ${r.anio}: '
          '${r.cumplidos} de ${r.esperados} limpiezas (${_porcentaje(r)}).',
          style: context.apagado(),
        ),
        const SizedBox(height: Esp.m),
        _opcion(RevisionMensualEntity.aprobado, 'Aprobado'),
        _opcion(RevisionMensualEntity.observado, 'Observado'),
        const SizedBox(height: Esp.s),
        TextField(
          controller: _obs,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Observación (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

// ── Detalle del predio en el mes ──────────────────────────────────────────

Future<void> mostrarDetallePredio(
  BuildContext context, {
  required bool compacto,
  required RevisionMensualEntity revision,
}) {
  final contenido = DetallePredioMes(revision: revision);
  if (compacto) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.85,
            child: contenido,
          ),
    );
  }
  return showDialog<void>(
    context: context,
    builder:
        (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Esquina.media),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
            ),
            child: contenido,
          ),
        ),
  );
}

class DetallePredioMes extends ConsumerWidget {
  const DetallePredioMes({super.key, required this.revision});

  final RevisionMensualEntity revision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = revision;
    final key = (idPredio: r.idPredio, anio: r.anio, mes: r.mes);
    final limpiezas = ref.watch(limpiezasPredioMesProvider(key));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Esp.xl, Esp.l, Esp.s, Esp.s),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${r.nombrePredio} · ${mesesLimpieza[(r.mes - 1).clamp(0, 11)]} ${r.anio}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: limpiezas.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => MensajeError(
                  error: e,
                  compacto: true,
                  onReintentar:
                      () => ref.invalidate(limpiezasPredioMesProvider(key)),
                ),
            data:
                (lista) =>
                    lista.isEmpty
                        ? const VacioLimpieza(
                          texto: 'No hay limpiezas registradas en este mes.',
                        )
                        : ListView(
                          children: [
                            for (final l in lista)
                              ExpansionTile(
                                shape: const Border(),
                                collapsedShape: const Border(),
                                title: Text(
                                  fechaCorta(l.fecha),
                                  style: context.numero(fuerte: true),
                                ),
                                subtitle: Text(
                                  '${l.elementosLimpiados} elementos limpiados'
                                  '${(l.obs ?? '').isEmpty ? '' : ' · ${l.obs}'}',
                                  style: context.apagado(),
                                ),
                                children: [
                                  _ElementosDeLimpieza(id: l.idLimpieza!),
                                ],
                              ),
                          ],
                        ),
          ),
        ),
      ],
    );
  }
}

class _ElementosDeLimpieza extends ConsumerWidget {
  const _ElementosDeLimpieza({required this.id});

  final BigInt id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    return ref
        .watch(detalleLimpiezaProvider(id))
        .when(
          loading:
              () => const Padding(
                padding: EdgeInsets.all(Esp.l),
                child: Center(child: CircularProgressIndicator()),
              ),
          error: (e, _) => MensajeError(error: e, compacto: true),
          data:
              (lista) => Column(
                children: [
                  for (final d in lista)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        d.limpiado
                            ? Icons.check_circle_outline
                            : Icons.radio_button_unchecked,
                        color: d.limpiado ? cs.primary : cs.onSurfaceVariant,
                      ),
                      title: Text(d.nombreElemento),
                      subtitle: (d.obs ?? '').isEmpty ? null : Text(d.obs!),
                      trailing:
                          (d.fechaMarcado != null &&
                                  d.fechaMarcado!.length >= 16)
                              ? Text(
                                d.fechaMarcado!.substring(11, 16),
                                style: context.numero(),
                              )
                              : null,
                    ),
                ],
              ),
        );
  }
}
