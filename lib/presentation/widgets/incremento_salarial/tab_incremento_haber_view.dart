import 'dart:async';

import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:bosque_flutter/presentation/widgets/incremento_salarial/incremento_historial_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

const Color _verde = Color(0xFF2E7D32);
const double _anchoMinTabla = 900.0;
const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Permite únicamente dígitos y como máximo un separador decimal (`.` o `,`) con hasta 2 decimales.
/// Selecciona todo el texto de un campo cuando el usuario entra a él (clic o
/// Tab), para que escribir reemplace el valor en vez de sumarse.
///
/// Se selecciona después del cuadro porque el clic que da el foco ubica el
/// cursor después de recibirlo; y solo en la entrada: los clics siguientes
/// mientras el campo sigue con foco mueven el cursor como siempre.
class _SeleccionarAlEntrar {
  _SeleccionarAlEntrar(this._ctrl) {
    foco.addListener(_alCambiarFoco);
  }

  final TextEditingController _ctrl;
  final FocusNode foco = FocusNode();
  DateTime? _entro;

  void _alCambiarFoco() {
    if (foco.hasFocus) {
      _entro = DateTime.now();
      _seleccionarTodoLuego();
    } else {
      _entro = null;
    }
  }

  /// Para `onTap`: el clic que dio el foco vuelve a seleccionar todo.
  void alTocar() {
    final entro = _entro;
    if (entro != null &&
        DateTime.now().difference(entro) < const Duration(milliseconds: 600)) {
      _seleccionarTodoLuego();
    }
  }

  void _seleccionarTodoLuego() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!foco.hasFocus) return;
      _ctrl.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _ctrl.text.length,
      );
    });
  }

  void dispose() {
    foco.removeListener(_alCambiarFoco);
    foco.dispose();
  }
}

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

class _ColHaber {
  final String label;
  final double? width;
  final int? flex;
  final Alignment align;
  final bool sortable;

