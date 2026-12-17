import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_export_banco_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AguinaldosFilterBar extends ConsumerWidget {
  final AguinaldoState st;
  final AguinaldoNotifier ntf;
  final int uid;

  const AguinaldosFilterBar({
    super.key,
    required this.st,
    required this.ntf,
    required this.uid,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final bool isBusy = st.cargando || st.generando;

    final bool isPeriodoEjecutado =
        st.items.isNotEmpty &&
        st.items.every((i) => i.estado.toUpperCase() == 'EJECUTADO');

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // ── Gestión ──
            _AguinaldosFilterChip(
              label: 'GESTIÓN',
              active: true,
              child: AguinaldosFiltroDropdown<int>(
                value: st.gestion > 0 ? st.gestion : null,
                items:
                    st.gestionesDisponibles
                        .map(
                          (g) => DropdownMenuItem(value: g, child: Text('$g')),
                        )
                        .toList(),
                onChanged: (val) {
                  if (val != null) ntf.setGestion(val);
                },
              ),
            ),
            const SizedBox(width: 8),

            // ── Tipo ──
            _AguinaldosFilterChip(
              label: 'TIPO',
              active: true,
              child: AguinaldosFiltroDropdown<String>(
                value: st.tipo.isNotEmpty ? st.tipo : null,
                items:
                    st.tiposDisponibles
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                onChanged: (val) {
                  if (val != null) ntf.setTipo(val);
                },
              ),
            ),

            const SizedBox(width: 24),
            _AguinaldosFilterDivider(),
            const SizedBox(width: 24),

            // ── Acciones: Generar y Ejecutar ──
            Row(
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.calculate, size: 18),
                  label: const Text('Generar Aguinaldo'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onPressed:
                      (isBusy || isPeriodoEjecutado)
                          ? null
                          : () {
                            ntf.generarAguinaldo(uid);
                          },
                ),
                const SizedBox(width: 8),
                if (isPeriodoEjecutado)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, size: 16, color: Colors.green),
                        SizedBox(width: 6),
                        Text(
                          'Periodo Ejecutado',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  PermissionWidget(
                    buttonName: 'btnEjecutarAguinaldo',
                    child: FilledButton.icon(
                      icon: const Icon(Icons.lock_person, size: 18),
                      label: const Text('Ejecutar Aguinaldo'),
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.error,
                        foregroundColor: cs.onError,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      onPressed:
                          isBusy
                              ? null
                              : () async {
                                final advertencias =
                                    await ntf.preValidarEjecutarAguinaldo();
                                if (advertencias == null) return;

                                final hasWarnings = advertencias.isNotEmpty;
                                if (!context.mounted) return;

                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder:
                                      (c) => AlertDialog(
                                        icon: Icon(
                                          Icons.warning_amber_rounded,
                                          color: cs.error,
                                          size: 40,
                                        ),
                                        title: const Text('EJECUTAR AGUINALDO'),
                                        content: Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text:
                                                    '¿Está seguro de Ejecutar el Aguinaldo ${st.tipo} de la gestión ${st.gestion}?\n\n'
                                                    'Una vez ejecutado, no podrá ser modificado ni recalculado.',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (hasWarnings)
                                                TextSpan(
                                                  text:
                                                      '\n\nADVERTENCIAS:\n$advertencias',
                                                  style: TextStyle(
                                                    color: cs.error,
                                                    fontWeight:
                                                        FontWeight.normal,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed:
                                                () => Navigator.pop(c, false),
                                            child: const Text('Cancelar'),
                                          ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: cs.error,
                                            ),
                                            onPressed:
                                                () => Navigator.pop(c, true),
                                            child: const Text(
                                              'Sí, Ejecutar Definitivamente',
                                            ),
                                          ),
                                        ],
                                      ),
                                );
                                if (confirm == true) {
                                  ntf.ejecutarAguinaldo(uid);
                                }
                              },
                    ),
                  ),

                const SizedBox(width: 8),

                // ── Botón consolidado "Reportes" (Exportar Bancos + Descuentos Contabilidad) ──
                _ReportesMenuButton(st: st, isBusy: isBusy),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportesMenuButton extends ConsumerWidget {
  final AguinaldoState st;
  final bool isBusy;

  const _ReportesMenuButton({required this.st, required this.isBusy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final puedeBancos = tienePermisoDeBoton(ref, 'btnExportarBancosAguinaldo');
    final puedeDescuentos = tienePermisoDeBoton(
      ref,
      'btnRptDescuentosAguinaldo',
    );
    final puedeEstimado = tienePermisoDeBoton(
      ref,
      'rptEstimadoPagoAguinaldo',
    );

    if (!puedeBancos && !puedeDescuentos && !puedeEstimado) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<void>(
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: IgnorePointer(
        child: FilledButton.icon(
          icon: const Icon(Icons.summarize_rounded, size: 18),
          label: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Reportes'),
              SizedBox(width: 4),
              Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
          style: FilledButton.styleFrom(
            backgroundColor: cs.tertiary,
            foregroundColor: cs.onTertiary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          onPressed: () {},
        ),
      ),
      itemBuilder: (context) {
        final items = <PopupMenuEntry<void>>[];

        if (puedeBancos) {
          items.add(
            PopupMenuItem<void>(
              enabled: !isBusy,
              onTap: () {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!context.mounted) return;
                  showDialog(
                    context: context,
                    builder:
                        (_) => AguinaldosExportBancoDialog(
                          gestion: st.gestion,
                          tipo: st.tipo,
                        ),
                  );
                });
              },
              child: Row(
                children: [
                  Icon(Icons.account_balance, size: 20, color: cs.tertiary),
                  const SizedBox(width: 12),
                  const Text('Exportar Bancos'),
                ],
              ),
            ),
          );
        }

        // ── Estimado Pago (igual al de planillas mensuales) ──
        if (puedeEstimado) {
          items.add(
            PopupMenuItem<void>(
              enabled: !isBusy && st.gestion > 0,
              onTap: () {
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  if (!context.mounted) return;
                  await mostrarReportePdf(
                    context: context,
                    downloadFunction:
                        () async => await ref.refresh(
                          pdfEstimadoPagoAguinaldoProvider((
                            gestion: st.gestion,
                            tipo: st.tipo,
                          )).future,
                        ),
                    filename: 'EstimadoPagoAguinaldo_${st.gestion}.pdf',
                  );
                });
              },
              child: Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    size: 20,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 12),
                  const Text('Estimado Pago'),
                ],
              ),
            ),
          );
        }

        if (puedeDescuentos) {
          items.add(
            PopupMenuItem<void>(
              enabled: !isBusy,
              onTap: () {
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  if (!context.mounted) return;
                  await descargarArchivo(
                    context: context,
                    downloadFunction:
                        () async => await ref.refresh(
                          pdfDescuentosAguinaldoProvider(st.gestion).future,
                        ),
                    filename: 'Descuentos_Aguinaldo_${st.gestion}.pdf',
                    mimeType: 'application/pdf',
                  );
                });
              },
              child: Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    size: 20,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 12),
                  const Text('Informe descuentos'),
                ],
              ),
            ),
          );
        }

        return items;
      },
    );
  }
}

