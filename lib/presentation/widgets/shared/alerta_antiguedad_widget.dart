import 'package:bosque_flutter/core/state/rrhh_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/alerta_antiguedad_entity.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Widget? _buildStatusBadge(BuildContext context, String nivel, String estado) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isRed =
      nivel == 'CRITICO' ||
      estado.contains('5 AÑOS') ||
      estado.contains('CRÍTICO');
  final isOrange = estado.contains('URGENTE');

  final bg =
      isRed
          ? (isDark ? Colors.red.withValues(alpha: 0.18) : Colors.red.shade100)
          : (isOrange
              ? (isDark
                  ? Colors.deepOrange.withValues(alpha: 0.18)
                  : Colors.deepOrange.shade100)
              : (isDark
                  ? Colors.amber.withValues(alpha: 0.18)
                  : Colors.amber.shade100));

  final fg =
      isRed
          ? (isDark ? Colors.red.shade300 : Colors.red.shade800)
          : (isOrange
              ? (isDark
                  ? Colors.deepOrange.shade300
                  : Colors.deepOrange.shade800)
              : (isDark ? Colors.amber.shade300 : Colors.amber.shade900));

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      estado,
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: fg,
        letterSpacing: 0.2,
      ),
    ),
  );
}

class AlertaAntiguedadDashboardWidget extends ConsumerWidget {
  const AlertaAntiguedadDashboardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(alertaAntiguedadProvider);

    // Si no hay datos, no hay error y no está cargando → invisible
    if (!state.cargando && state.mensajeError == null && state.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return const PermissionWidget(
      buttonName: 'btnVistaContratoXvencer',
      child: _AlertaAntiguedadCard(),
    );
  }
}

// ─── Card contenedor ──────────────────────────────────────────────────────────
class _AlertaAntiguedadCard extends ConsumerWidget {
  const _AlertaAntiguedadCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(alertaAntiguedadProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final criticos =
        state.items
            .where((e) => e.nivelAlerta == 'CRITICO' || e.diasRestantes <= 0)
            .length;
    final proximos = state.items.length - criticos;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: colorScheme.surfaceContainer,
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
            blurRadius: 10,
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
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
            child: Row(
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 16,
                  color: Colors.amber.shade700,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'PERSONAL PRÓXIMO A CUMPLIR 5 AÑOS LABORALES',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.grey.shade800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (criticos > 0) _Pill(label: '$criticos', color: Colors.red),
                if (proximos > 0) ...[
                  const SizedBox(width: 3),
                  _Pill(label: '$proximos', color: Colors.amber),
                ],
                IconButton(
                  icon: Icon(
                    Icons.sync_rounded,
                    size: 18,
                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                  ),
                  tooltip: 'Refrescar alertas de antigüedad',
                  onPressed: () {
                    ref.invalidate(alertaAntiguedadProvider);
                  },
                ),
                if (state.cargando)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    ),
                  ),
              ],
            ),
          ),

          // ── Divisor ─────────────────────────────────────────────
          Divider(
            height: 1,
            thickness: 1,
            color:
                isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.grey.shade100,
          ),

          // ── Contenido ───────────────────────────────────────────
          if (state.cargando && state.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (state.mensajeError != null && state.items.isEmpty)
            _buildMessage(
              icon: Icons.wifi_off_rounded,
              text: 'No se pudieron cargar las alertas de antigüedad',
              isDark: isDark,
              action: TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed:
                    () =>
                        ref.read(alertaAntiguedadProvider.notifier).recargar(),
                child: const Text('Reintentar', style: TextStyle(fontSize: 11)),
              ),
            )
          else if (state.items.isEmpty)
            _buildMessage(
              icon: Icons.check_circle_outline_rounded,
              iconColor: Colors.green.shade400,
              text: 'Sin empleados en rango de 5 años',
              isDark: isDark,
            )
          else
            (ResponsiveUtilsBosque.isDesktop(context) ||
                    ResponsiveUtilsBosque.isTablet(context))
                ? _buildDesktopTable(context, state.items, isDark)
                : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 350),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: state.items.length,
                    separatorBuilder:
                        (_, __) => Divider(
                          height: 1,
                          thickness: 1,
                          indent: 12,
                          endIndent: 12,
                          color:
                              isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : Colors.grey.shade100,
                        ),
                    itemBuilder:
                        (_, i) => _MobileItemRow(
                          item: state.items[i],
                          isDark: isDark,
                        ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String text,
    required bool isDark,
    Color? iconColor,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color:
                iconColor ?? (isDark ? Colors.white38 : Colors.grey.shade400),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 4), action],
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<AlertaAntiguedadEntity> items,
    bool isDark,
  ) {
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: isDark ? Colors.white38 : Colors.grey.shade500,
      letterSpacing: 0.4,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        const minTableWidth = 920.0;
        final needsHorizontalScroll = constraints.maxWidth < minTableWidth;

        final tableContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Encabezados Fijos ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text('EMPLEADO', style: headerStyle),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text('EMPRESA / CARGO', style: headerStyle),
                  ),
                  SizedBox(
                    width: 90,
                    child: Text('FEC. INGRESO', style: headerStyle),
                  ),
                  SizedBox(
                    width: 95,
                    child: Text('LÍMITE 5 AÑOS', style: headerStyle),
                  ),
                  SizedBox(
                    width: 110,
                    child: Text('ANTIGÜEDAD', style: headerStyle),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text('TIEMPO RESTANTE', style: headerStyle),
                  ),
                  SizedBox(
                    width: 130,
                    child: Text('ESTADO', style: headerStyle),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              thickness: 1,
              color:
                  isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.grey.shade100,
            ),

            // ── Filas con Scroll ─────────────────────────────────────────────
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children:
                      items.asMap().entries.map((e) {
                        final item = e.value;
                        final isEven = e.key % 2 == 0;
                        final textStyle = TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                        );
                        final isCritico =
                            item.nivelAlerta == 'CRITICO' ||
                            item.diasRestantes <= 0;

                        return Container(
                          color:
                              isEven
                                  ? (isDark
                                      ? Colors.white.withValues(alpha: 0.025)
                                      : Colors.grey.shade50)
                                  : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              // Empleado (sin CI)
                              Expanded(
                                flex: 4,
                                child: Text(
                                  item.nombreCompleto,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        isDark
                                            ? Colors.white
                                            : Colors.grey.shade800,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              // Empresa / Cargo
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      item.nombreEmpresa,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            isDark
                                                ? Colors.white70
                                                : Colors.grey.shade700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      item.nombreCargo,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color:
                                            isDark
                                                ? Colors.white38
                                                : Colors.grey.shade500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              // Fec. Ingreso
                              SizedBox(
                                width: 90,
                                child: Text(
                                  item.fechaIngreso,
                                  style: textStyle,
                                ),
                              ),
                              // Fec. Límite 5 Años
                              SizedBox(
                                width: 95,
                                child: Text(
                                  item.fechaLimite5Anios,
                                  style: textStyle.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color:
                                        isCritico
                                            ? (isDark
                                                ? Colors.red.shade300
                                                : Colors.red.shade700)
                                            : null,
                                  ),
                                ),
                              ),
                              // Antigüedad
                              SizedBox(
                                width: 110,
                                child: Text(
                                  item.antiguedad,
                                  style: textStyle.copyWith(fontSize: 11),
                                ),
                              ),
                              // Tiempo Restante (con espacio suficiente para no truncar)
                              Expanded(
                                flex: 3,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.diasRestantes <= 0
                                          ? Icons.error_outline_rounded
                                          : Icons.timelapse_rounded,
                                      size: 13,
                                      color:
                                          isCritico
                                              ? Colors.red
                                              : (isDark
                                                  ? Colors.amber.shade400
                                                  : Colors.amber.shade800),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        item.tiempoRestante,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              isCritico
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
                              // Estado Badge
                              SizedBox(
                                width: 130,
                                child:
                                    _buildStatusBadge(
                                      context,
                                      item.nivelAlerta,
                                      item.estadoAlerta,
                                    ) ??
                                    const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        );

        if (needsHorizontalScroll) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: SizedBox(width: minTableWidth, child: tableContent),
          );
        }
        return tableContent;
      },
    );
  }
}

