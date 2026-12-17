import 'dart:async';

import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

const Color _verde = Color(0xFF2E7D32);
const double _anchoMinTablaDet = 1380.0;
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Permite únicamente dígitos y como máximo un punto decimal con hasta 2 decimales.
class _DecimalInputFormatter extends TextInputFormatter {
  final RegExp _regExp = RegExp(r'^\d*(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    if (_regExp.hasMatch(newValue.text)) {
      return newValue;
    }
    return oldValue;
  }
}

class _ColRetroDet {
  final String label;
  final double? width;
  final int? flex;
  final Alignment align;
  final bool sortable;

  const _ColRetroDet(
    this.label, {
    this.width,
    this.flex,
    this.align = Alignment.centerLeft,
    this.sortable = true,
  });

  Widget wrap(Widget child) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: Align(alignment: align, child: child),
    );
    return flex != null
        ? Expanded(flex: flex!, child: padded)
        : SizedBox(width: width, child: padded);
  }
}

List<_ColRetroDet> _buildColsDet(bool editable) => [
  const _ColRetroDet('#', width: 36, align: Alignment.center),
  // const _ColRetroDet('CI', width: 80),
  const _ColRetroDet('Empleado', flex: 3),
  const _ColRetroDet('Cargo', flex: 2),
  const _ColRetroDet('F. Ingreso', width: 82, align: Alignment.center),
  const _ColRetroDet('HB Ant.', width: 78, align: Alignment.centerRight),
  const _ColRetroDet('BA Ant.', width: 72, align: Alignment.centerRight),
  const _ColRetroDet('HB Ene', width: 70, align: Alignment.centerRight),
  const _ColRetroDet('BA Ene', width: 68, align: Alignment.centerRight),
  const _ColRetroDet('HB Feb', width: 70, align: Alignment.centerRight),
  const _ColRetroDet('BA Feb', width: 68, align: Alignment.centerRight),
  const _ColRetroDet('HB Mar', width: 70, align: Alignment.centerRight),
  const _ColRetroDet('BA Mar', width: 68, align: Alignment.centerRight),
  const _ColRetroDet('HB Abr', width: 70, align: Alignment.centerRight),
  const _ColRetroDet('BA Abr', width: 68, align: Alignment.centerRight),
  const _ColRetroDet('Tot. Ganado', width: 88, align: Alignment.centerRight),
  const _ColRetroDet('AFP', width: 78, align: Alignment.centerRight),
  const _ColRetroDet('Otros Desc.', width: 80, align: Alignment.centerRight),
  const _ColRetroDet('Líquido', width: 88, align: Alignment.centerRight),
  if (editable)
    const _ColRetroDet(
      'Acción',
      width: 48,
      align: Alignment.center,
      sortable: false,
    ),
];

class IncrementoRetroDetalleDialog extends ConsumerStatefulWidget {
  final PlanillaRetroactivoEntity cabecera;

  const IncrementoRetroDetalleDialog({super.key, required this.cabecera});

  @override
  ConsumerState<IncrementoRetroDetalleDialog> createState() =>
      _IncrementoRetroDetalleDialogState();
}