  const _ColHaber(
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

const List<_ColHaber> _colsHaber = [
  _ColHaber('', width: 40, align: Alignment.center, sortable: false),
  _ColHaber('#', width: 38, align: Alignment.center),
  // _ColHaber('CI', width: 85),
  _ColHaber('Empleado', flex: 3),
  // _ColHaber('Empresa', flex: 2),
  _ColHaber('Caja de Salud', flex: 2),
  _ColHaber('Cargo', flex: 2),
  _ColHaber('F. Ingreso', width: 88, align: Alignment.center),
  _ColHaber('Haber Actual', width: 105, align: Alignment.centerRight),
  _ColHaber('Nuevo Haber', width: 120, align: Alignment.centerRight),
  _ColHaber('Diferencia', width: 100, align: Alignment.centerRight),
  _ColHaber('% Real', width: 72, align: Alignment.centerRight),
];

class TabIncrementoHaberView extends StatefulWidget {
  final IncrementoSalarialState st;
  final IncrementoSalarialNotifier ntf;
  final int uid;

  const TabIncrementoHaberView({
    super.key,
    required this.st,
    required this.ntf,
    required this.uid,
  });

  @override
  State<TabIncrementoHaberView> createState() => _TabIncrementoHaberViewState();
}

class _TabIncrementoHaberViewState extends State<TabIncrementoHaberView> {
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');

  final ScrollController _vScroll = ScrollController();
  final ScrollController _hScroll = ScrollController();

  late final TextEditingController _pctCtrl;
  late final TextEditingController _smnCtrl;
  late final TextEditingController _obsCtrl;
  late final TextEditingController _searchCtrl;

  // Al entrar al % o al SMN se selecciona todo: lo que se escribe reemplaza
  // el valor. Un segundo clic ya ubica el cursor normalmente.
  late final _SeleccionarAlEntrar _pctSel = _SeleccionarAlEntrar(_pctCtrl);
  late final _SeleccionarAlEntrar _smnSel = _SeleccionarAlEntrar(_smnCtrl);

  String _columnaOrden = '#';
  bool _ordenAsc = true;
  bool _mostrarParamsMovil = false;

  /// Recalcula solo al dejar de escribir el % o el SMN.
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _pctCtrl = TextEditingController(
      text: widget.st.porcentajeHaber.toStringAsFixed(2),
    );
    _smnCtrl = TextEditingController(
      text: widget.st.smnNuevoHaber.toStringAsFixed(2),
    );
    _obsCtrl = TextEditingController(text: widget.st.observacionHaber);
    _searchCtrl = TextEditingController(text: widget.st.searchHaber);
  }

  @override
  void didUpdateWidget(covariant TabIncrementoHaberView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.st.smnNuevoHaber != widget.st.smnNuevoHaber &&
        double.tryParse(_smnCtrl.text.replaceAll(',', '.')) !=
            widget.st.smnNuevoHaber) {
      _smnCtrl.text = widget.st.smnNuevoHaber.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _vScroll.dispose();
    _hScroll.dispose();
    _pctSel.dispose();
    _smnSel.dispose();
    _pctCtrl.dispose();
    _smnCtrl.dispose();
    _obsCtrl.dispose();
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
          'Haber Actual',
          'Nuevo Haber',
          'Diferencia',
          '% Real',
        ];
        _ordenAsc = !descInicial.contains(label);
      }
    });
  }

  List<SimulacionHaberEntity> _ordenarItems(List<SimulacionHaberEntity> items) {
    final list = List<SimulacionHaberEntity>.from(items);
    list.sort((a, b) {
      int cmp = 0;
      switch (_columnaOrden) {
        case '#':
          cmp = a.fila.compareTo(b.fila);
          break;
        // case 'CI':
        //   cmp = a.ciNumero.compareTo(b.ciNumero);
        //   break;
        case 'Empleado':
          cmp = a.nombreCompleto.toLowerCase().compareTo(
            b.nombreCompleto.toLowerCase(),
          );
          break;
        // case 'Empresa':
        //   cmp = a.empresa.toLowerCase().compareTo(b.empresa.toLowerCase());
        //   break;
        case 'Caja de Salud':
          cmp = a.caja.toLowerCase().compareTo(b.caja.toLowerCase());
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
        case 'Haber Actual':
          cmp = a.haberBasicoActual.compareTo(b.haberBasicoActual);
          break;
        case 'Nuevo Haber':
          cmp = a.haberBasicoNuevo.compareTo(b.haberBasicoNuevo);
          break;
        case 'Diferencia':
          cmp = a.diferencia.compareTo(b.diferencia);
          break;
        case '% Real':
          cmp = a.porcentajeAplicado.compareTo(b.porcentajeAplicado);
          break;
        default:
          cmp = a.fila.compareTo(b.fila);
      }
      return _ordenAsc ? cmp : -cmp;
    });
    return list;
  }

  Widget _buildInfoTip(String message, ColorScheme cs) {
    return Tooltip(
      message: message,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cs.inverseSurface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      textStyle: TextStyle(color: cs.onInverseSurface, fontSize: 12),
      waitDuration: const Duration(milliseconds: 150),
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: cs.primary.withValues(alpha: 0.12),
          border: Border.all(
            color: cs.primary.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '!',
          style: TextStyle(
            color: cs.primary,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            height: 1.0,
          ),
        ),
      ),
    );
  }

  void _mostrarAyudaMovil(BuildContext context, ColorScheme cs) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: cs.primary, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Guía de Parámetros',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• % Incremento:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  'Porcentaje de aumento aplicado sobre el haber básico de los empleados seleccionados que ganan más del SMN.',
                  style: TextStyle(fontSize: 12.5),
                ),
                SizedBox(height: 8),
                Text(
                  '• Nuevo SMN (Bs):',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  'Salario Mínimo Nacional decretado. Nivela automáticamente a quienes ganen menos de este monto.',
                  style: TextStyle(fontSize: 12.5),
                ),
                SizedBox(height: 8),
                Text(
                  'Los montos se recalculan solos al cambiar estos valores. Si el nuevo SMN es distinto del vigente, el sistema lo actualiza al aplicar.',
                  style: TextStyle(fontSize: 12.5),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Entendido'),
              ),
            ],
          ),
    );
  }

  double get _pctEscrito =>
      double.tryParse(_pctCtrl.text.replaceAll(',', '.')) ?? 0.0;

  double get _smnEscrito =>
      double.tryParse(_smnCtrl.text.replaceAll(',', '.')) ??
      widget.st.smnActual;

  /// El % o el SMN escritos aún no se reflejan en la tabla.
  bool get _parametrosPendientes =>
      _pctEscrito != widget.st.porcentajeHaber ||
      _smnEscrito != widget.st.smnNuevoHaber;

  void _programarRecalculo() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted || !_parametrosPendientes) return;
      _recalcular();
    });
  }

  Future<void> _recalcular() async {
    _debounce?.cancel();
    widget.ntf.setParametrosHaber(
      porcentaje: _pctEscrito,
      smnNuevo: _smnEscrito,
      observacion: _obsCtrl.text,
    );
    await widget.ntf.simularIncremento();
  }

  Future<void> _confirmarAplicarIncremento() async {
    FocusScope.of(context).unfocus();

    // Nunca aplicar montos calculados con otro %: recalcular y que RRHH revise.
    if (_parametrosPendientes) {
      await _recalcular();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Se recalcularon los montos con el nuevo % o SMN. Revíselos y presione Aplicar otra vez.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final st = widget.st;
    if (st.totalSeleccionados == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione al menos un empleado para aplicar.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    widget.ntf.setParametrosHaber(observacion: _obsCtrl.text);
    final pct = st.porcentajeHaber;
    final smn = st.smnNuevoHaber;
    final cambiaSmn =
        smn > 0 && smn.toStringAsFixed(2) != st.smnActual.toStringAsFixed(2);
    final yaIncrementados =
        st.empleadosSimulados
            .where((e) => e.seleccionado && e.yaIncrementado)
            .length;

    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Confirmar Aplicación de Incremento Salarial'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Se actualizará el Haber Básico para ${st.totalSeleccionados} empleados seleccionados y se registrará un lote histórico.',
                ),
                const SizedBox(height: 12),
                Text('• Porcentaje de incremento: ${pct.toStringAsFixed(2)}%'),
                Text(
                  cambiaSmn
                      ? '• Salario Mínimo Nacional: Bs ${_fmt.format(st.smnActual)} → Bs ${_fmt.format(smn)} (se actualiza en el sistema)'
                      : '• Salario Mínimo Nacional: se mantiene en Bs ${_fmt.format(st.smnActual)}',
                ),
                Text(
                  '• Suma Haber Básico Actual: Bs ${_fmt.format(st.sumaHaberActualSeleccionados)}',
                ),
                Text(
                  '• Suma Nuevo Haber Básico: Bs ${_fmt.format(st.sumaHaberNuevoSeleccionados)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '• Incremento Mensual Total: +Bs ${_fmt.format(st.sumaDiferenciaMensual)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                if (yaIncrementados > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Atención: $yaIncrementados de los seleccionados ya recibieron un incremento en la gestión ${st.gestion}. Se les sumará este nuevo incremento.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade900,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Sí, Aplicar Incremento'),
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
    );

    if (ok == true) {
      await widget.ntf.aplicarIncremento(widget.uid);
    }
  }

  Future<void> _editarHaberIndividualDialog(SimulacionHaberEntity emp) async {
    final texto = emp.haberBasicoNuevo.toStringAsFixed(2);
    // Abre con el monto seleccionado: escribir lo reemplaza.
    final ctrl = TextEditingController.fromValue(
      TextEditingValue(
        text: texto,
        selection: TextSelection(baseOffset: 0, extentOffset: texto.length),
      ),
    );
    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Ajustar Nuevo Haber — ${emp.nombreCompleto}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Haber Básico Actual: Bs ${_fmt.format(emp.haberBasicoActual)}',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_DecimalInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Nuevo Haber Básico (Bs)',
                    prefixText: 'Bs ',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
                  if (val != null && val >= 0) {
                    widget.ntf.actualizarHaberEmpleado(emp.codEmpleado, val);
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('Aceptar'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final ntf = widget.ntf;
    final cs = Theme.of(context).colorScheme;
    final isDesktop = ResponsiveUtilsBosque.isDesktop(context);
    final isMobile = ResponsiveUtilsBosque.isMobile(context);
    final isBusy = st.cargandoSimulacion || st.aplicandoIncremento;
    final visibles = st.empleadosVisiblesHaber;

    final empresasMap = <int, String>{};
    for (final e in st.empleadosSimulados) {
      if (e.codEmpresa > 0 && e.empresa.isNotEmpty) {
        empresasMap[e.codEmpresa] = e.empresa;
      }
    }

    return Column(
      children: [
        // ── Panel de Parámetros y Acciones ───────────────────────────────────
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
                      // Cabecera compacta desplegable en móvil (~34px)
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap:
                                  () => setState(
                                    () =>
                                        _mostrarParamsMovil =
                                            !_mostrarParamsMovil,
                                  ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer.withValues(
                                    alpha: _mostrarParamsMovil ? 0.45 : 0.25,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: cs.primary.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: 16,
                                      color: cs.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Inc: ${st.porcentajeHaber.toStringAsFixed(2)}% • SMN: Bs ${_fmt.format(st.smnNuevoHaber)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _mostrarParamsMovil
                                          ? 'Ocultar'
                                          : 'Editar',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: cs.primary,
                                      ),
                                    ),
                                    Icon(
                                      _mostrarParamsMovil
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      size: 18,
                                      color: cs.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            tooltip: 'Historial Aplicado',
                            icon: Badge(
                              isLabelVisible:
                                  st.historialIncrementos.isNotEmpty,
                              label: Text('${st.historialIncrementos.length}'),
                              child: Icon(
                                Icons.history_rounded,
                                size: 20,
                                color: cs.primary,
                              ),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder:
                                    (_) => IncrementoHistorialDialog(
                                      historial: st.historialIncrementos,
                                      gestion: st.gestion,
                                    ),
                              );
                            },
                          ),
                          if (_mostrarParamsMovil)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              tooltip: 'Guía de parámetros',
                              icon: Icon(
                                Icons.help_outline_rounded,
                                size: 19,
                                color: cs.onSurfaceVariant,
                              ),
                              onPressed: () => _mostrarAyudaMovil(context, cs),
                            ),
                        ],
                      ),
                      if (_mostrarParamsMovil) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: TextField(
                                controller: _pctCtrl,
                                focusNode: _pctSel.foco,
                                onTap: _pctSel.alTocar,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [_DecimalInputFormatter()],
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  labelText: '% Inc.',
                                  suffixText: '%',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                onChanged: (_) => _programarRecalculo(),
                                onSubmitted: (_) => _recalcular(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 5,
                              child: TextField(
                                controller: _smnCtrl,
                                focusNode: _smnSel.foco,
                                onTap: _smnSel.alTocar,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [_DecimalInputFormatter()],
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  labelText: 'Nuevo SMN (Bs)',
                                  prefixText: 'Bs ',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                onChanged: (_) => _programarRecalculo(),
                                onSubmitted: (_) => _recalcular(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _obsCtrl,
                          style: const TextStyle(fontSize: 12.5),
                          decoration: const InputDecoration(
                            labelText: 'Observación / DS',
                            hintText: 'Ej. DS Incremento',
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                icon:
                                    st.aplicandoIncremento
                                        ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                        : const Icon(
                                          Icons.save_alt_rounded,
                                          size: 17,
                                        ),
                                label: const Text(
                                  'Aplicar',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                                onPressed:
                                    isBusy ? null : _confirmarAplicarIncremento,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  )
                  : Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 135,
                            child: TextField(
                              controller: _pctCtrl,
                              focusNode: _pctSel.foco,
                              onTap: _pctSel.alTocar,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [_DecimalInputFormatter()],
                              decoration: const InputDecoration(
                                labelText: '% Incremento',
                                suffixText: '%',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              onChanged: (_) => _programarRecalculo(),
                              onSubmitted: (_) => _recalcular(),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildInfoTip(
                            'Porcentaje de aumento que se aplicará sobre el haber básico de los empleados seleccionados que ganan más del SMN.',
                            cs,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 165,
                            child: TextField(
                              controller: _smnCtrl,
                              focusNode: _smnSel.foco,
                              onTap: _smnSel.alTocar,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [_DecimalInputFormatter()],
                              decoration: const InputDecoration(
                                labelText: 'Nuevo SMN (Bs)',
                                prefixText: 'Bs ',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              onChanged: (_) => _programarRecalculo(),
                              onSubmitted: (_) => _recalcular(),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _buildInfoTip(
                            'Nuevo Salario Mínimo Nacional decretado por ley. A cualquier empleado que gane menos de este valor se le nivelará automáticamente hasta este monto mínimo. Si es distinto del vigente, el sistema lo actualiza al aplicar.',
                            cs,
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 230,
                        child: TextField(
                          controller: _obsCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Observación / Decreto Supremo',
                            hintText: 'Ej. DS Incremento Salarial',
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        icon:
                            st.aplicandoIncremento
                                ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.save_alt_rounded, size: 18),
                        label: const Text('Aplicar Incremento Salarial'),
                        onPressed: isBusy ? null : _confirmarAplicarIncremento,
                      ),
                      OutlinedButton.icon(
                        icon: Badge(
                          isLabelVisible: st.historialIncrementos.isNotEmpty,
                          label: Text('${st.historialIncrementos.length}'),
                          child: const Icon(Icons.history_rounded, size: 18),
                        ),
                        label: const Text('Historial Aplicado'),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder:
                                (_) => IncrementoHistorialDialog(
                                  historial: st.historialIncrementos,
                                  gestion: st.gestion,
                                ),
                          );
                        },
                      ),
                    ],
                  ),
        ),

        // ── Barra de Filtros y KPIs Resumen ──────────────────────────────────
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 8 : 16,
            vertical: isMobile ? 6 : 8,
          ),
          color: cs.surfaceContainerHighest.withValues(alpha: 0.2),
          child:
              isMobile
                  ? Row(
                    children: [
                      Tooltip(
                        message: 'Seleccionar / deseleccionar todos',
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: Checkbox(
                            tristate: true,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            value: st.estadoSeleccionVisibles,
                            onChanged: (_) {
                              ntf.toggleSeleccionTodos(
                                st.estadoSeleccionVisibles != true,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 5,
                        child: SizedBox(
                          height: 34,
                          child: TextField(
                            controller: _searchCtrl,
                            style: const TextStyle(fontSize: 12.5),
                            decoration: InputDecoration(
                              hintText: 'Buscar...',
                              hintStyle: const TextStyle(fontSize: 12),
                              prefixIcon: const Icon(Icons.search, size: 16),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 30,
                              ),
                              suffixIcon:
                                  _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.clear, size: 15),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() {});
                                          ntf.setFiltrosHaber(search: '');
                                        },
                                      )
                                      : null,
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              filled: true,
                              fillColor: cs.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                            ),
                            onChanged: (v) {
                              setState(() {});
                              ntf.setFiltrosHaber(search: v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 4,
                        child: DropdownButtonHideUnderline(
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: cs.outlineVariant.withValues(alpha: 0.6),
                              ),
                              borderRadius: BorderRadius.circular(8),
                              color: cs.surface,
                            ),
                            child: DropdownButton<int?>(
                              isExpanded: true,
                              isDense: true,
                              value: st.codEmpresaHaber,
                              hint: const Text(
                                'Empresas',
                                style: TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface,
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(
                                    'Empresas (Todas)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ...empresasMap.entries.map(
                                  (e) => DropdownMenuItem<int?>(
                                    value: e.key,
                                    child: Text(
                                      e.value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                ntf.setFiltrosHaber(
                                  codEmpresa: val,
                                  clearEmpresa: val == null,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                  : Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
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
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 16,
                                          ),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() {});
                                            ntf.setFiltrosHaber(search: '');
                                          },
                                        )
                                        : null,
                                filled: true,
                                fillColor: cs.surfaceContainerHighest
                                    .withValues(alpha: 0.4),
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
                              onChanged: (v) {
                                setState(() {});
                                ntf.setFiltrosHaber(search: v);
                              },
                            ),
                          ),
                          DropdownButtonHideUnderline(
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(10),
                                color: cs.surface,
                              ),
                              child: DropdownButton<int?>(
                                value: st.codEmpresaHaber,
                                hint: const Text(
                                  'Todas las Empresas',
                                  style: TextStyle(fontSize: 13),
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: cs.onSurface,
                                ),
                                items: [
                                  const DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('Todas las Empresas'),
                                  ),
                                  ...empresasMap.entries.map(
                                    (e) => DropdownMenuItem<int?>(
                                      value: e.key,
                                      child: Text(e.value),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  ntf.setFiltrosHaber(
                                    codEmpresa: val,
                                    clearEmpresa: val == null,
                                  );
                                },
                              ),
                            ),
                          ),
                          Text(
                            '${st.totalSeleccionados} de ${st.empleadosSimulados.length} seleccionados',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
        ),

        // ── Grilla estilo Aguinaldos / Planillas con Cabecera y Totales Fijos
        Expanded(
          child:
              st.cargandoSimulacion
                  ? const Center(child: CircularProgressIndicator())
                  : visibles.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: cs.onSurface.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No se encontraron empleados con los filtros actuales.',
                          style: TextStyle(
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  )
                  : isDesktop
                  ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: _buildTablaClasica(context, st, ntf, visibles, cs),
                  )
                  : _buildMobileList(context, visibles, ntf, cs),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Grilla compacta estilo Aguinaldos / Planillas (cabecera y pie fijos)
  // ---------------------------------------------------------------------------

  Widget _buildTablaClasica(
    BuildContext context,
    IncrementoSalarialState st,
    IncrementoSalarialNotifier ntf,
    List<SimulacionHaberEntity> visibles,
    ColorScheme cs,
  ) {
    final itemsOrdenados = _ordenarItems(visibles);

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
              _tablaHeader(cs, st, ntf),
              Expanded(
                child: Scrollbar(
                  controller: _vScroll,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _vScroll,
                    itemCount: itemsOrdenados.length,
                    itemBuilder: (context, index) {
                      final emp = itemsOrdenados[index];
                      return _tablaFila(cs, st, ntf, emp, index);
                    },
                  ),
                ),
              ),
              _tablaTotales(cs, st),
            ],
          );

          if (c.maxWidth >= _anchoMinTabla) return tabla;

          return Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            notificationPredicate: (notif) => notif.depth == 0,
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

  Widget _tablaHeader(
    ColorScheme cs,
    IncrementoSalarialState st,
    IncrementoSalarialNotifier ntf,
  ) {
    final estadoCheck = st.estadoSeleccionVisibles;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          for (final col in _colsHaber)
            col.wrap(
              !col.sortable
                  ? SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      tristate: true,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      value: estadoCheck,
                      onChanged: (v) {
                        ntf.toggleSeleccionTodos(estadoCheck != true);
                      },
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

  Widget _tablaFila(
    ColorScheme cs,
    IncrementoSalarialState st,
    IncrementoSalarialNotifier ntf,
    SimulacionHaberEntity emp,
    int index,
  ) {
    final nivSmn =
        emp.haberBasicoNuevo == st.smnNuevoHaber &&
        emp.porcentajeAplicado > st.porcentajeHaber + 0.05;

    final bg =
        !emp.seleccionado
            ? cs.surfaceContainerHighest.withValues(alpha: 0.08)
            : (index.isEven
                ? Colors.transparent
                : cs.surfaceContainerHighest.withValues(alpha: 0.25));

    final muted = cs.onSurface.withValues(alpha: emp.seleccionado ? 0.65 : 0.4);
    final textAlpha = emp.seleccionado ? 1.0 : 0.45;

    final cells = <Widget>[
      SizedBox(
        height: 22,
        width: 22,
        child: Checkbox(
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          value: emp.seleccionado,
          onChanged:
              (v) => ntf.toggleSeleccionEmpleado(emp.codEmpleado, v ?? false),
        ),
      ),
      Text('${emp.fila}', style: TextStyle(fontSize: 12, color: muted)),
      // FittedBox(
      //   fit: BoxFit.scaleDown,
      //   alignment: Alignment.centerLeft,
      //   child: Text(emp.ciNumero, style: const TextStyle(fontSize: 12)),
      // ),
      Row(
        children: [
          Flexible(
            child: Text(
              emp.nombreCompleto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: cs.onSurface.withValues(alpha: textAlpha),
              ),
            ),
          ),
          if (emp.yaIncrementado) ...[
            const SizedBox(width: 6),
            _chipYaIncrementado(emp, st.gestion),
          ],
        ],
      ),
      // Text(
      //   emp.empresa,
      //   maxLines: 1,
      //   overflow: TextOverflow.ellipsis,
      //   style: TextStyle(
      //     fontSize: 12,
      //     color: cs.onSurface.withValues(alpha: textAlpha * 0.85),
      //   ),
      // ),
      Text(
        emp.caja,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: textAlpha * 0.85),
        ),
      ),
      Text(
        emp.cargo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: textAlpha * 0.85),
        ),
      ),
      Text(
        emp.fechaIngreso != null ? _dateFmt.format(emp.fechaIngreso!) : '—',
        style: TextStyle(
          fontSize: 12,
          color: cs.onSurface.withValues(alpha: textAlpha * 0.8),
          fontFeatures: _tabular,
        ),
      ),
      _num(
        _fmt.format(emp.haberBasicoActual),
        color: cs.onSurface.withValues(alpha: textAlpha),
      ),
      _celdaNuevoHaber(cs, emp, nivSmn, textAlpha),
      _num(
        emp.diferencia >= 0
            ? '+${_fmt.format(emp.diferencia)}'
            : _fmt.format(emp.diferencia),
        w: FontWeight.w700,
        color:
            emp.diferencia > 0
                ? _verde.withValues(alpha: textAlpha)
                : cs.onSurface.withValues(alpha: textAlpha * 0.7),
      ),
      _num(
        '${emp.porcentajeAplicado.toStringAsFixed(2)}%',
        color: cs.onSurface.withValues(alpha: textAlpha * 0.8),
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
          for (var i = 0; i < _colsHaber.length; i++)
            _colsHaber[i].wrap(cells[i]),
        ],
      ),
    );
  }

  /// Ya recibió incremento en la gestión: queda sin marcar para no duplicarlo.
  Widget _chipYaIncrementado(SimulacionHaberEntity emp, int gestion) {
    return Tooltip(
      message:
          'Ya recibió un incremento de ${emp.pctIncrementoPrevio.toStringAsFixed(2)}% en la gestión $gestion. '
          'Márquelo solo si corresponde un segundo incremento.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: Colors.orange.shade100,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'Ya incrementado +${emp.pctIncrementoPrevio.toStringAsFixed(2)}%',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Colors.orange.shade900,
          ),
        ),
      ),
    );
  }

  Widget _celdaNuevoHaber(
    ColorScheme cs,
    SimulacionHaberEntity emp,
    bool nivSmn,
    double textAlpha,
  ) {
    return InkWell(
      onTap: () => _editarHaberIndividualDialog(emp),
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
              Icon(
                Icons.edit_note_rounded,
                size: 15,
                color: cs.primary.withValues(alpha: 0.65 * textAlpha),
              ),
              const SizedBox(width: 3),
              if (nivSmn) ...[
                Tooltip(
                  message: 'Nivelado al Nuevo SMN',
                  child: Icon(
                    Icons.arrow_circle_up_rounded,
                    size: 14,
                    color: Colors.orange.shade800,
                  ),
                ),
                const SizedBox(width: 2),
              ],
              _num(
                _fmt.format(emp.haberBasicoNuevo),
                w: FontWeight.w800,
                color: cs.primary.withValues(alpha: textAlpha),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tablaTotales(ColorScheme cs, IncrementoSalarialState st) {
    const blank = SizedBox.shrink();
    final cells = <Widget>[
      blank,
      blank,
      // blank, // CI comentado
      Text(
        'TOTAL SELECCIONADOS (${st.totalSeleccionados})',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: cs.primary,
        ),
      ),
      // blank, // Empresa comentada
      blank,
      blank,
      blank,
      _num(_fmt.format(st.sumaHaberActualSeleccionados), w: FontWeight.w800),
      _num(
        _fmt.format(st.sumaHaberNuevoSeleccionados),
        w: FontWeight.w800,
        color: cs.primary,
      ),
      _num(
        '+${_fmt.format(st.sumaDiferenciaMensual)}',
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
          for (var i = 0; i < _colsHaber.length; i++)
            _colsHaber[i].wrap(cells[i]),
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

  // ---------------------------------------------------------------------------
  // Vista Móvil compacta
  // ---------------------------------------------------------------------------

  Widget _buildMobileList(
    BuildContext context,
    List<SimulacionHaberEntity> visibles,
    IncrementoSalarialNotifier ntf,
    ColorScheme cs,
  ) {
    final isBusy =
        widget.st.cargandoSimulacion || widget.st.aplicandoIncremento;
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: visibles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, idx) {
              final emp = visibles[idx];
              final nivSmn =
                  emp.haberBasicoNuevo == widget.st.smnNuevoHaber &&
                  emp.porcentajeAplicado > widget.st.porcentajeHaber + 0.05;

              return Card(
                margin: EdgeInsets.zero,
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: Checkbox(
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              value: emp.seleccionado,
                              onChanged:
                                  (v) => ntf.toggleSeleccionEmpleado(
                                    emp.codEmpleado,
                                    v ?? false,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 4),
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
                              '#${emp.fila}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              emp.nombreCompleto,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          if (nivSmn)
                            Container(
                              margin: const EdgeInsets.only(right: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'SMN',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade900,
                                ),
                              ),
                            ),
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'Editar haber',
                              icon: Icon(
                                Icons.edit_note_rounded,
                                size: 19,
                                color: cs.primary,
                              ),
                              onPressed:
                                  () => _editarHaberIndividualDialog(emp),
                            ),
                          ),
                        ],
                      ),
                      if (emp.yaIncrementado)
                        Padding(
                          padding: const EdgeInsets.only(left: 32, bottom: 3),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _chipYaIncrementado(emp, widget.st.gestion),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 32,
                          right: 4,
                          bottom: 4,
                        ),
                        child: Text(
                          '${emp.caja} • ${emp.cargo}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(left: 32, right: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(
                            alpha: 0.35,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Act: ${_fmt.format(emp.haberBasicoActual)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurfaceVariant,
                                fontFeatures: _tabular,
                              ),
                            ),
                            Text(
                              'Nvo: ${_fmt.format(emp.haberBasicoNuevo)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: cs.primary,
                                fontFeatures: _tabular,
                              ),
                            ),
                            Text(
                              '+${_fmt.format(emp.diferencia)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: _verde,
                                fontFeatures: _tabular,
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
          ),
        ),
        // Barra inferior fija con resumen y botón rápido Aplicar en móvil
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seleccionados: ${widget.st.totalSeleccionados} de ${widget.st.empleadosSimulados.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Aumento: +Bs ${_fmt.format(widget.st.sumaDiferenciaMensual)}/mes',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _verde,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                icon:
                    widget.st.aplicandoIncremento
                        ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Icon(Icons.save_alt_rounded, size: 16),
                label: const Text('Aplicar', style: TextStyle(fontSize: 12.5)),
                onPressed: isBusy ? null : _confirmarAplicarIncremento,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