// ─── Fila móvil compacta ──────────────────────────────────────────────────────
class _MobileItemRow extends StatelessWidget {
  final AlertaAntiguedadEntity item;
  final bool isDark;
  const _MobileItemRow({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isCritico = item.nivelAlerta == 'CRITICO' || item.diasRestantes <= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Línea 1: Nombre completo + Empresa
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.nombreCompleto,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.grey.shade800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color:
                      isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.nombreEmpresa,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Línea 2: Cargo · Antigüedad (envuelve si no entra en una línea)
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                item.nombreCargo,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
              Text(
                '· Antigüedad: ${item.antiguedad}',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Línea 3: Límite 5 Años + Badge
          Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                size: 12,
                color: isDark ? Colors.white38 : Colors.grey.shade400,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Límite 5a: ${item.fechaLimite5Anios}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(context, item.nivelAlerta, item.estadoAlerta) ??
                  const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: 4),
          // Línea 4: Tiempo Restante completo
          Row(
            children: [
              Icon(
                item.diasRestantes <= 0
                    ? Icons.error_outline_rounded
                    : Icons.timelapse_rounded,
                size: 12,
                color:
                    isCritico
                        ? (isDark ? Colors.red.shade300 : Colors.red.shade700)
                        : (isDark
                            ? Colors.amber.shade300
                            : Colors.amber.shade900),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.tiempoRestante,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color:
                        isCritico
                            ? (isDark
                                ? Colors.red.shade300
                                : Colors.red.shade700)
                            : (isDark
                                ? Colors.amber.shade300
                                : Colors.amber.shade900),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Pill de conteo en el header ──────────────────────────────────────────────
class _Pill extends StatelessWidget {
  final String label;
  final MaterialColor color;
  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRed = color == Colors.red;

    final bg =
        isRed
            ? (isDark
                ? Colors.red.withValues(alpha: 0.18)
                : Colors.red.shade100)
            : (isDark
                ? Colors.amber.withValues(alpha: 0.18)
                : Colors.amber.shade100);

    final fg =
        isRed
            ? (isDark ? Colors.red.shade300 : Colors.red.shade800)
            : (isDark ? Colors.amber.shade300 : Colors.amber.shade900);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}
