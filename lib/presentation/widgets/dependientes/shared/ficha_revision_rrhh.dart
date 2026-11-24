import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// dd/mm/aaaa (el locale de la app es fijo en es).
String _fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/'
    '${f.month.toString().padLeft(2, '0')}/${f.year}';

/// Ámbar legible sobre la superficie del tema, en claro y en oscuro.
Color _ambar(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFB26A00);

/// Rojo de "bloqueado", distinto del rojo de error del tema.
Color _rojo(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFEF9A9A)
        : const Color(0xFFC62828);

/// Color e ícono de cada estado de seguimiento de RRHH.
(Color, IconData) estiloEstadoRrhh(BuildContext context, EstadoRrhh estado) {
  final cs = Theme.of(context).colorScheme;
  return switch (estado) {
    EstadoRrhh.revisado => (FichaEstadoActivo.verde(context), Icons.verified),
    EstadoRrhh.pendienteRev => (cs.primary, Icons.hourglass_empty),
    EstadoRrhh.conAlertas => (_ambar(context), Icons.warning_amber_rounded),
    EstadoRrhh.observado => (cs.error, Icons.rate_review_outlined),
    EstadoRrhh.bloqueado => (_rojo(context), Icons.lock_outline),
    EstadoRrhh.desconocido => (cs.onSurfaceVariant, Icons.help_outline),
  };
}

/// Pastilla con el estado de seguimiento de RRHH ("Revisado", "Pendiente
/// rev.", ...). No ocupa lugar si el servidor no mandó el estado.
class EstadoRrhhChip extends StatelessWidget {
  const EstadoRrhhChip({super.key, required this.estado});

  final EstadoRrhh estado;

  @override
  Widget build(BuildContext context) {
    if (estado == EstadoRrhh.desconocido) return const SizedBox.shrink();
    final (color, icono) = estiloEstadoRrhh(context, estado);
    return FichaChip(texto: estado.etiqueta, icono: icono, color: color);
  }
}

/// Franja de revisión de RRHH en la ficha de un trabajador: estado actual y
/// los botones "Marcar como revisado" (R1) y "Observar" (O1).
///
/// La visibilidad la da quien la usa (PermissionWidget btnFichaVerTodos); aquí
/// solo se oculta en la ficha propia. Las reglas (permiso, alertas
/// pendientes, motivo mínimo) las valida p_abm_FichaConfirmacion y su mensaje
/// se muestra tal cual.
class PanelRevisionRrhh extends ConsumerStatefulWidget {
  const PanelRevisionRrhh({super.key, required this.codEmpleado});

  final int codEmpleado;

  @override
  ConsumerState<PanelRevisionRrhh> createState() => _PanelRevisionRrhhState();
}

class _PanelRevisionRrhhState extends ConsumerState<PanelRevisionRrhh> {
  bool _enviando = false;

  Future<void> _aprobar() async {
    final ok = await confirmar(
      context,
      titulo: 'Marcar como revisado',
      detalle:
          'La ficha quedará revisada por RRHH y se levantará la observación '
          'que tenga.',
      textoConfirmar: 'Marcar como revisado',
    );
    if (!ok || !mounted) return;
    await _enviar(aprobar: true);
  }

  Future<void> _observar() async {
    final motivo = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DialogoObservacion(),
    );
    if (motivo == null || !mounted) return;
    await _enviar(aprobar: false, observacion: motivo);
  }

  /// No usa executeABM: el mensaje de éxito es el del SP (O1 tiene variantes
  /// según el trabajador tenga o no usuario sujeto a advertencia).
  Future<void> _enviar({required bool aprobar, String? observacion}) async {
    setState(() => _enviando = true);
    try {
      final mensaje = await ref
          .read(fichaTrabajadorRepositoryProvider)
          .revisarFichaRrhh(
            codEmpleado: widget.codEmpleado,
            aprobar: aprobar,
            observacion: observacion,
          );
      if (!mounted) return;
      ref.invalidate(fichaCompletitudProvider(widget.codEmpleado));
      ref.invalidate(fichaResumenRrhhProvider);
      showSuccessMessage(
        context,
        mensaje.isNotEmpty
            ? mensaje
            : (aprobar ? 'Ficha marcada como revisada.' : 'Observación registrada.'),
      );
    } catch (e) {
      if (!mounted) return;
      showErrorMessage(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final completitud =
        ref.watch(fichaCompletitudProvider(widget.codEmpleado)).valueOrNull;
    if (completitud == null || completitud.estado.esPropia) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final estado = completitud.estado;
    final observacion = estado.observacionRrhh.trim();
    final revisada = estado.fechaRevRrhh;

    final (String texto, Color colorTexto) =
        observacion.isNotEmpty
            ? ('Observado: $observacion', cs.error)
            : revisada != null
            ? ('Revisado el ${_fecha(revisada)}', FichaEstadoActivo.verde(context))
            : ('Pendiente de revisión RRHH', cs.onSurfaceVariant);

    final titulo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FichaInsignia(icono: Icons.fact_check_outlined, lado: 30),
        const SizedBox(width: 8),
        Text(
          'Revisión RRHH',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    final chip = EstadoRrhhChip(estado: estado.estadoRrhh);
    final detalle = Text(
      texto,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: colorTexto,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
    );

    final botones = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        FilledButton.tonalIcon(
          onPressed: _enviando ? null : _aprobar,
          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
          icon:
              _enviando
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.verified_outlined, size: 18),
          label: const Text('Marcar como revisado'),
        ),
        OutlinedButton.icon(
          onPressed: _enviando ? null : _observar,
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.compact,
          ),
          icon: const Icon(Icons.rate_review_outlined, size: 18),
          label: const Text('Observar'),
        ),
      ],
    );

    // Franja compacta: en escritorio todo en una fila; angosta, apilada con
    // poco alto para que las tarjetas de datos queden a la vista.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: FichaPaleta.fondoTarjeta(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 760) {
              return Row(
                children: [
                  titulo,
                  const SizedBox(width: 8),
                  chip,
                  const SizedBox(width: 16),
                  Expanded(child: detalle),
                  const SizedBox(width: 12),
                  botones,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [titulo, chip],
                ),
                const SizedBox(height: 4),
                detalle,
                const SizedBox(height: 6),
                botones,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pide el motivo de la observación. Devuelve el texto o null si se cancela.
/// El mínimo y el máximo los valida el SP; el contador solo orienta.
class _DialogoObservacion extends StatefulWidget {
  const _DialogoObservacion();

  @override
  State<_DialogoObservacion> createState() => _DialogoObservacionState();
}

class _DialogoObservacionState extends State<_DialogoObservacion> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(
        Icons.rate_review_outlined,
        color: Theme.of(context).colorScheme.error,
      ),
      title: const Text('Observar ficha'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'El trabajador verá este motivo como alerta en su ficha y tendrá '
              '1 semana para corregir sus datos.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _texto,
              autofocus: true,
              minLines: 3,
              maxLines: 5,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Motivo de la observación',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _texto.text),
          child: const Text('Observar'),
        ),
      ],
    );
  }
}
