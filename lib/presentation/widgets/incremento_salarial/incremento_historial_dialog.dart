import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

const Color _verde = Color(0xFF2E7D32);
const double _anchoMinTablaHist = 660.0;
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

class _ColHist {
  final String label;
  final double? width;
  final int? flex;
  final Alignment align;

  const _ColHist(
    this.label, {
    this.width,
    this.flex,
    this.align = Alignment.centerLeft,
  });

  Widget wrap(Widget child) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Align(alignment: align, child: child),
    );
    return flex != null
        ? Expanded(flex: flex!, child: padded)
        : SizedBox(width: width, child: padded);
  }
}

const List<_ColHist> _colsHist = [
  _ColHist('#', width: 42, align: Alignment.center),
  // _ColHist('CI', width: 85),
  _ColHist('Empleado', flex: 3),
  // _ColHist('Empresa', flex: 2),
  // _ColHist('Caja', flex: 2),
  _ColHist('Cargo', flex: 2),
  _ColHist('Haber Anterior', width: 115, align: Alignment.centerRight),
  _ColHist('Haber Nuevo', width: 115, align: Alignment.centerRight),
  _ColHist('Diferencia', width: 105, align: Alignment.centerRight),
  _ColHist('% Aplicado', width: 88, align: Alignment.centerRight),
];

class IncrementoHistorialDialog extends ConsumerStatefulWidget {
  final List<HistorialIncrementoEntity> historial;
  final int gestion;

  const IncrementoHistorialDialog({
    super.key,
    required this.historial,
    required this.gestion,
  });

  @override
  ConsumerState<IncrementoHistorialDialog> createState() =>
      _IncrementoHistorialDialogState();
}

