import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:flutter/material.dart';

class AguinaldoDetallePaginationBar extends StatelessWidget {
  final AguinaldoDetalleState st;
  final AguinaldoDetalleNotifier ntf;

  const AguinaldoDetallePaginationBar({
    super.key,
    required this.st,
    required this.ntf,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);

    final infoWidget = Text(
      st.items.isEmpty
          ? 'Sin resultados'
          : 'Página ${st.pagina} de ${st.totalPaginas} (${st.totalRegistros} empleados)',
      style: TextStyle(
        fontSize: 12,
        color: cs.onSurface.withValues(alpha: 0.6),
      ),
    );

    final selectorWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Mostrar: ',
          style: TextStyle(
            fontSize: 12,
            color: cs.onSurface.withValues(alpha: 0.7),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: st.tamanoPagina,
              isDense: true,
              style: TextStyle(fontSize: 12, color: cs.onSurface),
              items:
                  const [10, 15, 20, 50, 100]
                      .map(
                        (s) =>
                            DropdownMenuItem(value: s, child: Text('$s / pág')),
                      )
                      .toList(),
              onChanged: (v) {
                if (v != null) ntf.cambiarTamanoPagina(v);
              },
            ),
          ),
        ),
      ],
    );

    final navWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed:
              st.pagina > 1 ? () => ntf.cambiarPagina(st.pagina - 1) : null,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed:
              st.pagina < st.totalPaginas
                  ? () => ntf.cambiarPagina(st.pagina + 1)
                  : null,
        ),
      ],
    );

    if (isMobile) {
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [infoWidget, selectorWidget, navWidget],
      );
    }

    // Modo Desktop: Selector de filas junto al texto de página a la izquierda
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [infoWidget, const SizedBox(width: 16), selectorWidget],
        ),
        navWidget,
      ],
    );
  }
}
