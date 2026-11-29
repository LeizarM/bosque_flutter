import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';

/// Aviso de la seccion "Parametros de gramaje": cuantos grupos tienen tipos con
/// rangos que se pisan y el boton para corregirlos en lote.
///
/// Escritorio: texto y boton en una fila. Telefono: el boton va debajo y ocupa
/// el ancho, para que se toque bien y el texto no se apriete.
class AvisoSolapesRango extends StatelessWidget {
  const AvisoSolapesRango({
    super.key,
    required this.cantidad,
    required this.aire,
    required this.onCorregir,
  });

  final int cantidad;
  final Aire aire;
  final VoidCallback onCorregir;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          cantidad == 1
              ? '1 grupo tiene rangos que se pisan'
              : '$cantidad grupos tienen rangos que se pisan',
          style: tt.titleSmall?.copyWith(
            fontWeight: Peso.titulo,
            color: cs.onTertiaryContainer,
          ),
        ),
        const SizedBox(height: Esp.xs),
        Text(
          'Un gramaje que cae en dos tipos a la vez deja ambiguo su tipo. Los '
          'grupos están marcados con «Revisar» en la lista.',
          style: tt.bodySmall?.copyWith(color: cs.onTertiaryContainer),
        ),
      ],
    );

    // Relleno y no tonal: el tonal pierde contraste sobre el fondo de aviso.
    final boton = FilledButton.icon(
      onPressed: onCorregir,
      icon: const Icon(Icons.auto_fix_high),
      label: const Text('Corregir en lote'),
    );

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      child:
          aire.esChico
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: cs.onTertiaryContainer,
                      ),
                      const SizedBox(width: Esp.s),
                      Expanded(child: textos),
                    ],
                  ),
                  const SizedBox(height: Esp.m),
                  boton,
                ],
              )
              : Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 22,
                    color: cs.onTertiaryContainer,
                  ),
                  const SizedBox(width: Esp.m),
                  Expanded(child: textos),
                  const SizedBox(width: Esp.m),
                  boton,
                ],
              ),
    );
  }
}