class _IncrementoHistorialDialogState
    extends ConsumerState<IncrementoHistorialDialog> {
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _dateFmt = DateFormat('dd/MM/yyyy HH:mm');
  final ScrollController _lotesScroll = ScrollController();
  int? _codIncrementoSeleccionado;

  @override
  void initState() {
    super.initState();
    if (widget.historial.isNotEmpty) {
      _codIncrementoSeleccionado = widget.historial.first.codIncremento;
    }
  }

  @override
  void dispose() {
    _lotesScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 24,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080, maxHeight: 780),
        child: SizedBox(
          width: size.width * 0.94,
          height: size.height * 0.88,
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.history_rounded, color: cs.primary, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Historial de Incrementos de Haber Básico (Gestión ${widget.gestion})',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(height: 20),
                if (widget.historial.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'No se registraron incrementos de Haber Básico en esta gestión.',
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 112,
                          child: Scrollbar(
                            controller: _lotesScroll,
                            thumbVisibility: true,
                            child: ListView.separated(
                              controller: _lotesScroll,
                              scrollDirection: Axis.horizontal,
                              itemCount: widget.historial.length,
                              separatorBuilder:
                                  (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, idx) {
                                final item = widget.historial[idx];
                                final selected =
                                    item.codIncremento ==
                                    _codIncrementoSeleccionado;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setState(() {
                                      _codIncrementoSeleccionado =
                                          item.codIncremento;
                                    });
                                  },
                                  child: Container(
                                    width: 285,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          selected
                                              ? cs.primaryContainer.withValues(
                                                alpha: 0.45,
                                              )
                                              : cs.surfaceContainerHighest
                                                  .withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color:
                                            selected
                                                ? cs.primary
                                                : cs.outlineVariant,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Lote #${item.codIncremento} (${item.porcentaje.toStringAsFixed(2)}%)',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: cs.primary,
                                              ),
                                            ),
                                            Text(
                                              item.audFechaI != null
                                                  ? _dateFmt.format(
                                                    item.audFechaI!,
                                                  )
                                                  : '',
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Empleados: ${item.cantidadEmpleados} | SMN: ${_fmt.format(item.smnAnterior)} → ${_fmt.format(item.smnNuevo)}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Diferencia Mensual: +Bs ${_fmt.format(item.totalDiferencia)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _verde,
                                          ),
                                        ),
                                        if (item.observacion.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            item.observacion,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_codIncrementoSeleccionado != null)
                          Expanded(
                            child: _DetalleLoteHistorialTable(
                              key: ValueKey(_codIncrementoSeleccionado),
                              codIncremento: _codIncrementoSeleccionado!,
                              fmt: _fmt,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetalleLoteHistorialTable extends ConsumerStatefulWidget {
  final int codIncremento;
  final NumberFormat fmt;

  const _DetalleLoteHistorialTable({
    super.key,
    required this.codIncremento,
    required this.fmt,
  });

  @override
  ConsumerState<_DetalleLoteHistorialTable> createState() =>
      _DetalleLoteHistorialTableState();
}

class _DetalleLoteHistorialTableState
    extends ConsumerState<_DetalleLoteHistorialTable> {
  final ScrollController _vScroll = ScrollController();
  final ScrollController _hScroll = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  String _search = '';
  String _columnaOrden = '#';
  bool _ordenAsc = true;

  @override
  void dispose() {
    _vScroll.dispose();
    _hScroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSort(String label) {
    setState(() {
      if (_columnaOrden == label) {
        _ordenAsc = !_ordenAsc;
      } else {
        _columnaOrden = label;
        const descInicial = [
          'Haber Anterior',
          'Haber Nuevo',
          'Diferencia',
          '% Aplicado',
        ];
        _ordenAsc = !descInicial.contains(label);
      }
    });
  }

  List<_FilaHistorialIndexada> _filtrarYOrdenar(
    List<HistorialIncrementoDetalleEntity> rows,
  ) {
    final q = _search.trim().toLowerCase();
    final filtradas = <_FilaHistorialIndexada>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (q.isEmpty || r.nombreCompleto.toLowerCase().contains(q)) {
        filtradas.add(_FilaHistorialIndexada(nro: i + 1, item: r));
      }
    }

    filtradas.sort((a, b) {
      int cmp = 0;
      switch (_columnaOrden) {
        case '#':
          cmp = a.nro.compareTo(b.nro);
          break;
        case 'Empleado':
          cmp = a.item.nombreCompleto.toLowerCase().compareTo(
            b.item.nombreCompleto.toLowerCase(),
          );
          break;
        case 'Cargo':
          cmp = a.item.cargo.toLowerCase().compareTo(
            b.item.cargo.toLowerCase(),
          );
          break;
        case 'Haber Anterior':
          cmp = a.item.haberBasicoAnterior.compareTo(
            b.item.haberBasicoAnterior,
          );
          break;
        case 'Haber Nuevo':
          cmp = a.item.haberBasicoNuevo.compareTo(b.item.haberBasicoNuevo);
          break;
        case 'Diferencia':
          cmp = a.item.diferencia.compareTo(b.item.diferencia);
          break;
        case '% Aplicado':
          cmp = a.item.porcentajeAplicado.compareTo(b.item.porcentajeAplicado);
          break;
        default:
          cmp = a.nro.compareTo(b.nro);
      }
      return _ordenAsc ? cmp : -cmp;
    });

    return filtradas;
  }

  @override
  Widget build(BuildContext context) {
    final asyncDet = ref.watch(
      historialIncrementoDetalleProvider(widget.codIncremento),
    );
    final cs = Theme.of(context).colorScheme;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);

    return asyncDet.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error al cargar detalle: $err')),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(child: Text('Sin detalle para este lote.'));
        }

        final items = _filtrarYOrdenar(rows);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barra compacta de búsqueda por nombre completo
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre completo...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon:
                          _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _search = '');
                                },
                              )
                              : null,
                      filled: true,
                      fillColor: cs.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                Text(
                  'Mostrando ${items.length} de ${rows.length} empleado(s)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Grilla estilo Planillas / Aguinaldos con cabecera y pie fijos
            Expanded(
              child:
                  items.isEmpty
                      ? Center(
                        child: Text(
                          'No se encontraron empleados con el filtro actual.',
                          style: TextStyle(
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      )
                      : isMobile
                      ? _buildMobileList(items, cs)
                      : _buildTablaClasica(items, cs),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTablaClasica(
    List<_FilaHistorialIndexada> items,
    ColorScheme cs,
  ) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cs.surface,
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
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _vScroll,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      return _tablaFila(cs, items[index], index);
                    },
                  ),
                ),
              ),
              _tablaTotales(cs, items),
            ],
          );

          if (c.maxWidth >= _anchoMinTablaHist) return tabla;

          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            notificationPredicate: (notif) => notif.depth == 0,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _anchoMinTablaHist,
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
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          for (final col in _colsHist)
            col.wrap(
              InkWell(
                onTap: () => _toggleSort(col.label),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 3,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          col.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color:
                                _columnaOrden == col.label
                                    ? cs.primary
                                    : cs.onSurface.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      if (_columnaOrden == col.label) ...[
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

  Widget _tablaFila(ColorScheme cs, _FilaHistorialIndexada filaIdx, int index) {
    final d = filaIdx.item;
    final bg =
        index.isEven
            ? Colors.transparent
            : cs.surfaceContainerHighest.withValues(alpha: 0.25);

    final cells = <Widget>[
      Text(
        '${filaIdx.nro}',
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: 0.65),
          fontFeatures: _tabular,
        ),
      ),
      // Text(d.ciNumero, style: const TextStyle(fontSize: 12)),
      Text(
        d.nombreCompleto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
      // Text(d.empresa, maxLines: 1, overflow: TextOverflow.ellipsis),
      // Text(d.caja, maxLines: 1, overflow: TextOverflow.ellipsis),
      Text(
        d.cargo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: 0.85),
        ),
      ),
      _num(widget.fmt.format(d.haberBasicoAnterior), color: cs.onSurface),
      _num(
        widget.fmt.format(d.haberBasicoNuevo),
        w: FontWeight.w800,
        color: cs.primary,
      ),
      _num(
        d.diferencia >= 0
            ? '+${widget.fmt.format(d.diferencia)}'
            : widget.fmt.format(d.diferencia),
        w: FontWeight.w700,
        color: d.diferencia > 0 ? _verde : cs.onSurface.withValues(alpha: 0.7),
      ),
      _num(
        '${d.porcentajeAplicado.toStringAsFixed(2)}%',
        color: cs.onSurface.withValues(alpha: 0.8),
      ),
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
          for (var i = 0; i < _colsHist.length; i++)
            _colsHist[i].wrap(cells[i]),
        ],
      ),
    );
  }

  Widget _tablaTotales(ColorScheme cs, List<_FilaHistorialIndexada> items) {
    double sumAnt = 0;
    double sumNue = 0;
    double sumDif = 0;
    for (final f in items) {
      sumAnt += f.item.haberBasicoAnterior;
      sumNue += f.item.haberBasicoNuevo;
      sumDif += f.item.diferencia;
    }

    const blank = SizedBox.shrink();
    final cells = <Widget>[
      blank,
      // blank, // CI comentado
      Text(
        'TOTAL (${items.length})',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: cs.primary,
        ),
      ),
      // blank, // Empresa comentada
      // blank, // Caja comentada
      blank,
      _num(widget.fmt.format(sumAnt), w: FontWeight.w800),
      _num(widget.fmt.format(sumNue), w: FontWeight.w800, color: cs.primary),
      _num(
        sumDif >= 0
            ? '+${widget.fmt.format(sumDif)}'
            : widget.fmt.format(sumDif),
        w: FontWeight.w800,
        color: _verde,
      ),
      blank,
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
          for (var i = 0; i < _colsHist.length; i++)
            _colsHist[i].wrap(cells[i]),
        ],
      ),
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

  Widget _buildMobileList(List<_FilaHistorialIndexada> items, ColorScheme cs) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final d = items[idx].item;
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            dense: true,
            title: Text(
              d.nombreCompleto,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text('${d.empresa} • ${d.caja} • CI: ${d.ciNumero}'),
                Text(d.cargo),
                const SizedBox(height: 3),
                Text(
                  'Ant: Bs ${widget.fmt.format(d.haberBasicoAnterior)}  →  Nuevo: Bs ${widget.fmt.format(d.haberBasicoNuevo)} (+${widget.fmt.format(d.diferencia)} | ${d.porcentajeAplicado.toStringAsFixed(2)}%)',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilaHistorialIndexada {
  final int nro;
  final HistorialIncrementoDetalleEntity item;

  const _FilaHistorialIndexada({required this.nro, required this.item});
}
