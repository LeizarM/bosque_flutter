import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:bosque_flutter/presentation/widgets/incremento_salarial/incremento_export_banco_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/incremento_salarial/incremento_retro_detalle_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

const Color _verde = Color(0xFF2E7D32);
const double _anchoMinTablaCab = 860.0;
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

class _ColCabRetro {
  final String label;
  final double? width;
  final int? flex;
  final Alignment align;
  final bool sortable;

  const _ColCabRetro(
    this.label, {
    this.width,
    this.flex,
    this.align = Alignment.centerLeft,
    this.sortable = true,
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

const List<_ColCabRetro> _colsCabRetro = [
  _ColCabRetro('#', width: 38, align: Alignment.center),
  _ColCabRetro('Empresa', flex: 2),
  _ColCabRetro('Caja de Salud', flex: 3),
  // Gestión, %, estado y fecha de ejecución son iguales en todas las cajas:
  // se muestran una sola vez en la barra superior.
  _ColCabRetro('Retro. Haber', width: 108, align: Alignment.centerRight),
  _ColCabRetro('Retro. Bono Ant.', width: 115, align: Alignment.centerRight),
  _ColCabRetro('Total Ganado', width: 112, align: Alignment.centerRight),
  _ColCabRetro('AFP', width: 95, align: Alignment.centerRight),
  _ColCabRetro('Líquido Pagable', width: 115, align: Alignment.centerRight),
  _ColCabRetro('Acciones', width: 82, align: Alignment.center, sortable: false),
];

class TabPlanillaRetroactivaView extends ConsumerStatefulWidget {
  final IncrementoSalarialState st;
  final IncrementoSalarialNotifier ntf;
  final int uid;

  const TabPlanillaRetroactivaView({
    super.key,
    required this.st,
    required this.ntf,
    required this.uid,
  });

  @override
  ConsumerState<TabPlanillaRetroactivaView> createState() =>
      _TabPlanillaRetroactivaViewState();
}

class _TabPlanillaRetroactivaViewState
    extends ConsumerState<TabPlanillaRetroactivaView> {
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');

  final ScrollController _vScroll = ScrollController();
  final ScrollController _hScroll = ScrollController();

  String _columnaOrden = '#';
  bool _ordenAsc = true;

  @override
  void dispose() {
    _vScroll.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  void _toggleSort(String label) {
    setState(() {
      if (_columnaOrden == label) {
        _ordenAsc = !_ordenAsc;
      } else {
        _columnaOrden = label;
        const descInicial = [
          'Retro. Haber',
          'Retro. Bono Ant.',
          'Total Ganado',
          'AFP',
          'Líquido Pagable',
        ];
        _ordenAsc = !descInicial.contains(label);
      }
    });
  }

  List<PlanillaRetroactivoEntity> _ordenarCabeceras(
    List<PlanillaRetroactivoEntity> items,
  ) {
    final list = List<PlanillaRetroactivoEntity>.from(items);
    list.sort((a, b) {
      int cmp = 0;
      switch (_columnaOrden) {
        case '#':
          cmp = a.fila.compareTo(b.fila);
          break;
        case 'Empresa':
          cmp = a.empresa.toLowerCase().compareTo(b.empresa.toLowerCase());
          break;
        case 'Caja de Salud':
          cmp = a.caja.toLowerCase().compareTo(b.caja.toLowerCase());
          break;
        case 'Retro. Haber':
          cmp = a.totalHaberRetro.compareTo(b.totalHaberRetro);
          break;
        case 'Retro. Bono Ant.':
          cmp = a.totalBonoRetro.compareTo(b.totalBonoRetro);
          break;
        case 'Total Ganado':
          cmp = a.sumTotalGanado.compareTo(b.sumTotalGanado);
          break;
        case 'AFP':
          cmp = a.totalAFP.compareTo(b.totalAFP);
          break;
        case 'Líquido Pagable':
          cmp = a.totalLiquido.compareTo(b.totalLiquido);
          break;
        default:
          cmp = a.fila.compareTo(b.fila);
      }
      return _ordenAsc ? cmp : -cmp;
    });
    return list;
  }

  /// Resumen de solo lectura de los parámetros: salen del incremento aplicado
  /// en la pestaña 1 (o de la cabecera ya generada); no se vuelven a digitar.
  Widget _resumenParametros(
    IncrementoSalarialState st,
    ColorScheme cs, {
    required bool compacto,
  }) {
    final p = st.parametrosRetro;
    final ejecutado = st.isRetroEjecutado;
    final fs = compacto ? 11.5 : 13.0;

    final texto =
        p == null
            ? 'Sin incremento aplicado en la gestión ${st.gestion}'
            : compacto
            ? 'Inc: ${p.porcentaje.toStringAsFixed(2)}% • SMN: ${_fmt.format(p.smnAnterior)}→${_fmt.format(p.smnNuevo)}'
            : 'Incremento ${p.porcentaje.toStringAsFixed(2)}%  •  SMN Bs ${_fmt.format(p.smnAnterior)} → Bs ${_fmt.format(p.smnNuevo)}';

    final color = p == null ? cs.error : (ejecutado ? _verde : cs.primary);

    return Tooltip(
      message:
          p == null
              ? 'Aplique primero el incremento en la pestaña 1. La planilla retroactiva usa sus parámetros.'
              : st.cabecerasRetro.isNotEmpty
              ? 'Parámetros con los que se generó la planilla. Cada empleado usa su propio % de incremento (incluye ediciones manuales).'
              : 'Se tomarán del incremento aplicado en la pestaña 1. Cada empleado usa su propio % de incremento (incluye ediciones manuales).',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compacto ? 10 : 12,
          vertical: compacto ? 6 : 9,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: compacto ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Icon(
              p == null
                  ? Icons.info_outline_rounded
                  : (ejecutado
                      ? Icons.lock_outline_rounded
                      : Icons.link_rounded),
              size: compacto ? 15 : 17,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: fs,
                  fontWeight: FontWeight.w700,
                  color: p == null ? cs.error : cs.onSurface,
                  fontFeatures: _tabular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Texto del aviso de planilla ejecutada; todas las cajas de la gestión se
  /// ejecutan juntas, así que basta la fecha de la primera que la tenga.
  String _textoEjecutada(IncrementoSalarialState st, {required String base}) {
    final fecha =
        st.cabecerasRetro
            .map((c) => c.fechaEjecucion)
            .whereType<DateTime>()
            .firstOrNull;
    return fecha == null ? base : '$base el ${_dateFmt.format(fecha)}';
  }

  Future<void> _generarPlanilla() async {
    final st = widget.st;
    if (st.cabecerasRetro.isNotEmpty) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: const Text('Recalcular Planilla Retroactiva'),
              content: Text(
                'Se volverá a calcular la planilla de la gestión ${st.gestion} (Enero a Abril) con los parámetros del incremento aplicado.\n\n'
                'Los empleados que ajustó a mano conservan sus montos. Para que uno vuelva al cálculo automático, ábralo en el detalle de su caja.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Sí, Recalcular'),
                ),
              ],
            ),
      );
      if (confirmar != true) return;
    }
    await widget.ntf.generarPlanillaRetroactivo(widget.uid);
  }

  Future<void> _confirmarEjecutarPlanilla() async {
    final msgValidacion = await widget.ntf.preValidarEjecutarPlanillaRetro(
      widget.uid,
    );
    if (msgValidacion == null || !mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_clock_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Ejecutar Planilla Retroactiva (Enero - Abril)'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msgValidacion),
                const SizedBox(height: 12),
                const Text(
                  'Al confirmar la ejecución:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  '1. La Planilla Retroactiva pasará a estado EJECUTADO (bloqueando ediciones posteriores).',
                ),
                const Text(
                  '2. El retroactivo de cada empleado quedará registrado para el cálculo de Indemnizaciones.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Confirmar y Ejecutar'),
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
    );

    if (confirmar == true) {
      await widget.ntf.ejecutarPlanillaRetroactivo(widget.uid);
    }
  }

  static const String _tipBancosSinEjecutar =
      'Ejecute la planilla antes de generar los archivos del banco';

  void _abrirExportBancos(int gestion) {
    showDialog(
      context: context,
      builder: (_) => IncrementoExportBancoDialog(gestion: gestion),
    );
  }

  void _abrirDetalleCaja(PlanillaRetroactivoEntity cab) {
    showDialog(
      context: context,
      builder: (_) => IncrementoRetroDetalleDialog(cabecera: cab),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final cs = Theme.of(context).colorScheme;
    final isDesktop = ResponsiveUtilsBosque.isDesktop(context);
    final isMobile = ResponsiveUtilsBosque.isMobile(context);
    final isBusy = st.cargandoRetro || st.procesandoRetro;
    final ejecutado = st.isRetroEjecutado;

    return Column(
      children: [
        // ── Parámetros (solo lectura: vienen del incremento) y acciones ─────
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 10 : 16,
            vertical: isMobile ? 6 : 10,
          ),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(
              bottom: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          child:
              isMobile
                  ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _resumenParametros(st, cs, compacto: true),
                          ),
                          if (st.cabecerasRetro.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Tooltip(
                              message:
                                  ejecutado
                                      ? 'Archivos de pago para el banco'
                                      : _tipBancosSinEjecutar,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.account_balance_rounded,
                                  size: 15,
                                ),
                                label: const Text(
                                  'Bancos',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                                onPressed:
                                    ejecutado
                                        ? () => _abrirExportBancos(st.gestion)
                                        : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (ejecutado)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.lock_rounded,
                                size: 14,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '${_textoEjecutada(st, base: 'EJECUTADA')} (solo lectura)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11.5,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.auto_fix_high_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  st.cabecerasRetro.isEmpty
                                      ? 'Generar Planilla'
                                      : 'Recalcular',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: isBusy ? null : _generarPlanilla,
                              ),
                            ),
                            if (st.cabecerasRetro.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Ejecutar',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  onPressed:
                                      isBusy
                                          ? null
                                          : _confirmarEjecutarPlanilla,
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  )
                  : Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _resumenParametros(st, cs, compacto: false),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                        label: Text(
                          st.cabecerasRetro.isEmpty
                              ? 'Generar Planilla Retroactiva'
                              : 'Recalcular Planilla',
                        ),
                        onPressed:
                            (isBusy || ejecutado) ? null : _generarPlanilla,
                      ),
                      if (ejecutado)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_rounded,
                                size: 16,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _textoEjecutada(st, base: 'PLANILLA EJECUTADA'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (st.cabecerasRetro.isNotEmpty)
                        FilledButton.icon(
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 18,
                          ),
                          label: const Text('Ejecutar Planilla Retroactiva'),
                          onPressed: isBusy ? null : _confirmarEjecutarPlanilla,
                        ),
                      Tooltip(
                        message:
                            ejecutado
                                ? 'Archivos de pago para el banco'
                                : _tipBancosSinEjecutar,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.account_balance_rounded,
                            size: 18,
                          ),
                          label: const Text('Exportar Bancos'),
                          onPressed:
                              ejecutado
                                  ? () => _abrirExportBancos(st.gestion)
                                  : null,
                        ),
                      ),
                    ],
                  ),
        ),

        // ── Resumen de cajas (todas las de la gestión comparten estado) ──────
        if (st.cabecerasRetro.isNotEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 16,
              vertical: isMobile ? 5 : 8,
            ),
            color: cs.surfaceContainerHighest.withValues(alpha: 0.2),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  isMobile
                      ? '${st.cabecerasRetro.length} caja(s)'
                      : '${st.cabecerasRetro.length} caja(s) registrada(s)',
                  style: TextStyle(
                    fontSize: isMobile ? 11.5 : 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

        // ── Grilla estilo Planillas / Aguinaldos con Cabecera y Totales Fijos
        Expanded(
          child:
              st.cargandoRetro
                  ? const Center(child: CircularProgressIndicator())
                  : st.cabecerasRetro.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.playlist_add_check_circle_outlined,
                          size: 56,
                          color: cs.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No hay Planilla Retroactiva generada para la gestión ${st.gestion}.',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          st.parametrosRetro == null
                              ? 'Aplique primero el incremento salarial en la pestaña 1; la planilla usa sus parámetros.'
                              : 'Presione "Generar Planilla Retroactiva". Se usarán los parámetros del incremento aplicado.',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                  : isDesktop
                  ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: _buildTablaClasica(context, st, cs),
                  )
                  : _buildMobileCards(context, st, cs),
        ),
      ],
    );
  }

  Widget _buildTablaClasica(
    BuildContext context,
    IncrementoSalarialState st,
    ColorScheme cs,
  ) {
    final itemsOrdenados = _ordenarCabeceras(st.cabecerasRetro);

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
                    itemCount: itemsOrdenados.length,
                    itemBuilder: (context, index) {
                      return _tablaFila(
                        context,
                        cs,
                        itemsOrdenados[index],
                        index,
                      );
                    },
                  ),
                ),
              ),
              _tablaTotales(cs, itemsOrdenados),
            ],
          );

          if (c.maxWidth >= _anchoMinTablaCab) return tabla;

          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            notificationPredicate: (notif) => notif.depth == 0,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _anchoMinTablaCab,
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
          for (final col in _colsCabRetro)
            col.wrap(
              !col.sortable
                  ? Text(
                    col.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: cs.onSurface.withValues(alpha: 0.75),
                    ),
                  )
                  : InkWell(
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

  Future<void> _descargarPdfCaja(PlanillaRetroactivoEntity cab) async {
    final params = (
      codPlanillaRetro: cab.codPlanillaRetro,
      gestion: cab.gestion,
      codEmpresa: null,
      codSeguro: null,
    );
    await descargarArchivo(
      context: context,
      downloadFunction:
          () async =>
              await ref.refresh(pdfPlanillaRetroProvider(params).future),
      filename:
          'Planilla_Retroactivo_${cab.empresa}_${cab.caja}_${cab.gestion}.pdf'
              .replaceAll(' ', '_'),
      mimeType: 'application/pdf',
    );
  }

  Widget _tablaFila(
    BuildContext context,
    ColorScheme cs,
    PlanillaRetroactivoEntity cab,
    int index,
  ) {
    final bg =
        index.isEven
            ? Colors.transparent
            : cs.surfaceContainerHighest.withValues(alpha: 0.25);

    final cells = <Widget>[
      Text(
        '${cab.fila}',
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: 0.65),
          fontFeatures: _tabular,
        ),
      ),
      Text(
        cab.empresa,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
      Text(
        cab.caja,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: 0.85),
        ),
      ),
      _num(_fmt.format(cab.totalHaberRetro)),
      _num(_fmt.format(cab.totalBonoRetro)),
      _num(_fmt.format(cab.sumTotalGanado), w: FontWeight.w800),
      _num(_fmt.format(cab.totalAFP)),
      _num(_fmt.format(cab.totalLiquido), w: FontWeight.w800, color: _verde),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Detalle',
              icon: Icon(
                Icons.visibility_outlined,
                size: 19,
                color: cs.primary,
              ),
              onPressed: () => _abrirDetalleCaja(cab),
            ),
          ),
          SizedBox(
            width: 32,
            height: 32,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Planilla retroactivos',
              icon: const Icon(
                Icons.picture_as_pdf_outlined,
                size: 19,
                color: Colors.redAccent,
              ),
              onPressed: () => _descargarPdfCaja(cab),
            ),
          ),
          // SizedBox(
          //   width: 32,
          //   height: 32,
          //   child: IconButton(
          //     padding: EdgeInsets.zero,
          //     tooltip: 'Descargar Excel de esta Caja',
          //     icon: const Icon(
          //       Icons.table_view_outlined,
          //       size: 19,
          //       color: _verde,
          //     ),
          //     onPressed: () async {
          //       final params = (
          //         codPlanillaRetro: cab.codPlanillaRetro,
          //         gestion: cab.gestion,
          //         codEmpresa: null,
          //         codSeguro: null,
          //       );
          //       await descargarArchivo(
          //         context: context,
          //         downloadFunction:
          //             () async => await ref.refresh(
          //               excelPlanillaRetroProvider(params).future,
          //             ),
          //         filename:
          //             'Planilla_Retroactivo_${cab.empresa}_${cab.caja}_${cab.gestion}.xlsx'
          //                 .replaceAll(' ', '_'),
          //         mimeType:
          //             'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          //       );
          //     },
          //   ),
          // ),
        ],
      ),
    ];

    return InkWell(
      onTap: () => _abrirDetalleCaja(cab),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          border: Border(
            bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.3)),
          ),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _colsCabRetro.length; i++)
              _colsCabRetro[i].wrap(cells[i]),
          ],
        ),
      ),
    );
  }

  Widget _tablaTotales(ColorScheme cs, List<PlanillaRetroactivoEntity> items) {
    double sumHaber = 0;
    double sumBono = 0;
    double sumGanado = 0;
    double sumAfp = 0;
    double sumLiquido = 0;
    for (final c in items) {
      sumHaber += c.totalHaberRetro;
      sumBono += c.totalBonoRetro;
      sumGanado += c.sumTotalGanado;
      sumAfp += c.totalAFP;
      sumLiquido += c.totalLiquido;
    }

    const blank = SizedBox.shrink();
    final cells = <Widget>[
      blank,
      Text(
        'TOTAL GENERAL (${items.length})',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: cs.primary,
        ),
      ),
      blank,
      _num(_fmt.format(sumHaber), w: FontWeight.w800),
      _num(_fmt.format(sumBono), w: FontWeight.w800),
      _num(_fmt.format(sumGanado), w: FontWeight.w800, color: cs.primary),
      _num(_fmt.format(sumAfp), w: FontWeight.w800),
      _num(_fmt.format(sumLiquido), w: FontWeight.w800, color: _verde),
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
          for (var i = 0; i < _colsCabRetro.length; i++)
            _colsCabRetro[i].wrap(cells[i]),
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

  Widget _buildMobileCards(
    BuildContext context,
    IncrementoSalarialState st,
    ColorScheme cs,
  ) {
    double sumGanado = 0;
    double sumLiquido = 0;
    for (final c in st.cabecerasRetro) {
      sumGanado += c.sumTotalGanado;
      sumLiquido += c.totalLiquido;
    }

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: st.cabecerasRetro.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final cab = st.cabecerasRetro[idx];
              return Card(
                margin: EdgeInsets.zero,
                elevation: 0.8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${cab.empresa} • ${cab.caja}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 7),
                      // Franja compacta de 3 indicadores financieros
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total Ganado',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Bs ${_fmt.format(cab.sumTotalGanado)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                        fontFeatures: _tabular,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              color: cs.outlineVariant.withValues(alpha: 0.5),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'AFP',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Bs ${_fmt.format(cab.totalAFP)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: _tabular,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              color: cs.outlineVariant.withValues(alpha: 0.5),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Líquido Pagable',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Bs ${_fmt.format(cab.totalLiquido)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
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
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 30,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 15,
                                ),
                                label: const Text(
                                  'Ver Detalle',
                                  style: TextStyle(fontSize: 12),
                                ),
                                onPressed: () => _abrirDetalleCaja(cab),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 30,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                Icons.picture_as_pdf_outlined,
                                size: 15,
                              ),
                              label: const Text(
                                'PDF',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: () => _descargarPdfCaja(cab),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        // Barra inferior fija con Total General en móvil
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(
              top: BorderSide(color: cs.primary.withValues(alpha: 0.3)),
            ),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL GENERAL (${st.cabecerasRetro.length} cajas)',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: cs.primary,
                    ),
                  ),
                  Text(
                    'Ganado: Bs ${_fmt.format(sumGanado)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Líquido Total',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Bs ${_fmt.format(sumLiquido)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _verde,
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
