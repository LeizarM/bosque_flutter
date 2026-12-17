import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/incremento_salarial/tab_incremento_haber_view.dart';
import 'package:bosque_flutter/presentation/widgets/incremento_salarial/tab_planilla_retroactiva_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class IncrementoSalarialScreen extends ConsumerStatefulWidget {
  const IncrementoSalarialScreen({super.key});

  @override
  ConsumerState<IncrementoSalarialScreen> createState() =>
      _IncrementoSalarialScreenState();
}

class _IncrementoSalarialScreenState
    extends ConsumerState<IncrementoSalarialScreen> {
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');

  int get _uid => ref.read(userProvider)?.codUsuario ?? 0;

  @override
  Widget build(BuildContext context) {
    ref.listen<IncrementoSalarialState>(incrementoSalarialProvider, (
      prev,
      next,
    ) {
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

    final st = ref.watch(incrementoSalarialProvider);
    final ntf = ref.read(incrementoSalarialProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.15),
        appBar: AppBar(
          toolbarHeight: isMobile ? 42 : kToolbarHeight,
          titleSpacing: isMobile ? 12 : NavigationToolbar.kMiddleSpacing,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.trending_up_rounded,
                color: cs.primary,
                size: isMobile ? 18 : 24,
              ),
              SizedBox(width: isMobile ? 6 : 8),
              Flexible(
                child: Text(
                  isMobile
                      ? 'Incremento'
                      : 'Incremento Salarial y Planilla Retroactiva',
                  overflow: TextOverflow.ellipsis,
                  style:
                      isMobile
                          ? const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          )
                          : null,
                ),
              ),
            ],
          ),
          actions: isMobile
              ? [
                  Tooltip(
                    message:
                        'Gestión ${st.gestion} • Salario Mínimo Nacional Vigente: Bs ${_fmt.format(st.smnActual)}',
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 11,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${st.gestion}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: cs.onSurface,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            width: 1,
                            height: 11,
                            color: cs.outlineVariant,
                          ),
                          Icon(
                            Icons.monetization_on_outlined,
                            size: 12,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'Bs ${_fmt.format(st.smnActual)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: cs.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Recargar datos',
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    onPressed: () => ntf.inicializar(),
                  ),
                  const SizedBox(width: 2),
                ]
              : [
                  // Badge de Salario Mínimo Nacional vigente en tb_parametro
                  Tooltip(
                    message: 'Salario Mínimo Nacional Vigente',
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.monetization_on_outlined,
                            size: 16,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'SMN Vigente: Bs ${_fmt.format(st.smnActual)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: cs.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Gestión vigente (sin selector histórico de gestiones anteriores)
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Gestión ${st.gestion}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Recargar datos',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () => ntf.inicializar(),
                  ),
                  const SizedBox(width: 8),
                ],
          bottom: TabBar(
            tabs:
                isMobile
                    ? const [
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.people_alt_outlined, size: 15),
                            SizedBox(width: 5),
                            Text(
                              '1. Haber Básico',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.table_chart_outlined, size: 15),
                            SizedBox(width: 5),
                            Text(
                              '2. Retroactivo',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ]
                    : const [
                      Tab(
                        icon: Icon(Icons.people_alt_outlined),
                        text: '1. Incremento de Haber Básico',
                      ),
                      Tab(
                        icon: Icon(Icons.table_chart_outlined),
                        text: '2. Planilla Retroactiva (Enero - Abril)',
                      ),
                    ],
          ),
        ),
        body: TabBarView(
          children: [
            TabIncrementoHaberView(st: st, ntf: ntf, uid: _uid),
            TabPlanillaRetroactivaView(st: st, ntf: ntf, uid: _uid),
          ],
        ),
      ),
    );
  }
}

