/// Piezas de la carga en lote del paso de familias: estado de cada fila, celda
/// de resultado, campo que pone un costo a todas las marcadas y barra con
/// Calcular y Guardar. El servidor calcula cada familia igual que en el editor
/// (listas activas, porcentajes, IVA, IT y flete): para cambiar un porcentaje
/// hay que abrir el editor.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/ancho_dialogo.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_dialogos.dart';

/// En que esta una familia de la tabla en lote.
enum EstadoLote {
  /// No se le escribio costo.
  sinCosto,

  /// Lo escrito no es un costo mayor a cero.
  invalido,

  /// Ya no esta entre las activas: no se reprecia.
  inactiva,

  /// El costo escrito es el que ya tiene guardado en la propuesta.
  igualAlGuardado,

  /// Tiene un costo nuevo que todavia no se calculo (o se cambio despues).
  sinCalcular,

  /// Calculada con el costo escrito y se puede guardar.
  lista,

  /// Calculada con el costo escrito, pero no se podria guardar.
  conProblema;

  /// Entra en "Calcular".
  bool get seCalcula => this == sinCalcular || this == conProblema;
}

/// Que estado tiene la familia, desde lo escrito y la ultima vista previa.
EstadoLote estadoLote({
  required bool activa,
  required String escrito,
  required double? costoGuardado,
  required CalculoFamiliaEntity? previa,
}) {
  if (!activa) return EstadoLote.inactiva;
  final texto = escrito.trim();
  if (texto.isEmpty) return EstadoLote.sinCosto;
  final costo = importeDesdeTexto(texto);
  if (costo == null || costo <= 0) return EstadoLote.invalido;
  final calculado = previa?.costo;
  if (previa != null &&
      calculado != null &&
      (calculado - costo).abs() < 0.00005) {
    return previa.sePuedeGuardar ? EstadoLote.lista : EstadoLote.conProblema;
  }
  if (costoGuardado != null && (costoGuardado - costo).abs() < 0.005) {
    return EstadoLote.igualAlGuardado;
  }
  return EstadoLote.sinCalcular;
}

final NumberFormat _fmtVariacion = NumberFormat('#,##0.0', 'es');

String variacionLegible(double v) {
  final signo = v > 0.05 ? '+' : '';
  return '$signo${_fmtVariacion.format(v)} %';
}

/// Sube en el color de error, baja en el principal: lo que se mira dos veces
/// antes de aprobar es cuanto SUBE.
Color colorVariacion(ColorScheme cs, double v) {
  if (v.abs() < 0.05) return cs.onSurfaceVariant;
  return v > 0 ? cs.error : cs.primary;
}

// Campo y resultado

/// El costo de una familia, escrito en la misma fila.
class CampoCostoLote extends StatelessWidget {
  const CampoCostoLote({
    super.key,
    required this.controlador,
    required this.habilitado,
    required this.invalido,
    required this.cambiado,
    this.etiqueta,
  });

  final TextEditingController controlador;
  final bool habilitado;
  final bool invalido;

  /// Distinto del guardado: es lo que se va a calcular y guardar.
  final bool cambiado;

