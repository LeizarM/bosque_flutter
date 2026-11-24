import 'package:bosque_flutter/core/state/anticipo_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/alerta_descanso_entity.dart';
import 'package:bosque_flutter/presentation/widgets/anticipos/anticipos_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlertaDescansoCard extends ConsumerStatefulWidget {
  const AlertaDescansoCard({super.key});

  @override
  ConsumerState<AlertaDescansoCard> createState() => _AlertaDescansoCardState();
}

class _AlertaDescansoCardState extends ConsumerState<AlertaDescansoCard> {
  bool _expandido = true;

  @override
  Widget build(BuildContext context) {
    final emp = ref.watch(codEmpresaAnticiposProvider);
    final state = ref.watch(alertaDescansoProvider(emp));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    // Si no hay nadie en descanso, no ocupa espacio
    if (state.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final criticos = state.items.where((e) => e.esCritico).length;
    final normales = state.items.length - criticos;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: colorScheme.surfaceContainer,
        border: Border.all(
          color: (criticos > 0 ? Colors.red : Colors.amber.shade700).withValues(
            alpha: 0.35,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            child: Row(
              children: [
                Icon(
                  Icons.pause_circle_filled_rounded,
                  size: 20,
                  color:
                      criticos > 0
                          ? Colors.red.shade600
                          : Colors.amber.shade700,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'PERSONAL EN DESCANSO LABORAL',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: isDark ? Colors.white : Colors.grey.shade900,
                        ),
                      ),
                      if (criticos > 0)
                        _BadgePill(
                          label: '$criticos con más de 2 meses',
                          color: Colors.red,
                        ),
                      if (normales > 0)
                        _BadgePill(
                          label: '$normales en descanso',
                          color: Colors.amber,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.sync_rounded,
                    size: 18,
                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                  ),
                  tooltip: 'Refrescar',
                  onPressed: () {
                    ref.read(alertaDescansoProvider(emp).notifier).recargar();
                  },
                ),
                IconButton(
                  icon: Icon(
                    _expandido
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                  ),
                  tooltip: _expandido ? 'Colapsar' : 'Expandir',
                  onPressed: () => setState(() => _expandido = !_expandido),
                ),
              ],
            ),
          ),

          // ── Contenido Expandible ────────────────────────────────
          if (_expandido) ...[
            Divider(
              height: 1,
              thickness: 1,
              color:
                  isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.grey.shade200,
            ),
            if (ResponsiveUtilsBosque.isDesktop(context) ||
                ResponsiveUtilsBosque.isTablet(context))
              _buildDesktopTable(context, state.items, isDark)
            else
              _buildMobileList(context, state.items, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<AlertaDescansoEntity> items,
    bool isDark,
  ) {
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: isDark ? Colors.white54 : Colors.grey.shade600,
      letterSpacing: 0.3,
    );

    return Column(
      children: [
        // Encabezado de columnas
        Container(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.02)
                  : Colors.grey.shade50,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              const SizedBox(
                width: 36,
                child: Text(
                  '#',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text('NOMBRE COMPLETO', style: headerStyle),
              ),
              Expanded(
                flex: 3,
                child: Text('EMPRESA ACTUAL', style: headerStyle),
              ),
              Expanded(
                flex: 2,
                child: Text('INICIO DESCANSO', style: headerStyle),
              ),
              Expanded(
                flex: 3,
                child: Text('TIEMPO EN DESCANSO', style: headerStyle),
              ),
              Expanded(flex: 5, child: Text('ESTADO', style: headerStyle)),
            ],
          ),
        ),
        Divider(
          height: 1,
          thickness: 1,
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.shade100,
        ),
        // Filas
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder:
                (_, __) => Divider(
                  height: 1,
                  thickness: 1,
                  color:
                      isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.grey.shade100,
                ),
            itemBuilder: (ctx, i) {
              final item = items[i];
              return _buildDesktopRow(ctx, item, i + 1, isDark);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopRow(
    BuildContext context,
    AlertaDescansoEntity item,
    int index,
    bool isDark,
  ) {
    final critico = item.esCritico;

    return Container(
      color:
          critico
              ? (isDark
                  ? Colors.red.withValues(alpha: 0.08)
                  : Colors.red.withValues(alpha: 0.03))
              : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '$index',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              item.nombreCompleto,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.grey.shade900,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              item.empresa,
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.inicioDescanso,
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Icon(
                  Icons.timelapse_rounded,
                  size: 14,
                  color: critico ? Colors.red.shade400 : Colors.amber.shade700,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    item.tiempoTranscurrido,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color:
                          critico
                              ? (isDark
                                  ? Colors.red.shade300
                                  : Colors.red.shade700)
                              : (isDark
                                  ? Colors.amber.shade300
                                  : Colors.amber.shade900),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color:
                    critico
                        ? (isDark
                            ? const Color(0xFF3B1A1A)
                            : const Color(0xFFFFEBEE))
                        : (isDark
                            ? const Color(0xFF3E2723)
                            : const Color(0xFFFFF3E0)),
                border: Border.all(
                  color:
                      critico
                          ? (isDark
                              ? const Color(0xFFEF9A9A).withValues(alpha: 0.3)
                              : const Color(0xFFC62828).withValues(alpha: 0.3))
                          : (isDark
                              ? const Color(0xFFFFB74D).withValues(alpha: 0.3)
                              : const Color(0xFFE65100).withValues(alpha: 0.3)),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    critico
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline_rounded,
                    size: 13,
                    color:
                        critico
                            ? (isDark
                                ? const Color(0xFFEF9A9A)
                                : const Color(0xFFC62828))
                            : (isDark
                                ? const Color(0xFFFFB74D)
                                : const Color(0xFFE65100)),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      item.estado,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            critico
                                ? (isDark
                                    ? const Color(0xFFEF9A9A)
                                    : const Color(0xFFC62828))
                                : (isDark
                                    ? const Color(0xFFFFB74D)
                                    : const Color(0xFFE65100)),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<AlertaDescansoEntity> items,
    bool isDark,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder:
            (_, __) => Divider(
              height: 1,
              thickness: 1,
              color:
                  isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.grey.shade100,
            ),
        itemBuilder: (ctx, i) {
          final item = items[i];
          final critico = item.esCritico;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.nombreCompleto,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.grey.shade900,
                        ),
                      ),
                    ),
                    Text(
                      item.inicioDescanso,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Empresa: ${item.empresa}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white70 : Colors.grey.shade700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item.tiempoTranscurrido,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color:
                            critico
                                ? Colors.red.shade400
                                : Colors.amber.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color:
                        critico
                            ? (isDark
                                ? const Color(0xFF3B1A1A)
                                : const Color(0xFFFFEBEE))
                            : (isDark
                                ? const Color(0xFF3E2723)
                                : const Color(0xFFFFF3E0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        critico
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline_rounded,
                        size: 13,
                        color:
                            critico
                                ? Colors.red.shade400
                                : Colors.amber.shade800,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          item.estado,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color:
                                critico
                                    ? (isDark
                                        ? const Color(0xFFEF9A9A)
                                        : const Color(0xFFC62828))
                                    : (isDark
                                        ? const Color(0xFFFFB74D)
                                        : const Color(0xFFE65100)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  final String label;
  final MaterialColor color;

  const _BadgePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color.shade700,
        ),
      ),
    );
  }
}
