import 'package:bosque_flutter/core/state/aguinaldo_provider.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AguinaldoEditarDescuentoDialog extends StatefulWidget {
  final AguinaldoDetalleEntity emp;
  final AguinaldoDetalleNotifier ntf;

  const AguinaldoEditarDescuentoDialog({
    super.key,
    required this.emp,
    required this.ntf,
  });

  @override
  State<AguinaldoEditarDescuentoDialog> createState() =>
      _AguinaldoEditarDescuentoDialogState();
}

class _AguinaldoEditarDescuentoDialogState
    extends State<AguinaldoEditarDescuentoDialog> {
  static final NumberFormat _fmtMonto = NumberFormat.currency(
    symbol: 'Bs ',
    decimalDigits: 2,
  );

  late final TextEditingController _montoCtrl;
  late final TextEditingController _motivoCtrl;

  @override
  void initState() {
    super.initState();
    _montoCtrl = TextEditingController(
      text: widget.emp.descuento > 0
          ? widget.emp.descuento.toStringAsFixed(2)
          : '',
    );
    _motivoCtrl = TextEditingController(
      text: widget.emp.motivoDescuento ?? '',
    );
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<void> _anularDescuento() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('¿Anular Descuento?'),
          ],
        ),
        content: Text(
          'Se anulará el descuento de ${_fmtMonto.format(widget.emp.descuento)} para ${widget.emp.nombreCompleto}.\n\nEl descuento volverá a Bs 0.00 y se limpiará el motivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            icon: const Icon(Icons.delete_sweep_rounded, size: 18),
            label: const Text('Sí, Anular'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    if (!mounted) return;
    Navigator.of(context).pop();

    final ok = await widget.ntf.abmDetalle({
      'codAguinaldo': widget.emp.codAguinaldo,
      'codEmpleado': widget.emp.codEmpleado,
      'descuento': 0.0,
      'motivoDescuento': null,
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Descuento anulado correctamente'
                : 'Error al anular el descuento',
          ),
          backgroundColor: ok ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Future<void> _guardar() async {
    final textoMonto = _montoCtrl.text.trim().replaceAll(',', '.');
    final monto = double.tryParse(textoMonto) ?? 0.0;

    if (monto < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El monto no puede ser negativo'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (monto > widget.emp.aguinaldo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El descuento no puede superar el aguinaldo'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.of(context).pop();

    final ok = await widget.ntf.abmDetalle({
      'codAguinaldo': widget.emp.codAguinaldo,
      'codEmpleado': widget.emp.codEmpleado,
      'descuento': monto,
      'motivoDescuento':
          _motivoCtrl.text.trim().isEmpty ? null : _motivoCtrl.text.trim(),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Descuento guardado correctamente'
                : 'Error al guardar el descuento',
          ),
          backgroundColor: ok ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final emp = widget.emp;
    final screenW = MediaQuery.of(context).size.width;
    final dialogW = (screenW - 32).clamp(280.0, 440.0);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      title: Row(
        children: [
          Icon(Icons.edit_calendar_rounded, color: cs.primary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Descuento Interno',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: dialogW,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      emp.nombreCompleto,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Cargo: ${emp.cargo} | CI: ${emp.ciNumero}',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Aguinaldo Fiscal Calculado:',
                            style: TextStyle(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fmtMonto.format(emp.aguinaldo),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 15,
                          color: emp.saldoPrestamo > 0
                              ? Colors.amber.shade800
                              : cs.outline,
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Préstamos Pendientes (Saldo):',
                            style: TextStyle(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: emp.saldoPrestamo > 0
                                ? Colors.amber.withValues(alpha: 0.15)
                                : cs.surfaceContainerHighest.withValues(
                                    alpha: 0.5,
                                  ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: emp.saldoPrestamo > 0
                                  ? Colors.amber.shade600.withValues(alpha: 0.5)
                                  : cs.outlineVariant.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            _fmtMonto.format(emp.saldoPrestamo),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: emp.saldoPrestamo > 0
                                  ? Colors.amber.shade900
                                  : cs.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _montoCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    final text = newValue.text;
                    if (text.isEmpty) return newValue;
                    if (RegExp(r'^\d*([.,]\d{0,2})?$').hasMatch(text)) {
                      return newValue;
                    }
                    return oldValue;
                  }),
                ],
                decoration: InputDecoration(
                  labelText: 'Monto de Descuento (Bs)',
                  hintText: '0.00',
                  prefixIcon: const Icon(Icons.attach_money_rounded),
                  suffixIcon: _montoCtrl.text.isNotEmpty &&
                          _montoCtrl.text != '0' &&
                          _montoCtrl.text != '0.00'
                      ? IconButton(
                          tooltip: 'Limpiar a 0.00',
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() {
                              _montoCtrl.text = '0.00';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  helperText: 'Dejar en 0 si no se aplica ningún descuento',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _motivoCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motivo del Descuento',
                  hintText: 'Ej: Préstamo interno, anticipo, fondo, etc.',
                  prefixIcon: const Icon(Icons.notes_rounded),
                  suffixIcon: _motivoCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Limpiar motivo',
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            setState(() {
                              _motivoCtrl.clear();
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 14, color: cs.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Este descuento solo afecta el pago bancario interno. La planilla ministerial mantiene el monto fiscal original.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (emp.descuento > 0)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: BorderSide(color: Colors.red.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Anular Descuento'),
                onPressed: _anularDescuento,
              )
            else
              const SizedBox.shrink(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: const Text('Guardar'),
                  onPressed: _guardar,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