class _IncrementoRetroDetalleDialogState
    extends ConsumerState<IncrementoRetroDetalleDialog> {
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');

  final ScrollController _vScroll = ScrollController();
  final ScrollController _hScroll = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounceTimer;

  String _columnaOrden = '#';
  bool _ordenAsc = true;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _vScroll.dispose();
    _hScroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val, PlanillaRetroDetalleNotifier ntf) {
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      ntf.setSearch(val);
    });
  }

  void _toggleSort(String label) {
    setState(() {
      if (_columnaOrden == label) {
        _ordenAsc = !_ordenAsc;
      } else {
        _columnaOrden = label;
        const ascInicial = ['#', 'Empleado', 'Cargo', 'F. Ingreso'];
        _ordenAsc = ascInicial.contains(label);
      }
    });
  }

  List<PlanillaRetroactivoDetalleEntity> _ordenarItems(
    List<PlanillaRetroactivoDetalleEntity> items,
  ) {
    final list = List<PlanillaRetroactivoDetalleEntity>.from(items);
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
        case 'HB Ant.':
          cmp = a.haberBasicoAnterior.compareTo(b.haberBasicoAnterior);
          break;
        case 'BA Ant.':
          cmp = a.bonoAntiguedadAnterior.compareTo(b.bonoAntiguedadAnterior);
          break;
        case 'HB Ene':
          cmp = a.hbEnero.compareTo(b.hbEnero);
          break;
        case 'BA Ene':
          cmp = a.baEnero.compareTo(b.baEnero);
          break;
        case 'HB Feb':
          cmp = a.hbFebrero.compareTo(b.hbFebrero);
          break;
        case 'BA Feb':
          cmp = a.baFebrero.compareTo(b.baFebrero);
          break;
        case 'HB Mar':
          cmp = a.hbMarzo.compareTo(b.hbMarzo);
          break;
        case 'BA Mar':
          cmp = a.baMarzo.compareTo(b.baMarzo);
          break;
        case 'HB Abr':
          cmp = a.hbAbril.compareTo(b.hbAbril);
          break;
        case 'BA Abr':
          cmp = a.baAbril.compareTo(b.baAbril);
          break;
        case 'Tot. Ganado':
          cmp = a.totalGanado.compareTo(b.totalGanado);
          break;
        case 'AFP':
          cmp = a.afp.compareTo(b.afp);
          break;
        case 'Otros Desc.':
          cmp = a.otrosDescuentos.compareTo(b.otrosDescuentos);
          break;
        case 'Líquido':
          cmp = a.liquido.compareTo(b.liquido);
          break;
        default:
          cmp = a.fila.compareTo(b.fila);
      }
      return _ordenAsc ? cmp : -cmp;
    });
    return list;
  }

  Future<void> _abrirEditorEmpleado(
    BuildContext context,
    PlanillaRetroactivoDetalleEntity item,
    PlanillaRetroDetalleNotifier ntf,
  ) async {
    final hbEneCtrl = TextEditingController(
      text: item.hbEnero.toStringAsFixed(2),
    );
    final baEneCtrl = TextEditingController(
      text: item.baEnero.toStringAsFixed(2),
    );
    final hbFebCtrl = TextEditingController(
      text: item.hbFebrero.toStringAsFixed(2),
    );
    final baFebCtrl = TextEditingController(
      text: item.baFebrero.toStringAsFixed(2),
    );
    final hbMarCtrl = TextEditingController(
      text: item.hbMarzo.toStringAsFixed(2),
    );
    final baMarCtrl = TextEditingController(
      text: item.baMarzo.toStringAsFixed(2),
    );
    final hbAbrCtrl = TextEditingController(
      text: item.hbAbril.toStringAsFixed(2),
    );
    final baAbrCtrl = TextEditingController(
      text: item.baAbril.toStringAsFixed(2),
    );
    final otrosCtrl = TextEditingController(
      text: item.otrosDescuentos.toStringAsFixed(2),
    );

    final uid = ref.read(userProvider)?.codUsuario ?? 0;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Editar Retroactivo - ${item.nombreCompleto}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.ajusteManual
                        ? 'Esta fila tiene ajustes manuales: se conservan al recalcular la planilla.'
                        : 'Los montos que guarde se conservarán al recalcular la planilla.',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  _buildMesRow('Enero', hbEneCtrl, baEneCtrl),
                  const SizedBox(height: 10),
                  _buildMesRow('Febrero', hbFebCtrl, baFebCtrl),
                  const SizedBox(height: 10),
                  _buildMesRow('Marzo', hbMarCtrl, baMarCtrl),
                  const SizedBox(height: 10),
                  _buildMesRow('Abril', hbAbrCtrl, baAbrCtrl),
                  const Divider(height: 24),
                  TextField(
                    controller: otrosCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [_DecimalInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Otros Descuentos (Bs)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (item.ajusteManual)
              TextButton.icon(
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Volver al cálculo automático'),
                onPressed: () async {
                  final r = await ntf.quitarAjuste(
                    codPlanillaRetroDet: item.codPlanillaRetroDet,
                    audUsuarioI: uid,
                  );
                  if (!ctx.mounted) return;
                  if (r.mensaje.isNotEmpty) {
                    avisar(ctx, r.mensaje, esError: !r.ok);
                  }
                  if (r.ok) Navigator.pop(ctx);
                },
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.save_rounded),
              label: const Text('Guardar y Recalcular'),
              onPressed: () async {
                final r = await ntf.editarDetalle(
                  codPlanillaRetroDet: item.codPlanillaRetroDet,
                  codEmpleado: item.codEmpleado,
                  hbEnero: double.tryParse(hbEneCtrl.text) ?? item.hbEnero,
                  baEnero: double.tryParse(baEneCtrl.text) ?? item.baEnero,
                  hbFebrero: double.tryParse(hbFebCtrl.text) ?? item.hbFebrero,
                  baFebrero: double.tryParse(baFebCtrl.text) ?? item.baFebrero,
                  hbMarzo: double.tryParse(hbMarCtrl.text) ?? item.hbMarzo,
                  baMarzo: double.tryParse(baMarCtrl.text) ?? item.baMarzo,
                  hbAbril:
                      double.tryParse(hbAbrilCtrlText(hbAbrCtrl)) ??
                      item.hbAbril,
                  baAbril: double.tryParse(baAbrCtrl.text) ?? item.baAbril,
                  otrosDescuentos:
                      double.tryParse(otrosCtrl.text) ?? item.otrosDescuentos,
                  audUsuarioI: uid,
                );
                if (!ctx.mounted) return;
                if (r.mensaje.isNotEmpty) {
                  avisar(ctx, r.mensaje, esError: !r.ok);
                }
                if (r.ok) Navigator.pop(ctx);
              },
            ),
          ],
        );
      },
    );
  }

  String hbAbrilCtrlText(TextEditingController c) => c.text;

  Widget _buildMesRow(
    String mes,
    TextEditingController hbCtrl,
    TextEditingController baCtrl,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 75,
          child: Text(mes, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: TextField(
            controller: hbCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_DecimalInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Haber Básico',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: baCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_DecimalInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Bono Antigüedad',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final codPlanillaRetro = widget.cabecera.codPlanillaRetro;
    final st = ref.watch(planillaRetroDetalleProvider(codPlanillaRetro));
    final ntf = ref.read(
      planillaRetroDetalleProvider(codPlanillaRetro).notifier,
    );
    final cs = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;
    final isMobile = ResponsiveUtilsBosque.isMobile(context);
    final bool editable = widget.cabecera.estado.toUpperCase() != 'EJECUTADO';

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 20,
        vertical: isMobile ? 12 : 20,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1680, maxHeight: 900),
        child: SizedBox(
          width: size.width * (isMobile ? 0.98 : 0.96),
          height: size.height * (isMobile ? 0.94 : 0.90),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 10 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabecera limpia sin botones duplicados de PDF/Excel
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      color: cs.primary,
                      size: isMobile ? 22 : 26,
                    ),
                    SizedBox(width: isMobile ? 8 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.cabecera.empresa} — ${widget.cabecera.caja}',
                            style: TextStyle(
                              fontSize: isMobile ? 14.5 : 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isMobile
                                ? 'Gestión ${widget.cabecera.gestion} • ${widget.cabecera.porcentaje.toStringAsFixed(2)}% • ${widget.cabecera.estado}'
                                : 'Gestión ${widget.cabecera.gestion} • Incremento ${widget.cabecera.porcentaje.toStringAsFixed(2)}% • SMN ${_fmt.format(widget.cabecera.smnAnterior)} → ${_fmt.format(widget.cabecera.smnNuevo)} • Estado: ${widget.cabecera.estado}',
                            style: TextStyle(
                              fontSize: isMobile ? 11 : 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Divider(height: isMobile ? 14 : 20),

                // Barra compacta de búsqueda por nombre completo
                if (isMobile)
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 34,
                          child: TextField(
                            controller: _searchCtrl,
                            style: const TextStyle(fontSize: 12.5),
                            decoration: InputDecoration(
                              hintText: 'Buscar por nombre...',
                              hintStyle: const TextStyle(fontSize: 12),
                              prefixIcon: const Icon(Icons.search, size: 16),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              suffixIcon:
                                  _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.clear, size: 15),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() {});
                                          ntf.setSearch('');
                                        },
                                      )
                                      : null,
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              filled: true,
                              fillColor: cs.surfaceContainerHighest.withValues(
                                alpha: 0.4,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                            onChanged: (val) => _onSearchChanged(val, ntf),
                            onSubmitted: (val) => ntf.setSearch(val),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${st.totalRegistros} emp.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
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
                                        setState(() {});
                                        ntf.setSearch('');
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
                          onChanged: (val) => _onSearchChanged(val, ntf),
                          onSubmitted: (val) => ntf.setSearch(val),
                        ),
                      ),
                      Text(
                        '${st.totalRegistros} empleado(s) en esta caja',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),

                // Grilla estilo Planillas / Aguinaldos con cabecera y totales fijos
                Expanded(
                  child:
                      st.cargando
                          ? const Center(child: CircularProgressIndicator())
                          : st.items.isEmpty
                          ? Center(
                            child: Text(
                              'No se encontraron registros.',
                              style: TextStyle(
                                color: cs.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          )
                          : isMobile
                          ? _buildMobileList(context, st, ntf, editable, cs)
                          : _buildTablaClasica(context, st, ntf, editable, cs),
                ),

                // Barra de paginación inferior compacta con selector de filas
                const SizedBox(height: 6),
                if (isMobile)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Filas: ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value:
                                  [
                                        15,
                                        30,
                                        50,
                                        100,
                                        200,
                                      ].contains(st.tamanoPagina)
                                      ? st.tamanoPagina
                                      : 100,
                              isDense: true,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                              items:
                                  const [15, 30, 50, 100, 200]
                                      .map(
                                        (e) => DropdownMenuItem(
                                          value: e,
                                          child: Text('$e'),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (v) {
                                if (v != null) ntf.cambiarTamano(v);
                              },
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Pág. ${st.pagina}/${st.totalPaginas}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.chevron_left, size: 20),
                              onPressed:
                                  st.pagina > 1
                                      ? () => ntf.cambiarPagina(st.pagina - 1)
                                      : null,
                            ),
                          ),
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.chevron_right, size: 20),
                              onPressed:
                                  st.pagina < st.totalPaginas
                                      ? () => ntf.cambiarPagina(st.pagina + 1)
                                      : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Mostrando página ${st.pagina} de ${st.totalPaginas} (${st.totalRegistros} empleados)',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            'Mostrar: ',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value:
                                  [
                                        15,
                                        30,
                                        50,
                                        100,
                                        200,
                                      ].contains(st.tamanoPagina)
                                      ? st.tamanoPagina
                                      : 100,
                              isDense: true,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                              items:
                                  const [15, 30, 50, 100, 200]
                                      .map(
                                        (e) => DropdownMenuItem(
                                          value: e,
                                          child: Text('$e'),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (v) {
                                if (v != null) ntf.cambiarTamano(v);
                              },
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.chevron_left),
                            onPressed:
                                st.pagina > 1
                                    ? () => ntf.cambiarPagina(st.pagina - 1)
                                    : null,
                          ),
                          Text(
                            '${st.pagina} / ${st.totalPaginas}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTablaClasica(
    BuildContext context,
    PlanillaRetroDetalleState st,
    PlanillaRetroDetalleNotifier ntf,
    bool editable,
    ColorScheme cs,
  ) {
    final cols = _buildColsDet(editable);
    final itemsOrdenados = _ordenarItems(st.items);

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
              _tablaHeader(cs, cols),
              Expanded(
                child: Scrollbar(
                  controller: _vScroll,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _vScroll,
                    itemCount: itemsOrdenados.length,
                    itemBuilder: (context, index) {
                      return _tablaFila(
                        context,
                        cs,
                        cols,
                        itemsOrdenados[index],
                        ntf,
                        editable,
                        index,
                      );
                    },
                  ),
                ),
              ),
              _tablaTotales(cs, cols, st, editable),
            ],
          );

          if (c.maxWidth >= _anchoMinTablaDet) return tabla;

          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            notificationPredicate: (notif) => notif.depth == 0,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _anchoMinTablaDet,
                height: c.maxHeight,
                child: tabla,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tablaHeader(ColorScheme cs, List<_ColRetroDet> cols) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          for (final col in cols)
            col.wrap(
              !col.sortable
                  ? Text(
                    col.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: cs.onSurface.withValues(alpha: 0.75),
                    ),
                  )
                  : InkWell(
                    onTap: () => _toggleSort(col.label),
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 1,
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
                                letterSpacing: 0.2,
                                color:
                                    _columnaOrden == col.label
                                        ? cs.primary
                                        : cs.onSurface.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                          if (_columnaOrden == col.label) ...[
                            const SizedBox(width: 1),
                            Icon(
                              _ordenAsc
                                  ? Icons.arrow_drop_up_rounded
                                  : Icons.arrow_drop_down_rounded,
                              size: 15,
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

  /// Fila editada a mano: sus montos se conservan al recalcular la planilla.
  Widget _chipAjusteManual() {
    return Tooltip(
      message:
          'Montos ajustados a mano: se conservan al recalcular la planilla. '
          'Para quitarlo, edite la fila y elija "Volver al cálculo automático".',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'Ajuste manual',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade900,
          ),
        ),
      ),
    );
  }

  Widget _tablaFila(
    BuildContext context,
    ColorScheme cs,
    List<_ColRetroDet> cols,
    PlanillaRetroactivoDetalleEntity d,
    PlanillaRetroDetalleNotifier ntf,
    bool editable,
    int index,
  ) {
    final bg =
        index.isEven
            ? Colors.transparent
            : cs.surfaceContainerHighest.withValues(alpha: 0.25);

    final cells = <Widget>[
      Text(
        '${d.fila}',
        style: TextStyle(
          fontSize: 11.5,
          color: cs.onSurface.withValues(alpha: 0.65),
          fontFeatures: _tabular,
        ),
      ),
      // Text(d.ciNumero, style: const TextStyle(fontSize: 12)), // CI comentado
      Row(
        children: [
          Flexible(
            child: Text(
              d.nombreCompleto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          if (d.ajusteManual) ...[
            const SizedBox(width: 6),
            _chipAjusteManual(),
          ],
        ],
      ),
      Text(
        d.cargo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          color: cs.onSurface.withValues(alpha: 0.85),
        ),
      ),
      Text(
        d.fechaIngreso != null ? _dateFmt.format(d.fechaIngreso!) : '—',
        style: TextStyle(
          fontSize: 11.5,
          color: cs.onSurface.withValues(alpha: 0.8),
          fontFeatures: _tabular,
        ),
      ),
      _num(_fmt.format(d.haberBasicoAnterior)),
      _num(_fmt.format(d.bonoAntiguedadAnterior)),
      _num(_fmt.format(d.hbEnero)),
      _num(_fmt.format(d.baEnero)),
      _num(_fmt.format(d.hbFebrero)),
      _num(_fmt.format(d.baFebrero)),
      _num(_fmt.format(d.hbMarzo)),
      _num(_fmt.format(d.baMarzo)),
      _num(_fmt.format(d.hbAbril)),
      _num(_fmt.format(d.baAbril)),
      _num(_fmt.format(d.totalGanado), w: FontWeight.w800),
      _num(_fmt.format(d.afp)),
      _num(
        _fmt.format(d.otrosDescuentos),
        color:
            d.otrosDescuentos > 0
                ? Colors.orange.shade800
                : cs.onSurface.withValues(alpha: 0.85),
      ),
      _num(_fmt.format(d.liquido), w: FontWeight.w800, color: _verde),
      if (editable)
        SizedBox(
          width: 28,
          height: 28,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: 'Editar montos de retroactivo',
            icon: Icon(Icons.edit_outlined, size: 17, color: cs.primary),
            onPressed: () => _abrirEditorEmpleado(context, d, ntf),
          ),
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
          for (var i = 0; i < cols.length; i++) cols[i].wrap(cells[i]),
        ],
      ),
    );
  }

  Widget _tablaTotales(
    ColorScheme cs,
    List<_ColRetroDet> cols,
    PlanillaRetroDetalleState st,
    bool editable,
  ) {
    final first = st.items.first;
    const blank = SizedBox.shrink();

    final cells = <Widget>[
      blank,
      // blank, // CI comentado
      Text(
        'TOTAL CAJA (${st.totalRegistros})',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: cs.primary,
        ),
      ),
      blank,
      blank,
      _num(_fmt.format(first.sumHaberBasicoAnterior), w: FontWeight.w800),
      _num(_fmt.format(first.sumBonoAntiguedadAnterior), w: FontWeight.w800),
      _num(_fmt.format(first.sumHbEnero), w: FontWeight.w800),
      _num(_fmt.format(first.sumBaEnero), w: FontWeight.w800),
      _num(_fmt.format(first.sumHbFebrero), w: FontWeight.w800),
      _num(_fmt.format(first.sumBaFebrero), w: FontWeight.w800),
      _num(_fmt.format(first.sumHbMarzo), w: FontWeight.w800),
      _num(_fmt.format(first.sumBaMarzo), w: FontWeight.w800),
      _num(_fmt.format(first.sumHbAbril), w: FontWeight.w800),
      _num(_fmt.format(first.sumBaAbril), w: FontWeight.w800),
      _num(
        _fmt.format(first.sumTotalGanado),
        w: FontWeight.w800,
        color: cs.primary,
      ),
      _num(_fmt.format(first.sumAFP), w: FontWeight.w800),
      _num(_fmt.format(first.sumOtrosDescuentos), w: FontWeight.w800),
      _num(_fmt.format(first.sumLiquido), w: FontWeight.w800, color: _verde),
      if (editable) blank,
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
          for (var i = 0; i < cols.length; i++) cols[i].wrap(cells[i]),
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
          fontSize: 12,
          fontWeight: w,
          color: color,
          fontFeatures: _tabular,
        ),
      ),
    );
  }

  Widget _matrizHeaderCell(String mes, ColorScheme cs) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        mes,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _matrizDataCell(
    double val,
    ColorScheme cs, {
    bool isBold = false,
    Color? color,
  }) {
    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _fmt.format(val),
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color:
                color ??
                (val > 0
                    ? (isBold ? cs.primary : cs.onSurface)
                    : cs.onSurface.withValues(alpha: 0.4)),
            fontFeatures: _tabular,
          ),
        ),
      ),
    );
  }

  Widget _matrizMeses(PlanillaRetroactivoDetalleEntity d, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          // Encabezado Meses
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  'Concepto',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: _matrizHeaderCell('Ene', cs)),
              Expanded(child: _matrizHeaderCell('Feb', cs)),
              Expanded(child: _matrizHeaderCell('Mar', cs)),
              Expanded(child: _matrizHeaderCell('Abr', cs)),
            ],
          ),
          const SizedBox(height: 3),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.35)),
          const SizedBox(height: 3),

          // Fila HB Retro
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  'HB Retro',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
              ),
              Expanded(child: _matrizDataCell(d.hbEnero, cs)),
              Expanded(child: _matrizDataCell(d.hbFebrero, cs)),
              Expanded(child: _matrizDataCell(d.hbMarzo, cs)),
              Expanded(child: _matrizDataCell(d.hbAbril, cs)),
            ],
          ),
          const SizedBox(height: 2.5),

          // Fila BA Retro (Bono de Antigüedad por mes)
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  'BA Retro',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
              ),
              Expanded(
                child: _matrizDataCell(
                  d.baEnero,
                  cs,
                  color: d.baEnero > 0 ? Colors.orange.shade900 : null,
                ),
              ),
              Expanded(
                child: _matrizDataCell(
                  d.baFebrero,
                  cs,
                  color: d.baFebrero > 0 ? Colors.orange.shade900 : null,
                ),
              ),
              Expanded(
                child: _matrizDataCell(
                  d.baMarzo,
                  cs,
                  color: d.baMarzo > 0 ? Colors.orange.shade900 : null,
                ),
              ),
              Expanded(
                child: _matrizDataCell(
                  d.baAbril,
                  cs,
                  color: d.baAbril > 0 ? Colors.orange.shade900 : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2.5),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.25)),
          const SizedBox(height: 2.5),

          // Fila Total Mes (HB + BA)
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  'Tot Mes',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: _matrizDataCell(d.hbEnero + d.baEnero, cs, isBold: true),
              ),
              Expanded(
                child: _matrizDataCell(
                  d.hbFebrero + d.baFebrero,
                  cs,
                  isBold: true,
                ),
              ),
              Expanded(
                child: _matrizDataCell(d.hbMarzo + d.baMarzo, cs, isBold: true),
              ),
              Expanded(
                child: _matrizDataCell(d.hbAbril + d.baAbril, cs, isBold: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    PlanillaRetroDetalleState st,
    PlanillaRetroDetalleNotifier ntf,
    bool editable,
    ColorScheme cs,
  ) {
    final itemsOrdenados = _ordenarItems(st.items);
    return ListView.separated(
      itemCount: itemsOrdenados.length,
      separatorBuilder: (_, __) => const SizedBox(height: 7),
      itemBuilder: (context, idx) {
        final d = itemsOrdenados[idx];
        return Card(
          margin: EdgeInsets.zero,
          elevation: 0.8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.55)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila Superior: Badge #, Nombre, Cargo e icono editar
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '#${d.fila}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.nombreCompleto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                          if (d.ajusteManual) _chipAjusteManual(),
                          Text(
                            '${d.cargo}${d.fechaIngreso != null ? " • Ing: ${_dateFmt.format(d.fechaIngreso!)}" : ""}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (editable)
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Editar montos',
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 17,
                            color: cs.primary,
                          ),
                          onPressed:
                              () => _abrirEditorEmpleado(context, d, ntf),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),

                // Base Anterior: HB Ant. y BA Ant.
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 5),
                  child: Row(
                    children: [
                      Text(
                        'Base Ant: ',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        'HB ${_fmt.format(d.haberBasicoAnterior)}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                          fontFeatures: _tabular,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 1,
                        height: 10,
                        color: cs.outlineVariant,
                      ),
                      Text(
                        'BA ${_fmt.format(d.bonoAntiguedadAnterior)}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color:
                              d.bonoAntiguedadAnterior > 0
                                  ? Colors.orange.shade800
                                  : cs.onSurface,
                          fontFeatures: _tabular,
                        ),
                      ),
                    ],
                  ),
                ),

                // Matriz Mensual detallada con HB Retro, BA Retro y Total por cada mes
                _matrizMeses(d, cs),
                const SizedBox(height: 5),

                // Resumen Financiero proporcional (Tot. Ganado, AFP, Otros, Líquido)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: cs.primary.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tot. Ganado',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Bs ${_fmt.format(d.totalGanado)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: cs.primary,
                                  fontFeatures: _tabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AFP',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Bs ${_fmt.format(d.afp)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: _tabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (d.otrosDescuentos > 0)
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Otros',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '-${_fmt.format(d.otrosDescuentos)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.orange.shade800,
                                    fontFeatures: _tabular,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Líquido',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                'Bs ${_fmt.format(d.liquido)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: _verde,
                                  fontFeatures: _tabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
