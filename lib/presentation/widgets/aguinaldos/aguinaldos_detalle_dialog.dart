import 'dart:async';

import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldo_editar_descuento_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_constants.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// ---------------------------------------------------------------------------
// Constantes y formateadores compartidos (Consistentes con Planillas)
// ---------------------------------------------------------------------------

const Color _verde = Color(0xFF2E7D32);

/// Ancho mínimo de la tabla clásica de aguinaldos. Si el diálogo es más angosto,
/// la tabla completa (cabecera, filas y totales) se desplaza junta horizontalmente.
const double _anchoMinTabla = 1350;

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

final NumberFormat _fmtBs = NumberFormat.currency(
  symbol: 'Bs ',
  decimalDigits: 2,
);
final NumberFormat _fmtNum = NumberFormat('#,##0.00');
final DateFormat _fmtFecha = DateFormat('dd/MM/yyyy');

// ---------------------------------------------------------------------------
// Definición de columnas de la vista clásica
// ---------------------------------------------------------------------------

class _Col {
  final String label;
  final double? width;
  final int? flex;
  final Alignment align;

  const _Col(
    this.label, {
    this.width,
    this.flex,
    this.align = Alignment.centerLeft,
  });

  Widget wrap(Widget child) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Align(alignment: align, child: child),
    );
    return flex != null
        ? Expanded(flex: flex!, child: padded)
        : SizedBox(width: width, child: padded);
  }
}

const List<_Col> _cols = [
  _Col('#', width: 36, align: Alignment.center),
  _Col('Empleado', flex: 3),
  _Col('CI', width: 80),
  _Col('Cargo', flex: 2),
  _Col('F. Ingreso', width: 85, align: Alignment.center),
  _Col('F. Salida', width: 85, align: Alignment.center),
  _Col('Días', width: 52, align: Alignment.center),
  _Col('H. Básico', width: 90, align: Alignment.centerRight),
  _Col('B. Antig.', width: 85, align: Alignment.centerRight),
  _Col('Tot. Ganado', width: 95, align: Alignment.centerRight),
  _Col('Aguinaldo', width: 95, align: Alignment.centerRight),
  _Col('Descuento', width: 145, align: Alignment.centerRight),
  _Col('Líq. a Pagar', width: 105, align: Alignment.centerRight),
];

// ---------------------------------------------------------------------------
// Diálogo Principal: Detalle de Aguinaldo
// ---------------------------------------------------------------------------

class AguinaldosDetalleDialog extends ConsumerStatefulWidget {
  final AguinaldoEntity aguinaldo;

  const AguinaldosDetalleDialog({super.key, required this.aguinaldo});

  @override
  ConsumerState<AguinaldosDetalleDialog> createState() =>
      _AguinaldosDetalleDialogState();
}

