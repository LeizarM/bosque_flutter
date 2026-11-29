import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/repositories/ban_bancarizacion_repository.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_formatos.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_piezas.dart';

/// Los parámetros de la consulta (base, mes y año) con «Consultar» y
/// «Exportar a Excel». En una fila si hay ancho; apilados si no.
class ParametrosBan extends StatelessWidget {
  const ParametrosBan({
    super.key,
    required this.base,
    required this.anio,
    required this.mes,
    required this.anios,
    required this.alElegirBase,
    required this.alElegirAnio,
    required this.alElegirMes,
    required this.alConsultar,
    required this.alExportar,
    this.exportando = false,
  });

  final String? base;
  final int anio;
  final int mes;
  final List<int> anios;
  final ValueChanged<String> alElegirBase;
  final ValueChanged<int> alElegirAnio;
  final ValueChanged<int> alElegirMes;

  /// Null mientras falte la base.
  final VoidCallback? alConsultar;

  /// Null si todavía no hay una consulta que exportar.
  final VoidCallback? alExportar;
  final bool exportando;

  static const _borde = OutlineInputBorder();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final campoBase = DropdownButtonFormField<String>(
      value: base,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Base de datos',
        border: _borde,
      ),
      items: [
        for (final b in kBanBases) DropdownMenuItem(value: b, child: Text(b)),
      ],
      onChanged: (b) {
        if (b != null) alElegirBase(b);
      },
    );
    final campoMes = DropdownButtonFormField<int>(
      value: mes,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mes', border: _borde),
      items: [
        for (var m = 1; m <= 12; m++)
          DropdownMenuItem(value: m, child: Text(kMesesBan[m - 1])),
      ],
      onChanged: (m) {
        if (m != null) alElegirMes(m);
      },
    );
    final campoAnio = DropdownButtonFormField<int>(
      value: anio,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Año', border: _borde),
      items: [
        for (final a in anios) DropdownMenuItem(value: a, child: Text('$a')),
      ],
      onChanged: (a) {
        if (a != null) alElegirAnio(a);
      },
    );
    final consultar = SizedBox(
      height: 48,
      child: FilledButton.icon(
        onPressed: alConsultar,
        icon: const Icon(Icons.search, size: 18),
        label: const Text('Consultar'),
      ),
    );
    final exportar = SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: exportando ? null : alExportar,
        icon:
            exportando
                ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                : const Icon(Icons.table_view_outlined, size: 18),
        label: Text(exportando ? 'Preparando Excel…' : 'Exportar a Excel'),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(Esp.l),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < banAnchoCompacto) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                campoBase,
                const SizedBox(height: Esp.m),
                Row(
                  children: [
                    Expanded(flex: 3, child: campoMes),
                    const SizedBox(width: Esp.m),
                    Expanded(flex: 2, child: campoAnio),
                  ],
                ),
                const SizedBox(height: Esp.m),
                consultar,
                const SizedBox(height: Esp.s),
                exportar,
              ],
            );
          }
          return Row(
            children: [
              SizedBox(width: 200, child: campoBase),
              const SizedBox(width: Esp.m),
              SizedBox(width: 170, child: campoMes),
              const SizedBox(width: Esp.m),
              SizedBox(width: 120, child: campoAnio),
              const SizedBox(width: Esp.l),
              consultar,
              const Spacer(),
              exportar,
            ],
          );
        },
      ),
    );
  }
}