class _AguinaldosFilterDivider extends StatelessWidget {
  @override
  Widget build(BuildContext ctx) => Container(
    height: 24,
    width: 1,
    color: Theme.of(ctx).colorScheme.outline.withValues(alpha: 0.3),
  );
}

class _AguinaldosFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final Widget child;
  const _AguinaldosFilterChip({
    required this.label,
    required this.active,
    required this.child,
  });

  @override
  Widget build(BuildContext ctx) {
    final cs = Theme.of(ctx).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (active)
          Positioned(
            top: -5,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 8,
                  color: cs.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AguinaldosFiltroDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final Color? accentColor;

  const AguinaldosFiltroDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.accentColor,
  });

  @override
  Widget build(BuildContext ctx) {
    final cs = Theme.of(ctx).colorScheme;
    final isAccented = accentColor != null;
    final color = accentColor ?? cs.onSurface;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: isAccented ? 5 : 0,
      ),
      decoration: BoxDecoration(
        color:
            isAccented
                ? color.withValues(alpha: 0.08)
                : Theme.of(ctx).brightness == Brightness.dark
                ? cs.surfaceContainerHighest.withValues(alpha: 0.4)
                : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              isAccented
                  ? color.withValues(alpha: 0.3)
                  : cs.outline.withValues(alpha: 0.3),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          dropdownColor: cs.surface,
          icon: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: color),
          style: TextStyle(
            fontSize: 12,
            color: isAccented ? color : cs.onSurface,
            fontWeight: isAccented ? FontWeight.w600 : FontWeight.normal,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
