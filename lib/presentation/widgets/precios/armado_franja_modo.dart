/// La franja de arriba del paso de familias: el selector "Una por una | En lote"
/// y un "?" que despliega como se arma. Cerrada, ocupa una linea.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';

class FranjaModoFamilias extends StatefulWidget {
  const FranjaModoFamilias({
    super.key,
    required this.enLote,
    required this.compacto,
    required this.habilitado,
    required this.conPasos,
    required this.onEntrar,
    required this.onSalir,
    this.resumen,
  });

  final bool enLote;

  /// Telefono: sin iconos ni texto al lado del selector.
  final bool compacto;
  final bool habilitado;

  /// Todavia no hay propuesta: la ayuda cuenta los tres pasos.
  final bool conPasos;

  /// Lo que va armado, en una linea. Reemplaza al texto corto del modo.
  final String? resumen;

  final VoidCallback onEntrar;
  final VoidCallback onSalir;

  @override
  State<FranjaModoFamilias> createState() => _FranjaModoFamiliasState();
}

class _FranjaModoFamiliasState extends State<FranjaModoFamilias> {
  bool _abierta = false;

  String get _corto =>
      widget.resumen ??
      (widget.enLote
          ? 'Marque familias, escriba el costo y toque Poner. Después, Guardar.'
          : 'Toque una familia, o cargue varias a la vez.');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chico = widget.compacto;

    final selector = SegmentedButton<bool>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(
          value: false,
          label: const Text('Una por una'),
          icon: chico ? null : const Icon(Icons.touch_app_outlined, size: 18),
          tooltip: 'Cargar una familia a la vez, en el editor',
        ),
        ButtonSegment(
          value: true,
          label: const Text('En lote'),
          icon:
              chico
                  ? null
                  : const Icon(Icons.playlist_add_check_rounded, size: 18),
          tooltip: 'Cargar varias familias a la vez',
        ),
      ],
      selected: {widget.enLote},
      onSelectionChanged:
          widget.habilitado
              ? (s) => s.first ? widget.onEntrar() : widget.onSalir()
              : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            selector,
            const SizedBox(width: Esp.m),
            if (chico)
              const Spacer()
            else
              Expanded(
                child: Text(
                  _corto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.apagado(),
                ),
              ),
            IconButton(
              tooltip: _abierta ? 'Ocultar la ayuda' : 'Cómo se arma',
              isSelected: _abierta,
              onPressed: () => setState(() => _abierta = !_abierta),
              icon: const Icon(Icons.help_outline_rounded),
              selectedIcon: const Icon(Icons.help_rounded),
              color: cs.onSurfaceVariant,
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child:
              _abierta
                  ? Padding(
                    padding: const EdgeInsets.only(top: Esp.xs),
                    child: _Ayuda(
                      enLote: widget.enLote,
                      compacto: chico,
                      conPasos: widget.conPasos,
                    ),
                  )
                  : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// La explicacion larga. Sin borde: es un texto, no una pantalla.
class _Ayuda extends StatelessWidget {
  const _Ayuda({
    required this.enLote,
    required this.compacto,
    required this.conPasos,
  });

  final bool enLote;
  final bool compacto;
  final bool conPasos;

  static const _pasos = [
    ('Elija una familia', 'De a una, o varias a la vez con «En lote».'),
    (
      'Escriba el costo',
      'Y, si hace falta, ajuste el % de utilidad de cada lista.',
    ),
    ('Guarde', 'La propuesta se crea con la primera familia.'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final texto =
        enLote
            ? 'Carga en lote: marque las familias, escriba el costo propuesto '
                'y toque «Poner a las marcadas»; se calculan solas. También '
                'puede escribirlo fila por fila y tocar Calcular. Se guardan '
                'solo las marcadas: desmarcar una descarta su costo. Cada '
                'familia se calcula con sus listas y sus porcentajes.'
            : 'Toque una familia para cargarla de a una (ahí también cambia '
                'el % de utilidad), o cargue varias a la vez.';

    Widget paso(int i) {
      final (titulo, detalle) = _pasos[i];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${i + 1}',
              style: tt.labelSmall?.copyWith(
                color: cs.onPrimary,
                fontWeight: Peso.dato,
              ),
            ),
          ),
          const SizedBox(width: Esp.s),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$titulo. ',
                    style: const TextStyle(fontWeight: Peso.titulo),
                  ),
                  TextSpan(text: detalle),
                ],
              ),
              style: tt.bodySmall,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (conPasos) ...[
            if (compacto)
              for (var i = 0; i < _pasos.length; i++) ...[
                if (i > 0) const SizedBox(height: Esp.xs),
                paso(i),
              ]
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < _pasos.length; i++) ...[
                    if (i > 0) const SizedBox(width: Esp.l),
                    Expanded(child: paso(i)),
                  ],
                ],
              ),
            const SizedBox(height: Esp.s),
          ],
          Text(texto, style: context.apagado()),
        ],
      ),
    );
  }
}
