import 'dart:typed_data';

import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Un reporte Jasper de dependientes y el botón (tb_vistaBtn) que lo habilita.
class _Reporte {
  const _Reporte(this.titulo, this.archivo, this.permiso, this.provider);

  final String titulo;
  final String archivo;
  final String permiso;
  final FutureProvider<Uint8List> provider;
}

/// Reportes globales de dependientes para el AppBar de la lista de empleados.
/// No aparece si no hay permiso para ninguno, es un botón directo si hay uno
/// solo y un menú si hay varios.
class ReportesDependientesMenu extends ConsumerWidget {
  const ReportesDependientesMenu({super.key});

  static final _reportes = [
    _Reporte(
      'Dependientes por Edad',
      'RptDependientesPorEdad.pdf',
      'btnRptDepXEDAD',
      jasperPdfDependientesXEdad,
    ),
    _Reporte(
      'Dependientes hijos en general',
      'RptDependientesHijos.pdf',
      'btnRptDepXEDAD',
      jasperPdfDependientesHijos,
    ),
  ];

  Future<void> _descargar(BuildContext context, WidgetRef ref, _Reporte r) {
    return mostrarReportePdf(
      context: context,
      filename: r.archivo,
      downloadFunction: () {
        ref.invalidate(r.provider);
        return ref.read(r.provider.future);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permitidos =
        _reportes.where((r) => tienePermisoDeBoton(ref, r.permiso)).toList();
    if (permitidos.isEmpty) return const SizedBox.shrink();
    if (permitidos.length == 1) {
      final unico = permitidos.first;
      return IconButton(
        icon: const Icon(Icons.picture_as_pdf),
        tooltip: 'Generar ${unico.titulo}',
        onPressed: () => _descargar(context, ref, unico),
      );
    }
    return PopupMenuButton<_Reporte>(
      icon: const Icon(Icons.picture_as_pdf),
      tooltip: 'Reportes de dependientes',
      itemBuilder:
          (_) => [
            for (final r in permitidos)
              PopupMenuItem(value: r, child: Text(r.titulo)),
          ],
      onSelected: (r) => _descargar(context, ref, r),
    );
  }
}