  /// Solo en la tarjeta del telefono; en la tabla lo dice la cabecera.
  final String? etiqueta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final borde =
        invalido ? cs.error : (cambiado ? cs.tertiary : cs.outlineVariant);
    return SizedBox(
      height: etiqueta == null ? 40 : 48,
      child: TextField(
        controller: controlador,
        enabled: habilitado,
        textAlign: TextAlign.end,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        textInputAction: TextInputAction.next,
        style: context.numero(
          fuerte: cambiado,
          color: invalido ? cs.error : null,
        ),
        decoration: InputDecoration(
          isDense: true,
          labelText: etiqueta,
          hintText: '--',
          filled: true,
          fillColor:
              invalido
                  ? cs.errorContainer.withValues(alpha: 0.5)
                  : (cambiado
                      ? cs.tertiaryContainer
                      : cs.surfaceContainerLowest),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Esp.s,
            vertical: Esp.s,
          ),
          border: const OutlineInputBorder(),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: borde,
              width: invalido || cambiado ? 1.5 : 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: invalido ? cs.error : cs.primary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Una pastilla de estado con icono opcional. Mismos colores que [Etiqueta]
/// (salen del tema); sirve a la celda de resultado y a la barra del lote.
class ChipLote extends StatelessWidget {
  const ChipLote({
    super.key,
    required this.texto,
    this.tono = TonoEtiqueta.neutro,
    this.icono,
  });

  final String texto;
  final TonoEtiqueta tono;
  final IconData? icono;

  /// El par fondo/letra del tono, para quien dibuja su propia pastilla.
  static (Color, Color) coloresDe(
    ColorScheme cs,
    TonoEtiqueta tono,
  ) => switch (tono) {
    TonoEtiqueta.exito => (cs.primaryContainer, cs.onPrimaryContainer),
    TonoEtiqueta.aviso => (cs.tertiaryContainer, cs.onTertiaryContainer),
    TonoEtiqueta.error => (cs.errorContainer, cs.onErrorContainer),
    TonoEtiqueta.neutro => (cs.surfaceContainerHighest, cs.onSurfaceVariant),
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (fondo, letra) = coloresDe(cs, tono);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 3),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(Esquina.pastilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: letra),
            const SizedBox(width: Esp.xs),
          ],
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: letra,
                fontWeight: Peso.titulo,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Que pasaria con la familia al guardar, segun la ultima vista previa. Un
/// problema se explica aparte, con [MotivoDelProblema], bajo la fila o la
/// tarjeta: ahi hay ancho para leerlo.
class ResultadoLote extends StatelessWidget {
  const ResultadoLote({super.key, required this.estado, this.previa});

  final EstadoLote estado;
  final CalculoFamiliaEntity? previa;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (estado) {
      case EstadoLote.sinCosto:
        return Text('--', style: context.apagado());
      case EstadoLote.inactiva:
        return Text('Inactiva: no se reprecia', style: context.apagado());
      case EstadoLote.invalido:
        return const ChipLote(
          texto: 'Costo inválido',
          tono: TonoEtiqueta.error,
          icono: Icons.error_outline,
        );
      case EstadoLote.igualAlGuardado:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: Esp.xs),
            Flexible(
              child: Text('Igual al guardado', style: context.apagado()),
            ),
          ],
        );
      case EstadoLote.sinCalcular:
        return const ChipLote(
          texto: 'Sin calcular',
          icono: Icons.pending_outlined,
        );
      case EstadoLote.lista:
        final p = previa!;
        final n = p.lineasAEscribir;
        final v = p.variacionMedia;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChipLote(
              texto: 'Lista para guardar',
              tono: TonoEtiqueta.exito,
              icono: Icons.check_circle_outline,
            ),
            const SizedBox(height: Esp.xs),
            // "precios" para que no se lea como la variacion del costo, que
            // esta en la columna de al lado.
            Tooltip(
              message:
                  'Cuánto cambian en promedio los precios por tonelada '
                  'contra los vigentes',
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          n == 0
                              ? 'Solo el costo'
                              : (n == 1 ? '1 lista' : '$n listas'),
                      style: context.numero(fuerte: true),
                    ),
                    if (v != null) ...[
                      TextSpan(text: ' · precios ', style: context.apagado()),
                      TextSpan(
                        text: variacionLegible(v),
                        style: context.numero(
                          fuerte: true,
                          color: colorVariacion(cs, v),
                        ),
                      ),
                    ],
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      case EstadoLote.conProblema:
        return const ChipLote(
          texto: 'No se puede guardar',
          tono: TonoEtiqueta.error,
          icono: Icons.error_outline,
        );
    }
  }
}

/// Por que una familia no se puede guardar, escrito donde se ve: no en un
/// tooltip, que en el telefono no existe y en escritorio nadie espera.
///
/// Muestra el motivo entero si entra en dos lineas; si no, su primera frase, y
/// "Ver completo" abre todos. Con mas de un motivo agrega "+N más".
class MotivoDelProblema extends StatelessWidget {
  const MotivoDelProblema({
    super.key,
    required this.motivos,
    this.familia = '',
  });

  /// No vacia: sale de [motivosDelProblema].
  final List<String> motivos;

