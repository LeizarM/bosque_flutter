import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:flutter/material.dart';

class AguinaldosAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AguinaldoState st;
  final AguinaldoNotifier ntf;

  const AguinaldosAppBar({super.key, required this.st, required this.ntf});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext ctx) {
    final cs = Theme.of(ctx).colorScheme;
    return AppBar(
      backgroundColor: cs.primary,
      foregroundColor: cs.onPrimary,
      elevation: 0,
      title: Row(
        children: [
          const Icon(Icons.card_giftcard_rounded, size: 20),
          const SizedBox(width: 10),
          const Text(
            'Aguinaldos',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          if (st.totalRegistros > 0) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: cs.onPrimary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${st.totalRegistros}',
                style: TextStyle(
                  fontSize: 11,
                  color: cs.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        Tooltip(
          message: 'Actualizar lista',
          child: IconButton(
            icon: AnimatedRotation(
              turns: st.cargando || st.generando ? 1 : 0,
              duration: const Duration(milliseconds: 600),
              child: const Icon(Icons.refresh_rounded),
            ),
            onPressed: ntf.cargar,
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
