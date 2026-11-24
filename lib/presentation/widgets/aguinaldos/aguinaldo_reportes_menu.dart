import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AguinaldoReportesMenu extends ConsumerStatefulWidget {
  final AguinaldoEntity aguinaldo;

  const AguinaldoReportesMenu({super.key, required this.aguinaldo});

  @override
  ConsumerState<AguinaldoReportesMenu> createState() =>
      _AguinaldoReportesMenuState();
}

class _AguinaldoReportesMenuState extends ConsumerState<AguinaldoReportesMenu> {
  bool _isDownloading = false;

  String _sanitizeName(String name) => name.replaceAll(' ', '_');

  Future<void> _ejecutarDescarga(Future<void> Function() accion) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      await accion();
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<void> _descargarBoletas() async {
    await _ejecutarDescarga(() async {
      await descargarArchivo(
        context: context,
        downloadFunction:
            () async => await ref.refresh(
              boletaAguinaldoProvider(widget.aguinaldo.codAguinaldo).future,
            ),
        filename:
            'Boletas_Aguinaldo_${_sanitizeName(widget.aguinaldo.empresa)}_${widget.aguinaldo.gestion}.pdf',
        mimeType: 'application/pdf',
      );
    });
  }

  Future<void> _descargarPlanilla() async {
    await _ejecutarDescarga(() async {
      await descargarArchivo(
        context: context,
        downloadFunction:
            () async => await ref.refresh(
              planillaAguinaldoProvider(widget.aguinaldo.codAguinaldo).future,
            ),
        filename:
            'Planilla_Aguinaldo_${_sanitizeName(widget.aguinaldo.empresa)}_${widget.aguinaldo.gestion}.pdf',
        mimeType: 'application/pdf',
      );
    });
  }

  Future<void> _descargarPlanillaInterna() async {
    await _ejecutarDescarga(() async {
      await descargarArchivo(
        context: context,
        downloadFunction:
            () async => await ref.refresh(
              planillaAguinaldoInternoProvider(
                widget.aguinaldo.codAguinaldo,
              ).future,
            ),
        filename:
            'Planilla_Interna_Aguinaldo_${_sanitizeName(widget.aguinaldo.empresa)}_${widget.aguinaldo.gestion}.pdf',
        mimeType: 'application/pdf',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isDownloading) {
      return const Padding(
        padding: EdgeInsets.all(8.0),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    // Permisos según especificación:
    // boletas aguinaldo = btnAplicarDescuentoAguinaldo (con fallbacks preventivos)
    // planilla aguinaldo fiscal = btnRptPlanillaAguinaldoFiscal
    // planilla aguinaldo interna = btnRptPlanillaAguinaldoInterno
    final puedeBoletas =
        tienePermisoDeBoton(ref, 'btnAplicarDescuentoAguinaldo') ||
        tienePermisoDeBoton(ref, 'btnRptBoletasAguinaldo') ||
        tienePermisoDeBoton(ref, 'btnBoletasAguinaldo');
    final puedeFiscal = tienePermisoDeBoton(
      ref,
      'btnRptPlanillaAguinaldoFiscal',
    );
    final puedeInterna = tienePermisoDeBoton(
      ref,
      'btnRptPlanillaAguinaldoInterno',
    );

    if (!puedeBoletas && !puedeFiscal && !puedeInterna) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 20),
      tooltip: 'Reportes',
      padding: EdgeInsets.zero,
      onSelected: (value) async {
        if (_isDownloading) return;
        switch (value) {
          case 'boletas':
            await _descargarBoletas();
            break;
          case 'planilla':
            await _descargarPlanilla();
            break;
          case 'planilla_interna':
            await _descargarPlanillaInterna();
            break;
        }
      },
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[];

        if (puedeBoletas) {
          items.add(
            const PopupMenuItem(
              value: 'boletas',
              child: Row(
                children: [
                  Icon(Icons.picture_as_pdf, color: Colors.red, size: 18),
                  SizedBox(width: 8),
                  Text('Boletas Aguinaldo', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          );
        }

        if (puedeFiscal) {
          items.add(
            const PopupMenuItem(
              value: 'planilla',
              child: Row(
                children: [
                  Icon(Icons.picture_as_pdf, color: Colors.red, size: 18),
                  SizedBox(width: 8),
                  Text('Planilla Aguinaldo Fiscal', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          );
        }

        if (puedeInterna) {
          items.add(
            const PopupMenuItem(
              value: 'planilla_interna',
              child: Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    color: Colors.deepOrange,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Planilla Aguinaldo Interna',
                    style: TextStyle(fontSize: 13),
                  ),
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
