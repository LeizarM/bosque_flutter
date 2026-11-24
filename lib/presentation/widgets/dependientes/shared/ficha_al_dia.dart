import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/menu_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Vuelve a pedir las alertas de la ficha y, si es la del usuario, recarga el
/// menú (el servidor pudo crear o levantar la advertencia / el bloqueo).
///
/// Es un refresco de cortesía: si falla (sin red, widget ya cerrado) no debe
/// tapar el resultado de la operación que ya se guardó.
Future<void> refrescarFichaYMenu(WidgetRef ref, int codEmpleado) async {
  if (codEmpleado <= 0) return;
  try {
    ref.invalidate(fichaCompletitudProvider(codEmpleado));
    if (ref.read(userProvider)?.codEmpleado != codEmpleado) return;
    final codUsuario = await ref.read(userProvider.notifier).getCodUsuario();
    await ref.read(menuProvider.notifier).fetchAndSaveMenu(codUsuario);
  } catch (e) {
    console('No se pudo refrescar la ficha o el menú: $e');
  }
}

/// "Tengo todo al día": el trabajador confirma que sus datos ([tipo]
/// = kConfirmarDomicilio / kConfirmarReferencias) siguen vigentes. Lo valida
/// p_abm_FichaConfirmacion y su mensaje se muestra tal cual, salga bien o mal.
class BotonFichaAlDia extends ConsumerStatefulWidget {
  const BotonFichaAlDia({
    super.key,
    required this.codEmpleado,
    required this.tipo,
  });

  final int codEmpleado;
  final String tipo;

  @override
  ConsumerState<BotonFichaAlDia> createState() => _BotonFichaAlDiaState();
}

class _BotonFichaAlDiaState extends ConsumerState<BotonFichaAlDia> {
  bool _enviando = false;

  Future<void> _confirmar() async {
    setState(() => _enviando = true);
    try {
      final mensaje = await ref
          .read(fichaTrabajadorRepositoryProvider)
          .confirmarFichaAlDia(widget.tipo);
      if (!mounted) return;
      showSuccessMessage(
        context,
        mensaje.isEmpty ? 'Confirmación registrada.' : mensaje,
      );
      await refrescarFichaYMenu(ref, widget.codEmpleado);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: _enviando ? null : _confirmar,
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      icon:
          _enviando
              ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.task_alt, size: 18),
      label: const Text('Tengo todo al día'),
    );
  }
}

/// Alerta de revisión periódica de una sección ([seccion] de f_fichaAlertas)
/// con su botón "Tengo todo al día". Solo se dibuja en la ficha propia y
/// mientras el servidor mande la alerta [codigo].
class FichaAvisoAlDia extends ConsumerWidget {
  const FichaAvisoAlDia({
    super.key,
    required this.codEmpleado,
    required this.codigo,
    required this.tipo,
  });

  final int codEmpleado;
  final String codigo;
  final String tipo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (codEmpleado <= 0) return const SizedBox.shrink();
    final completitud =
        ref.watch(fichaCompletitudProvider(codEmpleado)).valueOrNull;
    final alerta = completitud?.codigo(codigo);
    if (completitud == null || alerta == null || !completitud.estado.esPropia) {
      return const SizedBox.shrink();
    }
    return NotaDelDato(
      texto: alerta.mensaje,
      tono: alerta.esError ? TonoNota.error : TonoNota.aviso,
      icono: Icons.event_repeat,
      accion: BotonFichaAlDia(codEmpleado: codEmpleado, tipo: tipo),
    );
  }
}
