import 'package:bosque_flutter/core/state/incremento_salarial_provider.dart';
import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/bancos_export_service.dart';
import 'package:bosque_flutter/domain/entities/banco_entity.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class IncrementoExportBancoDialog extends ConsumerStatefulWidget {
  final int gestion;

  const IncrementoExportBancoDialog({super.key, required this.gestion});

  @override
  ConsumerState<IncrementoExportBancoDialog> createState() =>
      _IncrementoExportBancoDialogState();
}

class _IncrementoExportBancoDialogState
    extends ConsumerState<IncrementoExportBancoDialog> {
  final BancosExportService _exportService = BancosExportService();
  final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');

  int _codBancoSeleccionado = 0;
  bool _isLoading = false;
  List<Map<String, dynamic>> _datosActuales = [];
  double _totalActual = 0;
  String _nombreBancoActual = 'Todos los Bancos (Global)';

  // Empleados con líquido que no entran en ningún archivo por no tener cuenta
  // bancaria activa. No depende del banco elegido: se carga una sola vez.
  List<PlanillaRetroactivoDetalleEntity> _sinCuenta = [];
  String? _errorSinCuenta;
  bool _verSinCuenta = false;

  @override
  void initState() {
    super.initState();
    _fetchDatosBanco();
    _cargarSinCuenta();
  }

  Future<void> _cargarSinCuenta() async {
    setState(() => _errorSinCuenta = null);
    try {
      final lista = await ref
          .read(incrementoSalarialRepoProvider)
          .listarSinCuentaBancaria(gestion: widget.gestion);
      if (!mounted) return;
      setState(() => _sinCuenta = lista);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorSinCuenta = textoParaUsuario(e));
    }
  }

  Future<void> _fetchDatosBanco() async {
    setState(() {
      _isLoading = true;
      _datosActuales = [];
      _totalActual = 0;
    });
    try {
      final datos = await _exportService.obtenerDatosBancoIncremento(
        gestion: widget.gestion,
        codBanco: _codBancoSeleccionado,
      );

      double sum = 0;
      if (datos.isNotEmpty && datos.first['_totalLiquido'] != null) {
        sum = double.tryParse(datos.first['_totalLiquido'].toString()) ?? 0;
      }

      if (mounted) {
        setState(() {
          _datosActuales = datos;
          _totalActual = sum;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      avisar(context, textoParaUsuario(e), esError: true);
    }
  }

  Future<void> _exportar() async {
    if (_datosActuales.isEmpty) {
      mostrarAviso(
        context,
        'No hay abonos con cuenta registrada para esta gestión y banco.',
        tono: TonoAviso.aviso,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _exportService.exportarIncrementoSalarial(
        codBanco: _codBancoSeleccionado,
        datos: _datosActuales,
        gestion: widget.gestion,
      );

      if (!mounted) return;
      avisar(
        context,
        'Archivo de "$_nombreBancoActual" generado (${_datosActuales.length} abonos).',
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      avisar(context, textoParaUsuario(e), esError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Quiénes quedan fuera de los archivos por no tener cuenta bancaria activa:
  /// la cantidad siempre a la vista y, al pedirla, la lista con su líquido.
  List<Widget> _seccionSinCuenta(BuildContext context, ColorScheme cs) {
    if (_errorSinCuenta != null) {
      return [
        NotaDelDato(
          texto:
              'No se pudo revisar quiénes no tienen cuenta bancaria: $_errorSinCuenta',
          tono: TonoNota.error,
          accion: TextButton(
            onPressed: _cargarSinCuenta,
            child: const Text('Reintentar'),
          ),
        ),
      ];
    }
    if (_sinCuenta.isEmpty) return const [];

    final total = _sinCuenta.fold<double>(0, (s, e) => s + e.liquido);
    final n = _sinCuenta.length;
    return [
      NotaDelDato(
        texto:
            '$n empleado${n == 1 ? '' : 's'} sin cuenta bancaria activa '
            '(Bs ${_fmt.format(total)}) no ${n == 1 ? 'entra' : 'entran'} en ningún archivo. '
            'Registre la cuenta en la ficha del empleado o págueles por otro medio.',
        tono: TonoNota.aviso,
        icono: Icons.person_off_outlined,
        accion: TextButton(
          onPressed: () => setState(() => _verSinCuenta = !_verSinCuenta),
          child: Text(_verSinCuenta ? 'Ocultar' : 'Ver quiénes'),
        ),
      ),
      // Column con scroll y no ListView: AlertDialog mide el ancho intrínseco
      // de su contenido y un ListView no sabe responderlo (revienta).
      if (_verSinCuenta)
        Container(
          margin: const EdgeInsets.only(top: Esp.s),
          constraints: const BoxConstraints(maxHeight: 240),
          decoration: ShapeDecoration(shape: contornoSuperficie(cs)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: Esp.xs),
            child: Column(
              children: [
                for (final (i, e) in _sinCuenta.indexed) ...[
                  if (i > 0) Divider(height: 1, color: cs.outlineVariant),
                  _filaSinCuenta(context, e),
                ],
              ],
            ),
          ),
        ),
    ];
  }

  Widget _filaSinCuenta(
    BuildContext context,
    PlanillaRetroactivoDetalleEntity e,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.nombreCompleto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: Peso.titulo),
                ),
                Text(
                  '${e.empresa} • ${e.caja}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.apagado(),
                ),
              ],
            ),
          ),
          const SizedBox(width: Esp.s),
          Text(
            'Bs ${_fmt.format(e.liquido)}',
            style: context.numero(fuerte: true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final banco = BancosExportService.getBancoMeta(
      _codBancoSeleccionado,
      _nombreBancoActual,
    );
    final bancosAsync = ref.watch(obtenerBancosPlanilla);

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.account_balance, color: cs.primary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Exportar Abonos Bancarios - Retroactivo'),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Planilla Retroactiva (Enero - Abril) • Gestión ${widget.gestion}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 18),
              bancosAsync.when(
                data: (bancos) {
                  final allOptions = [
                    BancoEntity(
                      codBanco: 0,
                      nombre: 'Todos los Bancos (Global)',
                      audUsuario: 0,
                      fila: 0,
                    ),
                    ...bancos,
                  ];

                  if (!allOptions.any(
                    (b) => b.codBanco == _codBancoSeleccionado,
                  )) {
                    _codBancoSeleccionado = 0;
                    _nombreBancoActual = 'Todos los Bancos (Global)';
                  }

                  return DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: 'Seleccionar Banco',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    isExpanded: true,
                    value: _codBancoSeleccionado,
                    items:
                        allOptions.map((b) {
                          return DropdownMenuItem<int>(
                            value: b.codBanco,
                            child: Text(b.nombre),
                          );
                        }).toList(),
                    onChanged:
                        _isLoading
                            ? null
                            : (val) {
                              if (val != null && val != _codBancoSeleccionado) {
                                final nombre =
                                    allOptions
                                        .firstWhere((b) => b.codBanco == val)
                                        .nombre;
                                setState(() {
                                  _codBancoSeleccionado = val;
                                  _nombreBancoActual = nombre;
                                });
                                _fetchDatosBanco();
                              }
                            },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (err, _) => Text(
                      'Error al cargar bancos: $err',
                      style: TextStyle(color: cs.error),
                    ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cs.secondaryContainer),
                ),
                child: Row(
                  children: [
                    Icon(banco.icon, color: cs.secondary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Formato: ${banco.formatoLabel} (${_datosActuales.length} abonos)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total Líquido: Bs ${_fmt.format(_totalActual)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isLoading)
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                  ],
                ),
              ),
              ..._seccionSinCuenta(context, cs),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.download_rounded),
          label: const Text('Exportar Archivo'),
          onPressed: (_isLoading || _datosActuales.isEmpty) ? null : _exportar,
        ),
      ],
    );
  }
}
