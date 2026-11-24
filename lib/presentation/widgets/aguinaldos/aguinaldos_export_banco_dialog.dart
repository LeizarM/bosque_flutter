import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/core/utils/bancos_export_service.dart';
import 'package:bosque_flutter/domain/entities/banco_entity.dart';
import 'package:bosque_flutter/presentation/widgets/aguinaldos/aguinaldos_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AguinaldosExportBancoDialog extends ConsumerStatefulWidget {
  final int gestion;
  final String tipo;

  const AguinaldosExportBancoDialog({
    super.key,
    required this.gestion,
    required this.tipo,
  });

  @override
  ConsumerState<AguinaldosExportBancoDialog> createState() =>
      _AguinaldosExportBancoDialogState();
}

class _AguinaldosExportBancoDialogState
    extends ConsumerState<AguinaldosExportBancoDialog> {
  final BancosExportService _exportService = BancosExportService();

  int _codBancoSeleccionado = 0;
  bool _isLoading = false;
  List<Map<String, dynamic>> _datosActuales = [];
  double _totalActual = 0;
  String _nombreBancoActual = 'Todos los Bancos (Global)';

  @override
  void initState() {
    super.initState();
    _fetchDatosBanco();
  }

  Future<void> _fetchDatosBanco() async {
    setState(() {
      _isLoading = true;
      _datosActuales = [];
      _totalActual = 0;
    });
    try {
      final datos = await _exportService.obtenerDatosBancoAguinaldo(
        gestion: widget.gestion,
        tipo: widget.tipo,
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
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Future<void> _exportar() async {
    if (_datosActuales.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay datos bancarios registrados para esta gestión y banco.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _exportService.exportarAguinaldo(
        codBanco: _codBancoSeleccionado,
        datos: _datosActuales,
        gestion: widget.gestion,
        tipo: widget.tipo,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Archivo de Aguinaldos "$_nombreBancoActual" generado correctamente.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al exportar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
          const Expanded(child: Text('Exportar Archivos de Aguinaldo')),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Periodo y Tipo
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${formatTipoAguinaldo(widget.tipo)} - Gestión ${widget.gestion}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cs.primary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),

            // Selector de banco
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
                  (err, stack) => Text(
                    'Error al cargar bancos: $err',
                    style: TextStyle(color: cs.error),
                  ),
            ),
            const SizedBox(height: 16),

            // Chip informativo del formato y total líquido
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Container(
                key: ValueKey(_codBancoSeleccionado),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cs.secondaryContainer, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      banco.icon,
                      color: cs.secondary,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Formato de salida',
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.secondary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            banco.formatoLabel,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: cs.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'TOTAL LÍQUIDO',
                          style: TextStyle(
                            fontSize: 11,
                            color: cs.secondary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _isLoading
                            ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: cs.primary,
                              ),
                            )
                            : Text(
                              '${_totalActual.toStringAsFixed(2)} Bs.',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: cs.primary,
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Solo incluye personal activo con cuenta bancaria.',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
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
          icon:
              _isLoading
                  ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: cs.onPrimary,
                    ),
                  )
                  : const Icon(Icons.download),
          label: Text(_isLoading ? 'Generando...' : 'Descargar'),
          onPressed: _isLoading ? null : _exportar,
        ),
      ],
    );
  }
}
