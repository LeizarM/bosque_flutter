import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldo_reportes_menu.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_constants.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_detalle_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_pagination_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AguinaldosMobileView extends StatelessWidget {
  final AguinaldoState st;
  final AguinaldoNotifier ntf;

  static final NumberFormat _fmtMonto = NumberFormat.currency(
    symbol: 'Bs ',
    decimalDigits: 2,
  );

  const AguinaldosMobileView({super.key, required this.st, required this.ntf});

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
              'No se encontraron aguinaldos',
              style: TextStyle(color: Colors.grey.withValues(alpha: 0.8)),
            ),
          ],
        ),
      );
    }

    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(
              horizontal: ResponsiveUtilsBosque.getHorizontalPadding(context),
              vertical: ResponsiveUtilsBosque.getVerticalPadding(context),
            ),
            itemCount: st.items.length,
            itemBuilder: (context, i) {
              final item = st.items[i];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer.withValues(
                                    alpha: 0.5,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '#${item.fila}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cs.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ),
                          Expanded(
                            child: Text(
                              item.empresa,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AguinaldoEstadoBadge(estado: item.estado),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Caja: ${item.caja}',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatTipoAguinaldo(item.tipo)} - Gestión ${item.gestion}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: cs.primary,
                        ),
                      ),
                      const Divider(height: 16),
                      Text(
                        'Total Líquido: ${_fmtMonto.format(item.totalLiquido)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.list_alt, size: 18),
                            label: const Text('Detalle'),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder:
                                    (_) => AguinaldosDetalleDialog(
                                      aguinaldo: item,
                                    ),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          AguinaldoReportesMenu(aguinaldo: item),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        AguinaldosPaginationBar(st: st, ntf: ntf),
      ],
    );
  }
}