class _AguinaldosDetalleDialogState
    extends ConsumerState<AguinaldosDetalleDialog> {
  final ScrollController _hScroll = ScrollController();
  final ScrollController _vScroll = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounceTimer;

  String _columnaOrden = '#';
  bool _ordenAsc = true;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    _hScroll.dispose();
    _vScroll.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val, AguinaldoDetalleNotifier ntf) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      ntf.buscar(val);
    });
  }

  void _toggleSort(String label) {
    setState(() {
      if (_columnaOrden == label) {
        _ordenAsc = !_ordenAsc;
      } else {
        _columnaOrden = label;
        const descInicial = [
          'H. Básico',
          'B. Antig.',
          'Tot. Ganado',
          'Aguinaldo',
          'Descuento',
          'Líq. a Pagar',
        ];
        _ordenAsc = !descInicial.contains(label);
      }
    });
  }

  List<AguinaldoDetalleEntity> _ordenarItems(
    List<AguinaldoDetalleEntity> items,
  ) {
    final list = List<AguinaldoDetalleEntity>.from(items);
    list.sort((a, b) {
      int cmp = 0;
      switch (_columnaOrden) {
        case '#':
          cmp = a.fila.compareTo(b.fila);
          break;
        case 'Empleado':
          cmp = a.nombreCompleto.toLowerCase().compareTo(
            b.nombreCompleto.toLowerCase(),
          );
          break;
        case 'CI':
          cmp = a.ciNumero.compareTo(b.ciNumero);
          break;
        case 'Cargo':
          cmp = a.cargo.toLowerCase().compareTo(b.cargo.toLowerCase());
          break;
        case 'F. Ingreso':
          if (a.fechaIngreso == null && b.fechaIngreso == null) {
            cmp = 0;
          } else if (a.fechaIngreso == null) {
            cmp = -1;
          } else if (b.fechaIngreso == null) {
            cmp = 1;
          } else {
            cmp = a.fechaIngreso!.compareTo(b.fechaIngreso!);
          }
          break;
        case 'F. Salida':
          if (a.fechaSalida == null && b.fechaSalida == null) {
            cmp = 0;
          } else if (a.fechaSalida == null) {
            cmp = -1;
          } else if (b.fechaSalida == null) {
            cmp = 1;
          } else {
            cmp = a.fechaSalida!.compareTo(b.fechaSalida!);
          }
          break;
        case 'Días':
          cmp = a.diasTrabajados.compareTo(b.diasTrabajados);
          break;
        case 'H. Básico':
          cmp = a.haberBasico.compareTo(b.haberBasico);
          break;
        case 'B. Antig.':
          cmp = a.bonoAntiguedad.compareTo(b.bonoAntiguedad);
          break;
        case 'Tot. Ganado':
          cmp = a.totalGanado.compareTo(b.totalGanado);
          break;
        case 'Aguinaldo':
          cmp = a.aguinaldo.compareTo(b.aguinaldo);
          break;
        case 'Descuento':
          cmp = a.descuento.compareTo(b.descuento);
          break;
        case 'Líq. a Pagar':
          cmp = a.liquidoPagable.compareTo(b.liquidoPagable);
          break;
        default:
          cmp = a.fila.compareTo(b.fila);
      }
      return _ordenAsc ? cmp : -cmp;
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final aguinaldo = widget.aguinaldo;
    final st = ref.watch(aguinaldoDetalleProvider(aguinaldo.codAguinaldo));
    final ntf = ref.read(
      aguinaldoDetalleProvider(aguinaldo.codAguinaldo).notifier,
    );
    final cs = Theme.of(context).colorScheme;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);
    final size = MediaQuery.of(context).size;
    final pad = isMobile ? 12.0 : 20.0;

    final primerItem = st.items.isNotEmpty ? st.items.first : null;
    final double totalLiquido =
        primerItem?.totalLiquidoPagable ?? aguinaldo.totalLiquido;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 24,
        vertical: 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1600, maxHeight: 920),
        child: SizedBox(
          width: size.width * 0.96,
          height: size.height * 0.92,
          child: Column(
            children: [
              _buildHeader(cs, aguinaldo, totalLiquido, isMobile),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, pad, pad, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildToolbar(cs, ntf, isMobile),
                      const SizedBox(height: 12),
                      Expanded(child: _buildBody(cs, st, ntf, isMobile)),
                      const SizedBox(height: 8),
                      _buildPaginacion(cs, st, ntf),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Cabecera (Consistente con Planillas y Responsiva)
  // -------------------------------------------------------------------------

  Widget _buildHeader(
    ColorScheme cs,
    AguinaldoEntity a,
    double totalLiquido,
    bool isMobile,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 24,
        isMobile ? 10 : 16,
        isMobile ? 6 : 12,
        isMobile ? 10 : 16,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.4),
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 10),
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.card_giftcard_rounded,
              color: cs.onPrimary,
              size: isMobile ? 20 : 26,
            ),
          ),
          SizedBox(width: isMobile ? 10 : 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, colConstraints) {
                final double chipMaxW = isMobile
                    ? (colConstraints.maxWidth - 4).clamp(120.0, 400.0)
                    : 360.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'DETALLE DE AGUINALDO',
                      style: TextStyle(
                        fontSize: isMobile ? 10 : 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.empresa,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 21,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _chipInfo(
                          cs,
                          Icons.point_of_sale_rounded,
                          'Caja: ${a.caja}',
                          maxWidth: chipMaxW,
                        ),
                        _chipInfo(
                          cs,
                          Icons.calendar_today_rounded,
                          '${formatTipoAguinaldo(a.tipo)} ${a.gestion}',
                          maxWidth: chipMaxW,
                        ),
                        _chipInfo(
                          cs,
                          Icons.flag_outlined,
                          'Estado: ${a.estado}',
                          maxWidth: chipMaxW,
                        ),
                        if (isMobile)
                          _chipInfo(
                            cs,
                            Icons.payments_outlined,
                            'Total Líquido: ${_fmtBs.format(totalLiquido)}',
                            strong: true,
                            maxWidth: chipMaxW,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _verde.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'TOTAL LÍQUIDO',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _fmtBs.format(totalLiquido),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _verde,
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            tooltip: 'Cerrar',
          ),
        ],
      ),
    );
  }

  Widget _chipInfo(
    ColorScheme cs,
    IconData icon,
    String text, {
    bool strong = false,
    double? maxWidth,
  }) {
    final color = strong ? _verde : cs.onSurface.withValues(alpha: 0.75);
    return Tooltip(
      message: text,
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        constraints:
            maxWidth != null ? BoxConstraints(maxWidth: maxWidth) : null,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
        decoration: BoxDecoration(
          color: cs.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                strong
                    ? _verde.withValues(alpha: 0.4)
                    : cs.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Barra de herramientas (Búsqueda)
  // -------------------------------------------------------------------------

  Widget _buildToolbar(
    ColorScheme cs,
    AguinaldoDetalleNotifier ntf,
    bool isMobile,
  ) {
    final search = TextField(
      controller: _searchCtrl,
      decoration: InputDecoration(
        hintText: 'Buscar empleado...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon:
            _searchCtrl.text.isNotEmpty
                ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _debounceTimer?.cancel();
                    _searchCtrl.clear();
                    ntf.buscar('');
                  },
                )
                : null,
        filled: true,
        fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      onChanged: (val) => _onSearchChanged(val, ntf),
    );

    if (isMobile) return search;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: search,
    );
  }

  // -------------------------------------------------------------------------
  // Cuerpo del Diálogo
  // -------------------------------------------------------------------------

  Widget _buildBody(
    ColorScheme cs,
    AguinaldoDetalleState st,
    AguinaldoDetalleNotifier ntf,
    bool isMobile,
  ) {
    if (st.cargando && st.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: cs.onSurface.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 8),
            Text(
              'No se encontraron registros de detalle.',
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)),
            ),
          ],
        ),
      );
    }

    final bool isEjecutado =
        widget.aguinaldo.estado.toUpperCase() == 'EJECUTADO';

    final contenido =
        isMobile
            ? _buildMobileListView(cs, st.items, isEjecutado, ntf)
            : _buildTablaClasica(cs, st, isEjecutado, ntf);

    return Column(
      children: [
        if (st.cargando)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        Expanded(child: contenido),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Vista Clásica (Tabla con totales integrados y sticky scroll)
  // -------------------------------------------------------------------------

  Widget _buildTablaClasica(
    ColorScheme cs,
    AguinaldoDetalleState st,
    bool isEjecutado,
    AguinaldoDetalleNotifier ntf,
  ) {
    final AguinaldoDetalleEntity totales = st.items.first;
    final itemsOrdenados = _ordenarItems(st.items);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final tabla = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tablaHeader(cs),
              Expanded(
                child: Scrollbar(
                  controller: _vScroll,
                  child: ListView.builder(
                    controller: _vScroll,
                    itemCount: itemsOrdenados.length,
                    itemBuilder: (context, index) {
                      final emp = itemsOrdenados[index];
                      return _tablaFila(cs, emp, index, isEjecutado, ntf);
                    },
                  ),
                ),
              ),
              _tablaTotales(cs, totales),
            ],
          );

          if (c.maxWidth >= _anchoMinTabla) return tabla;

          // Si la pantalla es más angosta, toda la tabla (con cabecera y totales)
          // se desplaza junta para mantener columnas exactamente alineadas.
          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _anchoMinTabla,
                height: c.maxHeight,
                child: tabla,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tablaHeader(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
      child: Row(
        children: [
          for (final c in _cols)
            c.wrap(
              InkWell(
                onTap: () => _toggleSort(c.label),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          c.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color:
                                _columnaOrden == c.label
                                    ? cs.primary
                                    : cs.onSurface.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      if (_columnaOrden == c.label) ...[
                        const SizedBox(width: 2),
                        Icon(
                          _ordenAsc
                              ? Icons.arrow_drop_up_rounded
                              : Icons.arrow_drop_down_rounded,
                          size: 16,
                          color: cs.primary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tablaFila(
    ColorScheme cs,
    AguinaldoDetalleEntity e,
    int index,
    bool isEjecutado,
    AguinaldoDetalleNotifier ntf,
  ) {
    final isInactivo = !e.esActivo;
    final bg =
        isInactivo
            ? cs.errorContainer.withValues(alpha: 0.16)
            : (index.isEven
                ? Colors.transparent
                : cs.surfaceContainerHighest.withValues(alpha: 0.25));
    final muted = cs.onSurface.withValues(alpha: 0.6);

    final cells = <Widget>[
      Text('${e.fila}', style: TextStyle(fontSize: 12, color: muted)),
      _celdaEmpleado(cs, e),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(e.ciNumero, style: const TextStyle(fontSize: 12.5)),
      ),
      Text(
        e.cargo,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
      _celdaFecha(e.fechaIngreso, null),
      _celdaFecha(e.fechaSalida, cs.error),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '${e.diasTrabajados}',
          maxLines: 1,
          style: const TextStyle(fontSize: 12.5, fontFeatures: _tabular),
        ),
      ),
      _num(_fmtNum.format(e.haberBasico)),
      _num(_fmtNum.format(e.bonoAntiguedad)),
      _num(_fmtNum.format(e.totalGanado), w: FontWeight.w700, color: _verde),
      _num(_fmtNum.format(e.aguinaldo), w: FontWeight.w700),
      _celdaDescuento(cs, e, isEjecutado, ntf),
      _num(_fmtNum.format(e.liquidoPagable), w: FontWeight.w800, color: _verde),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _cols.length; i++) _cols[i].wrap(cells[i]),
        ],
      ),
    );
  }

  Widget _celdaEmpleado(ColorScheme cs, AguinaldoDetalleEntity e) {
    final isInactivo = !e.esActivo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                e.nombreCompleto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isInactivo ? Colors.red.shade900 : null,
                ),
              ),
            ),
            if (isInactivo) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: 'Empleado inactivo / retirado',
                child: Icon(
                  Icons.person_off_outlined,
                  size: 14,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _celdaFecha(DateTime? d, Color? color) {
    return Text(
      d == null ? '—' : _fmtFecha.format(d),
      style: TextStyle(fontSize: 12, color: d == null ? null : color),
    );
  }

  Widget _num(String s, {FontWeight? w, Color? color}) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        s,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: w,
          color: color,
          fontFeatures: _tabular,
        ),
      ),
    );
  }

  Widget _celdaDescuento(
    ColorScheme cs,
    AguinaldoDetalleEntity emp,
    bool isEjecutado,
    AguinaldoDetalleNotifier ntf,
  ) {
    final tieneDesc = emp.descuento > 0;
    final puedeEditar =
        !isEjecutado && tienePermisoDeBoton(ref, 'btnAplicarDescuentoAguinaldo');

    return InkWell(
      onTap:
          puedeEditar
              ? () => _mostrarDialogoEditarDescuento(context, emp, ntf)
              : null,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (puedeEditar) ...[
                Icon(
                  Icons.edit_note_rounded,
                  size: 16,
                  color:
                      tieneDesc
                          ? Colors.orange.shade800
                          : cs.outline.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 2),
              ],
              if (emp.motivoDescuento != null &&
                  emp.motivoDescuento!.trim().isNotEmpty) ...[
                Tooltip(
                  message: emp.motivoDescuento!,
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: Colors.orange.shade800,
                  ),
                ),
                const SizedBox(width: 2),
              ],
              if (emp.saldoPrestamo > 0) ...[
                Tooltip(
                  message:
                      'Préstamos pendientes: ${_fmtBs.format(emp.saldoPrestamo)}',
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 13,
                    color: Colors.amber.shade900,
                  ),
                ),
                const SizedBox(width: 2),
              ],
              _num(
                _fmtNum.format(emp.descuento),
                w: tieneDesc ? FontWeight.w700 : null,
                color: tieneDesc ? Colors.orange.shade800 : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tablaTotales(ColorScheme cs, AguinaldoDetalleEntity t) {
    const blank = SizedBox.shrink();
    final cells = <Widget>[
      blank,
      Text(
        'TOTALES (Bs)',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: cs.primary,
        ),
      ),
      blank,
      blank,
      blank,
      blank,
      blank,
      _num(_fmtNum.format(t.totalHaberBasico), w: FontWeight.w800),
      _num(_fmtNum.format(t.totalBonoAntiguedad), w: FontWeight.w800),
      _num(_fmtNum.format(t.sumTotalGanado), w: FontWeight.w800, color: _verde),
      _num(_fmtNum.format(t.totalAguinaldo), w: FontWeight.w800),
      _num(
        _fmtNum.format(t.totalDescuento),
        w: FontWeight.w800,
        color: t.totalDescuento > 0 ? Colors.orange.shade800 : null,
      ),
      _num(
        _fmtNum.format(t.totalLiquidoPagable),
        w: FontWeight.w800,
        color: _verde,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.3),
        border: Border(
          top: BorderSide(color: cs.primary.withValues(alpha: 0.35)),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _cols.length; i++) _cols[i].wrap(cells[i]),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Paginación (Consistente con Planillas, por defecto 100 registros)
  // -------------------------------------------------------------------------

  Widget _buildPaginacion(
    ColorScheme cs,
    AguinaldoDetalleState st,
    AguinaldoDetalleNotifier ntf,
  ) {
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total registros: ${st.totalRegistros}',
                style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)),
              ),
              const SizedBox(width: 16),
              const Text('Mostrar: '),
              DropdownButton<int>(
                value:
                    [15, 30, 50, 100, 200].contains(st.tamanoPagina)
                        ? st.tamanoPagina
                        : 100,
                isDense: true,
                underline: const SizedBox(),
                items:
                    [15, 30, 50, 100, 200]
                        .map(
                          (e) => DropdownMenuItem(value: e, child: Text('$e')),
                        )
                        .toList(),
                onChanged: (v) {
                  if (v != null) ntf.cambiarTamanoPagina(v);
                },
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Página ${st.pagina} de ${st.totalPaginas}'),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed:
                    st.pagina > 1
                        ? () => ntf.cambiarPagina(st.pagina - 1)
                        : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed:
                    st.pagina < st.totalPaginas
                        ? () => ntf.cambiarPagina(st.pagina + 1)
                        : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Vista Móvil (Tarjetas Responsivas sin desbordamiento)
  // -------------------------------------------------------------------------

  Widget _buildMobileListView(
    ColorScheme cs,
    List<AguinaldoDetalleEntity> items,
    bool isEjecutado,
    AguinaldoDetalleNotifier ntf,
  ) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder:
          (context, i) =>
              _buildMobileDetalleCard(context, items[i], cs, isEjecutado, ntf),
    );
  }

  Widget _buildMobileDetalleCard(
    BuildContext context,
    AguinaldoDetalleEntity emp,
    ColorScheme cs,
    bool isEjecutado,
    AguinaldoDetalleNotifier ntf,
  ) {
    final isInactivo = !emp.esActivo;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color:
              isInactivo
                  ? Colors.red.withValues(alpha: 0.4)
                  : cs.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      color:
          isInactivo
              ? Colors.red.withValues(alpha: 0.04)
              : cs.surfaceContainerHighest.withValues(alpha: 0.2),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isInactivo
                            ? Colors.red.withValues(alpha: 0.15)
                            : cs.primaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '#${emp.fila}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isInactivo ? Colors.red.shade900 : cs.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        emp.nombreCompleto,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color:
                              isInactivo ? Colors.red.shade900 : cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'CI: ${emp.ciNumero}  •  ${emp.cargo}',
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              isInactivo
                                  ? Colors.red.shade800
                                  : cs.onSurface.withValues(alpha: 0.7),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (isInactivo)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'INACTIVO',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 11.5,
                      color: cs.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Ingreso: ${emp.fechaIngreso != null ? _fmtFecha.format(emp.fechaIngreso!) : '-'}',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
                if (emp.fechaSalida != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.event_busy_rounded,
                        size: 11.5,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Salida: ${_fmtFecha.format(emp.fechaSalida!)}',
                        style: const TextStyle(fontSize: 11, color: Colors.red),
                      ),
                    ],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timelapse_rounded,
                      size: 11.5,
                      color: cs.outline,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Días: ${emp.diasTrabajados}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniField(
                    'Haber Básico',
                    _fmtBs.format(emp.haberBasico),
                    cs,
                  ),
                  _buildMiniField(
                    'B. Antigüedad',
                    _fmtBs.format(emp.bonoAntiguedad),
                    cs,
                  ),
                  _buildMiniField(
                    'Total Ganado',
                    _fmtBs.format(emp.totalGanado),
                    cs,
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aguinaldo Fiscal',
                        style: TextStyle(
                          fontSize: 10,
                          color: cs.onSurface.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _fmtBs.format(emp.aguinaldo),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                () {
                  final puedeEditarDescuento =
                      !isEjecutado &&
                      tienePermisoDeBoton(ref, 'btnAplicarDescuentoAguinaldo');
                  return InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap:
                        puedeEditarDescuento
                            ? () => _mostrarDialogoEditarDescuento(
                              context,
                              emp,
                              ntf,
                            )
                            : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            emp.descuento > 0
                                ? Colors.orange.withValues(alpha: 0.12)
                                : cs.surfaceContainerHighest.withValues(
                                  alpha: 0.25,
                                ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              emp.descuento > 0
                                  ? Colors.orange.withValues(alpha: 0.45)
                                  : cs.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Descuento',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            emp.descuento > 0
                                                ? Colors.orange.shade800
                                                : cs.outline,
                                      ),
                                    ),
                                    if (emp.motivoDescuento != null &&
                                        emp.motivoDescuento!
                                            .trim()
                                            .isNotEmpty) ...[
                                      const SizedBox(width: 3),
                                      Tooltip(
                                        message: emp.motivoDescuento!,
                                        child: Icon(
                                          Icons.info_outline_rounded,
                                          size: 12,
                                          color: Colors.orange.shade800,
                                        ),
                                      ),
                                    ],
                                    if (emp.saldoPrestamo > 0) ...[
                                      const SizedBox(width: 3),
                                      Tooltip(
                                        message:
                                            'Préstamos pendientes: ${_fmtBs.format(emp.saldoPrestamo)}',
                                        child: Icon(
                                          Icons.account_balance_wallet_outlined,
                                          size: 12,
                                          color: Colors.amber.shade900,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  _fmtBs.format(emp.descuento),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        emp.descuento > 0
                                            ? Colors.orange.shade900
                                            : cs.onSurface.withValues(
                                              alpha: 0.7,
                                            ),
                                  ),
                                ),
                              ],
                            ),
                            if (puedeEditarDescuento) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.edit_note_rounded,
                                size: 16,
                                color: cs.primary,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }(),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Líq. a Pagar',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _fmtBs.format(emp.liquidoPagable),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniField(
    String label,
    String value,
    ColorScheme cs, {
    bool isBold = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            color: cs.onSurface.withValues(alpha: 0.65),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }

  Future<void> _mostrarDialogoEditarDescuento(
    BuildContext context,
    AguinaldoDetalleEntity emp,
    AguinaldoDetalleNotifier ntf,
  ) async {
    await showDialog(
      context: context,
      builder: (_) => AguinaldoEditarDescuentoDialog(emp: emp, ntf: ntf),
    );
  }
}
