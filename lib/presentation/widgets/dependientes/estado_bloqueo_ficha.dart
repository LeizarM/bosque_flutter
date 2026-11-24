import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/menu_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/cronometro_bloqueo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Estado de advertencia/bloqueo de la ficha, tal como lo calcula el servidor
/// (`fichaCompletitudProvider`). No ocupa espacio si no hay advertencia.
///
/// El cronómetro es informativo: al llegar a cero solo vuelve a consultar (el
/// servidor decide si bloquea) y, si la ficha es propia, recarga el menú.
class EstadoBloqueoFicha extends ConsumerWidget {
  const EstadoBloqueoFicha({super.key, required this.codEmpleado});

  final int codEmpleado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado =
        ref.watch(fichaCompletitudProvider(codEmpleado)).valueOrNull?.estado;
    if (estado == null || !estado.tieneAdvertencia) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: CronometroBloqueo(
        segundosRestantes: estado.segundosRestantes,
        estaBloqueado: estado.bloqueado,
        mensaje: estado.mensaje,
        alTerminar: () async {
          ref.invalidate(fichaCompletitudProvider(codEmpleado));
          if (!estado.esPropia) return;
          final codUsuario =
              await ref.read(userProvider.notifier).getCodUsuario();
          if (!context.mounted) return;
          await ref.read(menuProvider.notifier).fetchAndSaveMenu(codUsuario);
        },
      ),
    );
  }
}
