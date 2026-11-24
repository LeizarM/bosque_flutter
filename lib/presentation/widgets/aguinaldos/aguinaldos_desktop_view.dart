import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldo_reportes_menu.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_constants.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_detalle_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_pagination_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AguinaldosDesktopView extends StatelessWidget {
  final AguinaldoState st;
  final AguinaldoNotifier ntf;

  const AguinaldosDesktopView({super.key, required this.st, required this.ntf});

  @override
  Widget build(BuildContext context) {
    if (st.cargando && st.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 60,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No se encontraron aguinaldos\npara este periodo',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.withValues(alpha: 0.8)),
            ),
          ],
        ),
      );
    }

    final cs = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        const minTableWidth = 980.0;
        final isScrollable = constraints.maxWidth < minTableWidth;
        final tableWidth = isScrollable ? minTableWidth : constraints.maxWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: isScrollable
              ? const AlwaysScrollableScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          child: SizedBox(
            width: tableWidth,
            height: constraints.maxHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TableHeader(cs: cs),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      itemCount: st.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final item = st.items[i];
                        return _TableRow(
                          item: item,
                          cs: cs,
                          onViewDetalle: () {
                            showDialog(
                              context: context,
                              builder:
                                  (_) => AguinaldosDetalleDialog(aguinaldo: item),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  AguinaldosPaginationBar(st: st, ntf: ntf),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TableHeader extends StatelessWidget {
  final ColorScheme cs;
  const _TableHeader({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 45,
            child: Text(
              '#',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'EMPRESA',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'CAJA DE SALUD',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'GESTIÓN / TIPO',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          // NOTA: Se retira columna 'TOTAL AGUINALDO' ya que al no tener descuentos,
          // el Total Aguinaldo y Total Líquido Pagable son exactamente iguales.
          Expanded(
            flex: 2,
            child: Text(
              'TOTAL LÍQUIDO',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'ESTADO',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          SizedBox(
            width: 145,
            child: Text(
              'ACCIONES',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  static final NumberFormat _fmtMonto = NumberFormat.currency(
    symbol: 'Bs ',
    decimalDigits: 2,
  );

  final AguinaldoEntity item;
  final ColorScheme cs;
  final VoidCallback onViewDetalle;

  const _TableRow({
    required this.item,
    required this.cs,
    required this.onViewDetalle,
  });

  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.03),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          // Correlativo / #
          SizedBox(
            width: 45,
            child: Text(
              '${item.fila}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: cs.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
          // Empresa
          Expanded(
            flex: 3,
            child: Text(
              item.empresa,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Caja
          Expanded(
            flex: 2,
            child: Text(
              item.caja,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface.withValues(alpha: 0.8),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Gestión / Tipo
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatTipoAguinaldo(item.tipo),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
                Text(
                  'Gestión ${item.gestion}',
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          // Total Líquido
          Expanded(
            flex: 2,
            child: Text(
              _fmtMonto.format(item.totalLiquido),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: cs.primary,
              ),
            ),
          ),
          // Estado
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AguinaldoEstadoBadge(estado: item.estado),
            ),
          ),
          // Acciones
          SizedBox(
            width: 145,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: FilledButton.tonalIcon(
                    onPressed: onViewDetalle,
                    icon: const Icon(Icons.list_alt, size: 16),
                    label: const Text(
                      'Detalle',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 0,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                  ),
                ),
                AguinaldoReportesMenu(aguinaldo: item),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