  /// Para el titulo del cuadro con el texto completo: "Familia 8305 · Couche".
  final String familia;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final estilo = tt.bodySmall?.copyWith(color: cs.onSurface, height: 1.3);
    final entero = motivos.first;
    final extra = motivos.length - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(Esp.s, Esp.s, Esp.s, Esp.s),
      decoration: BoxDecoration(
        color: cs.errorContainer.withValues(
          alpha: cs.brightness == Brightness.dark ? 0.28 : 0.35,
        ),
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline, size: 18, color: cs.error),
          ),
          const SizedBox(width: Esp.s),
          Expanded(
            child: LayoutBuilder(
              builder: (context, caja) {
                bool cabe(String t) =>
                    !caja.maxWidth.isFinite ||
                    !(TextPainter(
                      text: TextSpan(text: t, style: estilo),
                      maxLines: 2,
                      textDirection: ui.TextDirection.ltr,
                      textScaler: MediaQuery.textScalerOf(context),
                    )..layout(maxWidth: caja.maxWidth)).didExceedMaxLines;
                final muestra = cabe(entero) ? entero : primeraFrase(entero);
                final hayMas =
                    extra > 0 ||
                    muestra.length < entero.length ||
                    !cabe(muestra);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      muestra,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: estilo,
                    ),
                    if (hayMas)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton(
                            onPressed:
                                () => mostrarMotivosDelProblema(
                                  context,
                                  familia: familia,
                                  motivos: motivos,
                                ),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.only(right: Esp.s),
                              minimumSize: const Size(0, 28),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Ver completo'),
                          ),
                          if (extra > 0)
                            Text('+$extra más', style: context.apagado()),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// El cuadro con todos los motivos, enteros y seleccionables (para copiarlos).
Future<void> mostrarMotivosDelProblema(
  BuildContext context, {
  required String familia,
  required List<String> motivos,
}) {
  final tt = Theme.of(context).textTheme;
  return showDialog<void>(
    context: context,
    builder:
        (c) => AlertDialog(
          title: const Text('Por qué no se puede guardar'),
          content: SizedBox(
            width: anchoDialogo(c, 520),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (familia.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Esp.s),
                      child: Text(
                        familia,
                        style: tt.titleSmall?.copyWith(fontWeight: Peso.titulo),
                      ),
                    ),
                  for (final m in motivos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Esp.s),
                      child: SelectableText(m, style: tt.bodyMedium),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cerrar'),
            ),
          ],
        ),
  );
}

/// Por que no se puede guardar: el impedimento (candado de utilidad, familia
/// inactiva...) y, despues, un mensaje por cada lista fuera de orden. Nunca
/// vacia.
List<String> motivosDelProblema(CalculoFamiliaEntity? previa) {
  if (previa == null) return const ['No se pudo calcular.'];
  final motivos = [
    if (previa.impedimento != null && previa.impedimento!.trim().isNotEmpty)
      previa.impedimento!.trim(),
    for (final e in previa.errores)
      if (e.trim().isNotEmpty) e.trim(),
  ];
  return motivos.isEmpty
      ? const ['No hay nada que guardar con ese costo.']
      : motivos;
}

/// La primera frase: corta en el primer punto seguido de espacio y mayuscula,
/// para no partir importes como "1.250,00".
String primeraFrase(String texto) {
  final t = texto.trim();
  final corte = RegExp(r'\.\s+(?=[A-ZÁÉÍÓÚÑ¿¡])').firstMatch(t);
  return corte == null ? t : t.substring(0, corte.start + 1);
}

// Un costo para las marcadas

/// El costo que se pone a todas las familias marcadas, con su boton.
///
/// El campo es de este widget y no de la pantalla: vive y se libera con el.
class CostoParaMarcadas extends StatefulWidget {
  const CostoParaMarcadas({
    super.key,
    required this.marcadas,
    required this.habilitado,
    required this.compacto,
    required this.onPoner,
  });

  final int marcadas;
  final bool habilitado;
  final bool compacto;

  /// Recibe el costo por tonelada, ya leido y mayor a cero.
  final ValueChanged<double> onPoner;

  @override
  State<CostoParaMarcadas> createState() => _CostoParaMarcadasState();
}

