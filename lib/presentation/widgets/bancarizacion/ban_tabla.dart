/// La tabla de un reporte de bancarización: todas sus columnas, con edición
/// en las del formato SIAT (Nro y las referencias a SAP quedan fijas). Doble
/// toque o Enter edita una celda.
library;

import 'package:flutter/material.dart';
import 'package:pluto_grid/pluto_grid.dart';

import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_formatos.dart';

/// Columna oculta con la posición de la fila en la respuesta del SP: con
/// orden, el índice visible ya no dice qué fila es.
const String _indice = '__indice';

/// Tabla editable de [reporte]. Se arma una vez con [filas]; las
/// correcciones se avisan con [alEditar] y la tabla no se rearma por ellas
/// (conserva orden y desplazamiento). Para rearmarla, cambiar su key.
class TablaBan extends StatefulWidget {
  const TablaBan({
    super.key,
    required this.reporte,
    required this.filas,
    required this.alEditar,
  });

  final BanReporte reporte;
  final List<BanFilaEntity> filas;
  final void Function(int indice, String campo, Object? valor) alEditar;

  @override
  State<TablaBan> createState() => _TablaBanState();
}

class _TablaBanState extends State<TablaBan> {
  late final Map<String, BanColumna> _columnaPorCampo = {
    for (final c in widget.reporte.columnas) c.campo: c,
  };
  late Map<int, BanFilaEntity> _filaPorIndice = _indexar(widget.filas);
  late final List<PlutoColumn> _columnas = _armarColumnas();
  late final List<PlutoRow> _filas = [
    for (final f in widget.filas)
      PlutoRow(
        cells: {
          _indice: PlutoCell(value: f.indice),
          for (final c in widget.reporte.columnas)
            c.campo: PlutoCell(value: textoCeldaBan(c.tipo, f.valor(c.campo))),
        },
      ),
  ];
  PlutoGridStateManager? _tabla;

  static Map<int, BanFilaEntity> _indexar(List<BanFilaEntity> filas) => {
    for (final f in filas) f.indice: f,
  };

  @override
  void didUpdateWidget(TablaBan anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.filas, widget.filas)) {
      _filaPorIndice = _indexar(widget.filas);
      // Repinta la marca de «corregida» después del cuadro: avisar a la tabla
      // durante el build de este widget es un setState en pleno build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tabla?.notifyListeners();
      });
    }
  }

  static bool _esNumero(BanTipoDato t) =>
      t == BanTipoDato.entero || t == BanTipoDato.decimal;

  List<PlutoColumn> _armarColumnas() => [
    PlutoColumn(
      title: '',
      field: _indice,
      type: PlutoColumnType.number(),
      hide: true,
      enableEditingMode: false,
    ),
    for (final c in widget.reporte.columnas)
      PlutoColumn(
        title: c.titulo,
        field: c.campo,
        // Texto en todas: así los montos se ven con coma de miles y un número
        // sin dato no se muestra como 0. La lectura por tipo la hace
        // _alCambiar.
        type: PlutoColumnType.text(),
        width: c.ancho,
        minWidth: 70,
        readOnly: !c.editable,
        enableEditingMode: c.editable,
        frozen:
            c.campo == 'nro' ? PlutoColumnFrozen.start : PlutoColumnFrozen.none,
        textAlign:
            _esNumero(c.tipo)
                ? PlutoColumnTextAlign.right
                : PlutoColumnTextAlign.left,
        renderer: (ctx) => _celda(ctx, c),
      ),
  ];

  /// La celda con su texto; si se corrigió, resaltada y con el valor original
  /// en el tooltip.
  Widget _celda(PlutoColumnRendererContext ctx, BanColumna c) {
    final texto = ctx.cell.value?.toString() ?? '';
    final indice = ctx.row.cells[_indice]?.value;
    final fila = indice is int ? _filaPorIndice[indice] : null;
    final corregida = fila != null && fila.editado(c.campo);
    final alineacion =
        _esNumero(c.tipo) ? Alignment.centerRight : Alignment.centerLeft;
    final cs = Theme.of(context).colorScheme;
    final contenido = Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        fontFeatures: _esNumero(c.tipo) ? cifrasTabulares : null,
        color: corregida ? cs.tertiary : cs.onSurface,
        fontWeight: corregida ? Peso.dato : Peso.normal,
      ),
    );
    if (!corregida) return Align(alignment: alineacion, child: contenido);
    final original = textoCeldaBan(c.tipo, fila.originales[c.campo]);
    return Tooltip(
      message:
          'Corregido. Original: ${original.isEmpty ? '(vacío)' : original}',
      child: Align(
        alignment: alineacion,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit, size: 12, color: cs.tertiary),
            const SizedBox(width: Esp.xs),
            Flexible(child: contenido),
          ],
        ),
      ),
    );
  }

  /// Lee lo escrito según el tipo de la columna. Si no se puede leer, la celda
  /// vuelve a su valor; si se lee, queda normalizada (1500,5 → 1,500.50).
  void _alCambiar(PlutoGridOnChangedEvent e) {
    final columna = _columnaPorCampo[e.column.field];
    final indice = e.row.cells[_indice]?.value;
    final celda = e.row.cells[e.column.field];
    if (columna == null || indice is! int || celda == null) return;

    final escrito = e.value?.toString() ?? '';
    final leido = leerCeldaBan(columna.tipo, escrito);
    if (!leido.ok) {
      _tabla?.changeCellValue(
        celda,
        e.oldValue,
        callOnChangedEvent: false,
        force: true,
      );
      mostrarAviso(
        context,
        '«${columna.titulo}» espera ${formatoEsperadoBan(columna.tipo)}.',
        tono: TonoAviso.error,
      );
      return;
    }
    final normalizado = textoCeldaBan(columna.tipo, leido.valor);
    if (normalizado != escrito) {
      _tabla?.changeCellValue(
        celda,
        normalizado,
        callOnChangedEvent: false,
        force: true,
      );
    }
    widget.alEditar(indice, columna.campo, leido.valor);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final texto = TextStyle(fontSize: 13, color: cs.onSurface);
    return PlutoGrid(
      columns: _columnas,
      rows: _filas,
      onLoaded: (e) => _tabla = e.stateManager,
      onChanged: _alCambiar,
      configuration: PlutoGridConfiguration(
        localeText: const PlutoGridLocaleText.spanish(),
        enterKeyAction: PlutoGridEnterKeyAction.editingAndMoveDown,
        style: PlutoGridStyleConfig(
          gridBackgroundColor: cs.surface,
          rowColor: cs.surface,
          oddRowColor: cs.surfaceContainerLowest,
          evenRowColor: cs.surfaceContainerLow,
          activatedColor: cs.primaryContainer.withValues(alpha: 0.5),
          activatedBorderColor: cs.primary,
          inactivatedBorderColor: cs.outline,
          cellColorInEditState: cs.surfaceContainerHighest,
          cellColorInReadOnlyState: cs.surfaceContainer,
          gridBorderColor: cs.outlineVariant,
          borderColor: cs.outlineVariant,
          iconColor: cs.onSurfaceVariant,
          disabledIconColor: cs.outlineVariant,
          menuBackgroundColor: cs.surfaceContainerHigh,
          dragTargetColumnColor: cs.secondaryContainer,
          cellTextStyle: texto,
          columnTextStyle: texto.copyWith(
            fontWeight: Peso.titulo,
            color: cs.onSurfaceVariant,
          ),
          rowHeight: 40,
          columnHeight: 48,
        ),
      ),
    );
  }
}
