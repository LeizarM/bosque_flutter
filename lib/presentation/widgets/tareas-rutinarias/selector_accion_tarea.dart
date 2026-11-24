import 'package:bosque_flutter/core/state/accion_tarea_rutinaria_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Elige la acción de una tarea rutinaria (tac_accionTareaRutinaria.idATR).
///
/// Sin acción (`null`) la tarea es una común. Con una acción, el sistema la
/// trata como un flujo propio (arqueo, limpieza de predios, etc.). [habilitado]
/// en false deja el valor visible pero fijo: las tareas que ya tienen una acción
/// especial no se reasignan desde aquí.
class SelectorAccionTarea extends ConsumerWidget {
  final int? valor;
  final ValueChanged<int?> onChanged;
  final bool habilitado;

  const SelectorAccionTarea({
    super.key,
    required this.valor,
    required this.onChanged,
    this.habilitado = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(accionTareaRutinariaProvider);
    // idATR 1 es «- Ninguna -»: es lo mismo que no elegir, no se ofrece aparte.
    final acciones =
        estado.items.where((a) => a.idATR != 1 && a.estado == 1).toList()
          ..sort((a, b) => a.descripcionAccion.compareTo(b.descripcionAccion));
    final actual = acciones.any((a) => a.idATR == valor) ? valor : null;

    return DropdownButtonFormField<int?>(
      value: actual,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Acción de la tarea (opcional)',
        helperText:
            habilitado
                ? 'Déjala vacía para una tarea común.'
                : 'Esta tarea ya tiene una acción y no se cambia desde aquí.',
        border: const OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('Sin acción')),
        for (final a in acciones)
          DropdownMenuItem<int?>(
            value: a.idATR,
            child: Text(a.descripcionAccion, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: habilitado ? onChanged : null,
    );
  }
}