class _CostoParaMarcadasState extends State<CostoParaMarcadas> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double? get _costo {
    final c = importeDesdeTexto(_ctrl.text);
    return c != null && c > 0 ? c : null;
  }

  bool get _puede => widget.habilitado && widget.marcadas > 0 && _costo != null;

  void _poner() {
    final c = _costo;
    if (!_puede || c == null) return;
    widget.onPoner(c);
  }

  @override
  Widget build(BuildContext context) {
    final escrito = _ctrl.text.trim().isNotEmpty;
    final campo = TextField(
      controller: _ctrl,
      enabled: widget.habilitado,
      textAlign: TextAlign.end,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _poner(),
      style: context.numero(fuerte: true),
      decoration: InputDecoration(
        labelText: 'Costo propuesto',
        prefixText: 'USD ',
        suffixText: '/t',
        border: const OutlineInputBorder(),
        isDense: true,
        errorText: escrito && _costo == null ? 'Mayor a cero' : null,
      ),
    );
    final String rotulo;
    if (widget.marcadas == 0) {
      rotulo = widget.compacto ? 'Marque familias' : 'Marque las familias';
    } else if (widget.compacto) {
      rotulo = 'Poner (${widget.marcadas})';
    } else {
      rotulo =
          widget.marcadas == 1
              ? 'Poner a la marcada'
              : 'Poner a las ${widget.marcadas} marcadas';
    }
    final boton = FilledButton.icon(
      onPressed: _puede ? _poner : null,
      icon: const Icon(Icons.done_all_rounded, size: 18),
      label: Text(rotulo),
    );

    if (widget.compacto) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: campo),
          const SizedBox(width: Esp.s),
          Padding(padding: const EdgeInsets.only(top: 2), child: boton),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 210, child: campo),
        const SizedBox(width: Esp.s),
        Padding(padding: const EdgeInsets.only(top: 2), child: boton),
      ],
    );
  }
}

// Barra del lote

/// Cuantas familias hay en cada estado, para la barra.
@immutable
class CuentaLote {
  const CuentaLote({
    required this.sinCalcular,
    required this.listas,
    required this.conProblema,
    required this.invalidos,
    required this.lineas,
  });

  final int sinCalcular;
  final int listas;
  final int conProblema;
  final int invalidos;

  /// Listas de precio que se escribirian con las familias listas.
  final int lineas;

  int get aCalcular => sinCalcular + conProblema;
  bool get hayAlgo => sinCalcular + listas + conProblema + invalidos > 0;

  /// Cuantas marcadas estan en [e]. Solo cuentan los estados de la barra.
  int cuantas(EstadoLote e) => switch (e) {
    EstadoLote.sinCalcular => sinCalcular,
    EstadoLote.lista => listas,
    EstadoLote.conProblema => conProblema,
    EstadoLote.invalido => invalidos,
    _ => 0,
  };
}

/// Abajo del paso en lote: lo que hay para calcular y guardar y los dos
/// botones. Cada cifra es un filtro: tocarla deja en la lista solo esas
/// familias ("Ver solo con problemas"); tocarla otra vez las vuelve a mostrar.
class BarraLote extends StatelessWidget {
  const BarraLote({
    super.key,
    required this.cuenta,
    required this.margen,
    required this.compacto,
    required this.avance,
    required this.onCalcular,
    required this.onGuardar,
    required this.verSolo,
    required this.onVerSolo,
    this.costo,
  });

  final CuentaLote cuenta;
  final double margen;
  final bool compacto;

  /// Mientras calcula o guarda.
  final ({int hechas, int total, bool guardando})? avance;
  final VoidCallback? onCalcular;
  final VoidCallback? onGuardar;

  /// El estado por el que se esta filtrando la lista, si hay uno.
  final EstadoLote? verSolo;
  final ValueChanged<EstadoLote?> onVerSolo;

  /// Telefono: el costo para las marcadas y su boton, sobre Calcular y Guardar
  /// (a mano del pulgar). En escritorio vive en la barra de la tabla.
  final Widget? costo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final a = avance;

    Widget chip(
      EstadoLote e,
      String texto,
      TonoEtiqueta tono,
      IconData icono,
      String ayuda,
    ) => _ChipFiltro(
      texto: texto,
      tono: tono,
      icono: icono,
      activo: verSolo == e,
      ayuda: ayuda,
      compacto: compacto,
      onTap: () => onVerSolo(verSolo == e ? null : e),
    );

