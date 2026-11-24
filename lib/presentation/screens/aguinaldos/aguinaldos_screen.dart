import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_app_bar.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_desktop_view.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_filter_bar.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_mobile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AguinaldosScreen extends ConsumerStatefulWidget {
  const AguinaldosScreen({super.key});

  @override
  ConsumerState<AguinaldosScreen> createState() => _AguinaldosScreenState();
}

class _AguinaldosScreenState extends ConsumerState<AguinaldosScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        final uid = ref.read(userProvider)?.codUsuario ?? 0;
        ref.read(aguinaldoProvider.notifier).generarAguinaldo(uid);
      }
    });
  }

  int get _uid => ref.read(userProvider)?.codUsuario ?? 0;

  @override
  Widget build(BuildContext context) {
    ref.listen<AguinaldoState>(aguinaldoProvider, (prev, next) {
      if (!mounted) return;
      if (prev?.mensajeExito != next.mensajeExito &&
          next.mensajeExito != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.mensajeExito!),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (prev?.mensajeError != next.mensajeError &&
          next.mensajeError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.mensajeError!),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final st = ref.watch(aguinaldoProvider);
    final ntf = ref.read(aguinaldoProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final isDesktop = ResponsiveUtilsBosque.isDesktop(context);

    return Scaffold(
      backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.15),
      appBar: AguinaldosAppBar(st: st, ntf: ntf),
      body: Column(
        children: [
          AguinaldosFilterBar(st: st, ntf: ntf, uid: _uid),
          Expanded(
            child: isDesktop
                ? AguinaldosDesktopView(st: st, ntf: ntf)
                : AguinaldosMobileView(st: st, ntf: ntf),
          ),
        ],
      ),
    );
  }
}
