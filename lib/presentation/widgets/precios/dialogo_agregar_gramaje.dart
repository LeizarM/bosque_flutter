/// Agregar un gramaje a un grupo de familia con su tipo normal
/// (tpr_gramajeTipo, accion agregar).
///
/// El primer gramaje de un grupo lo pasa a usar la tabla: sus otros gramajes
/// quedan «sin tipo» hasta que se agreguen. El dialogo lo avisa antes.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/grupo_familia_sap_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/ancho_dialogo.dart';

/// Lo que se manda a agregar.
@immutable
class ResultadoAgregarGramaje {
  const ResultadoAgregarGramaje({
    required this.idGrpFamiliaSap,
    required this.gramaje,
    required this.idTipo,
    required this.movible,
    required this.candado,
    required this.motivo,
  });

  final BigInt idGrpFamiliaSap;
  final double gramaje;
  final BigInt idTipo;
  final bool movible;
  final bool candado;
  final String? motivo;
}

/// El backend rechaza gramajes de 1 g o menos.
const double _gramajeMinimo = 1;

class DialogoAgregarGramaje extends StatefulWidget {
  const DialogoAgregarGramaje({
    super.key,
    required this.grupos,
    required this.tipos,
    required this.gruposConFilas,
    required this.onConfirmar,
    this.idGrupo,
    this.gramaje,
  });

  final List<GrupoFamiliaSapEntity> grupos;

  /// Solo los tipos activos.
  final List<TipoProductoEntity> tipos;

  /// Los grupos que ya usan la tabla: para avisar de los que no.
  final Set<BigInt> gruposConFilas;

  /// Hace el alta. Devuelve el mensaje de error o null si salio bien.
  final Future<String?> Function(ResultadoAgregarGramaje r) onConfirmar;

  /// Valores de partida (al agregar un gramaje «sin tipo» o desde un grupo).
  final BigInt? idGrupo;
  final double? gramaje;

  @override
  State<DialogoAgregarGramaje> createState() => _DialogoAgregarGramajeState();
}

class _DialogoAgregarGramajeState extends State<DialogoAgregarGramaje> {
  late final TextEditingController _gramaje = TextEditingController(
    text: widget.gramaje == null ? '' : _formatear(widget.gramaje!),
  );
  final _motivo = TextEditingController();
  BigInt? _grupo;
  BigInt? _tipo;
  bool _movible = false;
  // Como en la base: sin decir nada, el gramaje nace con el candado puesto.
  bool _candado = true;
  bool _intento = false;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _grupo = widget.idGrupo;
  }

  @override
  void dispose() {
    _gramaje.dispose();
    _motivo.dispose();
    super.dispose();
  }

  static String _formatear(double g) =>
      g == g.roundToDouble() ? g.toStringAsFixed(0) : g.toString();

  double? get _valorGramaje {
    final v = double.tryParse(_gramaje.text.trim().replaceAll(',', '.'));
    return v == null || v <= _gramajeMinimo ? null : v;
  }

  Future<void> _confirmar() async {
    setState(() => _intento = true);
    final g = _valorGramaje;
    if (_grupo == null || _tipo == null || g == null) return;

    setState(() {
      _guardando = true;
      _error = null;
    });
    final motivo = _motivo.text.trim();
    final error = await widget.onConfirmar(
      ResultadoAgregarGramaje(
        idGrpFamiliaSap: _grupo!,
        gramaje: g,
        idTipo: _tipo!,
        movible: _movible,
        candado: _candado,
        motivo: motivo.isEmpty ? null : motivo,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _guardando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final grupos = ordenadosPor(widget.grupos, (g) => g.nombreVisible);
    final tipos = ordenadosPor(widget.tipos, (t) => t.nombreLegible);
    final grupoNuevo =
        _grupo != null && !widget.gruposConFilas.contains(_grupo);

    return AlertDialog(
      icon: Icon(Icons.add_circle_outline, color: context.cs.primary),
      title: const Text('Agregar gramaje'),
      insetPadding: const EdgeInsets.all(Esp.l),
      content: SingleChildScrollView(
        child: SizedBox(
          width: anchoDialogo(context, 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ComboBuscable<BigInt>(
                etiqueta: 'Grupo de familia *',
                valor: _grupo,
                ayuda: _intento && _grupo == null ? 'Elija un grupo' : null,
                opciones: [
                  for (final g in grupos)
                    DropdownMenuEntry<BigInt>(
                      value: g.idGrpFamiliaSap,
                      label: g.nombreVisible,
                      labelWidget: Text(
                        g.nombreVisible,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onElegir:
                    _guardando ? (_) {} : (v) => setState(() => _grupo = v),
              ),
              if (grupoNuevo)
                const NotaDelDato(
                  tono: TonoNota.aviso,
                  texto:
                      'Este grupo todavía no usa el tipo por gramaje. Al '
                      'agregar el primero, sus otros gramajes quedan «sin '
                      'tipo» hasta que los agregue también.',
                ),
              const SizedBox(height: Esp.m),
              TextField(
                controller: _gramaje,
                enabled: !_guardando,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Gramaje *',
                  suffixText: 'g',
                  helperText: 'Mayor que 1, con hasta dos decimales',
                  errorText:
                      _intento && _valorGramaje == null
                          ? 'Escriba un gramaje mayor que 1'
                          : null,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Esp.m),
              DropdownButtonFormField<BigInt>(
                value: _tipo,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Tipo normal *',
                  helperText: 'El tipo al que vuelve si se mueve',
                  errorText: _intento && _tipo == null ? 'Elija un tipo' : null,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final t in tipos)
                    DropdownMenuItem<BigInt>(
                      value: t.idTipo,
                      child: Text(
                        t.nombreLegible,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _guardando ? null : (v) => setState(() => _tipo = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _movible,
                onChanged:
                    _guardando ? null : (v) => setState(() => _movible = v),
                title: const Text('Movible'),
                subtitle: const Text('Se puede pasar a otro tipo'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _candado,
                onChanged:
                    _guardando ? null : (v) => setState(() => _candado = v),
                title: const Text('Candado'),
                subtitle: const Text(
                  'Al moverlo, el costo real no puede superar el precio',
                ),
              ),
              TextField(
                controller: _motivo,
                enabled: !_guardando,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Motivo (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null)
                NotaDelDato(tono: TonoNota.error, texto: _error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        BotonAccion(
          etiqueta: 'Agregar',
          etiquetaOcupado: 'Agregando…',
          icono: Icons.save_outlined,
          ocupado: _guardando,
          onPressed: _confirmar,
        ),
      ],
    );
  }
}