    final Widget estado;
    if (a != null) {
      estado = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${a.guardando ? 'Guardando' : 'Calculando'} ${a.hechas} de '
            '${a.total} familias…',
            style: context.apagado(),
          ),
          const SizedBox(height: Esp.xs),
          LinearProgressIndicator(
            value: a.total == 0 ? null : a.hechas / a.total,
            minHeight: 4,
          ),
        ],
      );
    } else if (!cuenta.hayAlgo) {
      estado = Text(
        compacto
            ? 'Escriba costos para calcular.'
            : 'Escriba el costo de las familias que quiere repreciar.',
        textAlign: compacto ? TextAlign.start : TextAlign.end,
        style: context.apagado(),
      );
    } else {
      estado = Wrap(
        spacing: compacto ? Esp.xs + 2 : Esp.s,
        runSpacing: Esp.xs,
        children: [
          if (cuenta.sinCalcular > 0)
            chip(
              EstadoLote.sinCalcular,
              cuenta.sinCalcular == 1
                  ? '1 familia sin calcular'
                  : '${cuenta.sinCalcular} familias sin calcular',
              TonoEtiqueta.neutro,
              Icons.pending_outlined,
              'Ver solo las que faltan calcular',
            ),
          if (cuenta.listas > 0)
            chip(
              EstadoLote.lista,
              cuenta.listas == 1
                  ? '1 familia lista para guardar'
                  : '${cuenta.listas} familias listas para guardar',
              TonoEtiqueta.exito,
              Icons.check_circle_outline,
              'Ver solo las listas para guardar',
            ),
          if (cuenta.conProblema > 0)
            chip(
              EstadoLote.conProblema,
              cuenta.conProblema == 1
                  ? '1 familia con problemas'
                  : '${cuenta.conProblema} familias con problemas',
              TonoEtiqueta.error,
              Icons.error_outline,
              'Ver solo con problemas',
            ),
          if (cuenta.invalidos > 0)
            chip(
              EstadoLote.invalido,
              cuenta.invalidos == 1
                  ? '1 costo inválido'
                  : '${cuenta.invalidos} costos inválidos',
              TonoEtiqueta.error,
              Icons.error_outline,
              'Ver solo con costo inválido',
            ),
        ],
      );
    }

    final calcular = BotonAccion(
      etiqueta:
          cuenta.aCalcular == 0 ? 'Calcular' : 'Calcular ${cuenta.aCalcular}',
      etiquetaOcupado: 'Calculando',
      icono: Icons.calculate_outlined,
      tonal: true,
      ocupado: a != null && !a.guardando,
      onPressed: onCalcular,
    );
    final guardar = BotonAccion(
      etiqueta: cuenta.listas == 0 ? 'Guardar' : 'Guardar ${cuenta.listas}',
      etiquetaOcupado: 'Guardando',
      icono: Icons.save_outlined,
      ocupado: a != null && a.guardando,
      onPressed: onGuardar,
    );

    return Container(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          cs.tertiary.withValues(alpha: 0.06),
          cs.surfaceContainerLow,
        ),
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      padding: EdgeInsets.fromLTRB(margen, Esp.s, margen, Esp.s),
      child:
          compacto
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  estado,
                  if (costo != null) ...[const SizedBox(height: Esp.s), costo!],
                  const SizedBox(height: Esp.s),
                  Row(
                    children: [
                      Expanded(child: calcular),
                      const SizedBox(width: Esp.s),
                      Expanded(child: guardar),
                    ],
                  ),
                ],
              )
              : Row(
                children: [
                  Expanded(
                    child: Align(
                      // El texto de ayuda queda junto a los botones; las
                      // cifras y el avance, a la izquierda.
                      alignment:
                          a == null && !cuenta.hayAlgo
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                      child: estado,
                    ),
                  ),
                  const SizedBox(width: Esp.m),
                  calcular,
                  const SizedBox(width: Esp.s),
                  guardar,
                ],
              ),
    );
  }
}

/// Una cifra de la barra que filtra la lista al tocarla.
class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({
    required this.texto,
    required this.tono,
    required this.icono,
    required this.activo,
    required this.ayuda,
    required this.compacto,
    required this.onTap,
  });

  /// Telefono: sin el icono de filtro del final, para que entren dos en una
  /// linea.
  final bool compacto;
  final String texto;
  final TonoEtiqueta tono;
  final IconData icono;
  final bool activo;
  final String ayuda;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (fondo, letra) = ChipLote.coloresDe(cs, tono);
    return Tooltip(
      message: activo ? 'Quitar el filtro: ver todas' : ayuda,
      child: Material(
        color: fondo,
        shape: StadiumBorder(
          side: BorderSide(
            color: activo ? letra : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compacto ? Esp.xs + 2 : Esp.m,
              vertical: Esp.xs + 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!compacto) ...[
                  Icon(icono, size: 14, color: letra),
                  const SizedBox(width: Esp.xs),
                ],
                Flexible(
                  child: Text(
                    texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: letra,
                      fontWeight: Peso.titulo,
                    ),
                  ),
                ),
                if (!compacto) ...[
                  const SizedBox(width: Esp.xs),
                  Icon(
                    activo ? Icons.filter_alt : Icons.filter_alt_outlined,
                    size: 14,
                    color: letra,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
