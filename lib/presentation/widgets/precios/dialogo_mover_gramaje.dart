/// Mover un gramaje a otro tipo (tpr_gramajeTipo, accion mover).
///
/// Antes de confirmar muestra que se mueve (familias y articulos) y la revision
/// del candado lista por lista: el precio mas bajo de las familias con ese
/// gramaje contra su costo real con IVA/IT. Si el candado esta activo y alguna
/// lista falla el cambio no se puede hacer. Si el backend igual lo rechaza
/// (400), el mensaje se queda en el dialogo y no se pierde lo escrito.
///
/// Tres disposiciones segun el ancho de la ventana:
/// * escritorio / web (>= 1000 px): dos columnas. A la izquierda "Que se mueve";
///   a la derecha el formulario y el candado. Pie fijo con las acciones.
/// * tableta (600 a 1000 px): una columna dentro de un dialogo, con pie fijo.
/// * movil (< 600 px): pantalla completa con las secciones resumidas: la lista
///   de familias y las listas del candado quedan plegadas (el candado se abre
///   solo si alguna falla) y las acciones van en una barra inferior.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/afectados_gramaje.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cifra_resumen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/precios/tabla_propuestas.dart';

/// Un tipo al que se puede mover el gramaje.
typedef DestinoGramaje = ({BigInt id, String nombre});

/// Largo de la columna motivo de tpr_gramajeTipo.
const int _largoMotivo = 200;

class DialogoMoverGramaje extends ConsumerStatefulWidget {
  const DialogoMoverGramaje({
    super.key,
    required this.fila,
    required this.destinos,
    required this.onConfirmar,
  });

  final GramajeTipoEntity fila;

  /// Los tipos que ya usa el grupo, menos el actual.
  final List<DestinoGramaje> destinos;

  /// Hace el cambio. Devuelve el mensaje de error o null si salio bien.
  final Future<String?> Function(BigInt idTipo, String motivo) onConfirmar;

  @override
  ConsumerState<DialogoMoverGramaje> createState() =>
      _DialogoMoverGramajeState();
}

class _DialogoMoverGramajeState extends ConsumerState<DialogoMoverGramaje> {
  final _motivo = TextEditingController();
  BigInt? _destino;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await widget.onConfirmar(_destino!, _motivo.text.trim());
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

  void _cerrar() => Navigator.pop(context);

  String? get _nombreDestino {
    for (final d in widget.destinos) {
      if (d.id == _destino) return d.nombre;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.fila;
    final clave = ClaveGramaje(
      idGrpFamiliaSap: f.idGrpFamiliaSap,
      gramaje: f.gramaje,
    );
    final candado = ref.watch(candadoGramajeProvider(clave));

    // Con el candado activo y una lista que falla el backend lo rechaza: se
    // avisa antes en vez de dejar que el usuario escriba el motivo para nada.
    final bloqueado =
        f.candado && (candado.valueOrNull?.any((c) => !c.ok) ?? false);
    final puede =
        !_guardando &&
        !bloqueado &&
        _destino != null &&
        _motivo.text.trim().isNotEmpty;

    // El dialogo ocupa la ventana: el ancho de la ventana manda.
    final tam = MediaQuery.sizeOf(context);
    final aire = Aire.de(tam.width);

    Widget revision(bool compacto) => _RevisionCandado(
      candado: candado,
      activo: f.candado,
      compacto: compacto,
      onReintentar: () => ref.invalidate(candadoGramajeProvider(clave)),
    );
    final formulario = _Formulario(
      fila: f,
      destinos: widget.destinos,
      destino: _destino,
      nombreDestino: _nombreDestino,
      motivo: _motivo,
      deshabilitado: _guardando,
      onDestino: (v) => setState(() => _destino = v),
      onMotivo: () => setState(() {}),
    );
    final acciones = _Acciones(
      guardando: _guardando,
      puede: puede,
      onCancelar: _cerrar,
      onConfirmar: _confirmar,
    );
    final error =
        _error == null
            ? null
            : NotaDelDato(tono: TonoNota.error, texto: _error!);

    final Widget cuerpo = switch (aire) {
      Aire.justo => _Movil(
        fila: f,
        formulario: formulario,
        revision: revision(true),
        error: error,
        acciones: acciones,
        guardando: _guardando,
        onCerrar: _cerrar,
      ),
      Aire.medio => _Tableta(
        fila: f,
        alto: tam.height,
        formulario: formulario,
        revision: revision(false),
        error: error,
        acciones: acciones,
        guardando: _guardando,
        onCerrar: _cerrar,
      ),
      Aire.amplio => _Escritorio(
        fila: f,
        ancho: tam.width,
        alto: tam.height,
        formulario: formulario,
        revision: revision(false),
        error: error,
        acciones: acciones,
        guardando: _guardando,
        onCerrar: _cerrar,
      ),
    };

    // Mientras graba no se cierra: el resultado tiene que llegar a la pantalla.
    return PopScope(canPop: !_guardando, child: cuerpo);
  }
}

// ---------------------------------------------------------------------------
// Disposiciones
// ---------------------------------------------------------------------------

/// Escritorio y web: dos columnas y pie fijo.
class _Escritorio extends StatelessWidget {
  const _Escritorio({
    required this.fila,
    required this.ancho,
    required this.alto,
    required this.formulario,
    required this.revision,
    required this.error,
    required this.acciones,
    required this.guardando,
    required this.onCerrar,
  });

  final GramajeTipoEntity fila;
  final double ancho;
  final double alto;
  final Widget formulario;
  final Widget revision;
  final Widget? error;
  final Widget acciones;
  final bool guardando;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final anchoDialogo = ancho * 0.9 < 1120 ? ancho * 0.9 : 1120.0;
    final altoDialogo = alto * 0.88 < 780 ? alto * 0.88 : 780.0;

    return Dialog(
      insetPadding: const EdgeInsets.all(Esp.l),
      child: SizedBox(
        width: anchoDialogo,
        height: altoDialogo,
        child: Column(
          children: [
            _Cabecera(fila: fila, guardando: guardando, onCerrar: onCerrar),
            Divider(height: 1, color: cs.outlineVariant),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Que se mueve: crece con las familias y tiene su propio
                  // desplazamiento.
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(Esp.l),
                      child: AfectadosGramaje(fila: fila, compacto: false),
                    ),
                  ),
                  VerticalDivider(width: 1, color: cs.outlineVariant),
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(Esp.l),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          formulario,
                          const SizedBox(height: Esp.l),
                          revision,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: cs.outlineVariant),
            _Pie(error: error, acciones: acciones),
          ],
        ),
      ),
    );
  }
}

/// Tableta: una columna en un dialogo, con cabecera y pie fijos.
class _Tableta extends StatelessWidget {
  const _Tableta({
    required this.fila,
    required this.alto,
    required this.formulario,
    required this.revision,
    required this.error,
    required this.acciones,
    required this.guardando,
    required this.onCerrar,
  });

  final GramajeTipoEntity fila;
  final double alto;
  final Widget formulario;
  final Widget revision;
  final Widget? error;
  final Widget acciones;
  final bool guardando;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final altoDialogo = alto * 0.9 < 800 ? alto * 0.9 : 800.0;

    return Dialog(
      insetPadding: const EdgeInsets.all(Esp.l),
      child: SizedBox(
        width: 680,
        height: altoDialogo,
        child: Column(
          children: [
            _Cabecera(fila: fila, guardando: guardando, onCerrar: onCerrar),
            Divider(height: 1, color: cs.outlineVariant),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Esp.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    formulario,
                    const SizedBox(height: Esp.l),
                    AfectadosGramaje(fila: fila, compacto: false),
                    const SizedBox(height: Esp.l),
                    revision,
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: cs.outlineVariant),
            _Pie(error: error, acciones: acciones),
          ],
        ),
      ),
    );
  }
}

/// Movil: pantalla completa, secciones resumidas y barra de acciones abajo.
class _Movil extends StatelessWidget {
  const _Movil({
    required this.fila,
    required this.formulario,
    required this.revision,
    required this.error,
    required this.acciones,
    required this.guardando,
    required this.onCerrar,
  });

  final GramajeTipoEntity fila;
  final Widget formulario;
  final Widget revision;
  final Widget? error;
  final Widget acciones;
  final bool guardando;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close),
            onPressed: guardando ? null : onCerrar,
          ),
          title: Text('Mover ${fila.gramajeLegible} g'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Esp.l, Esp.s, Esp.l, Esp.xl),
          children: [
            Text(_contexto(fila), style: context.apagado()),
            const SizedBox(height: Esp.m),
            AfectadosGramaje(fila: fila, compacto: true),
            formulario,
            const SizedBox(height: Esp.l),
            revision,
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: _Pie(error: error, acciones: acciones, movil: true),
          ),
        ),
      ),
    );
  }
}

String _contexto(GramajeTipoEntity f) =>
    '${f.grpFam}. Hoy es ${f.tipo}'
    '${f.movido ? ' (su tipo normal es ${f.tipoBase})' : ''}.';

// ---------------------------------------------------------------------------
// Piezas
// ---------------------------------------------------------------------------

/// Titulo del dialogo (escritorio y tableta).
class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.fila,
    required this.guardando,
    required this.onCerrar,
  });

  final GramajeTipoEntity fila;
  final bool guardando;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(Esp.s),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.swap_horiz,
              color: cs.onPrimaryContainer,
              size: 22,
            ),
          ),
          const SizedBox(width: Esp.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mover ${fila.gramajeLegible} g',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(_contexto(fila), style: context.apagado()),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close),
            onPressed: guardando ? null : onCerrar,
          ),
        ],
      ),
    );
  }
}

/// "De LIVIANO a MEDIANO A", el destino y el motivo.
class _Formulario extends StatelessWidget {
  const _Formulario({
    required this.fila,
    required this.destinos,
    required this.destino,
    required this.nombreDestino,
    required this.motivo,
    required this.deshabilitado,
    required this.onDestino,
    required this.onMotivo,
  });

  final GramajeTipoEntity fila;
  final List<DestinoGramaje> destinos;
  final BigInt? destino;
  final String? nombreDestino;
  final TextEditingController motivo;
  final bool deshabilitado;
  final ValueChanged<BigInt?> onDestino;
  final VoidCallback onMotivo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cambio', style: context.tituloSeccion()),
        const SizedBox(height: Esp.s),
        _DeA(actual: fila.tipo, destino: nombreDestino),
        const SizedBox(height: Esp.m),
        DropdownButtonFormField<BigInt>(
          value: destino,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Pasar a',
            helperText: 'Solo los tipos que ya usa este grupo',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final d in ordenadosPor(destinos, (d) => d.nombre))
              DropdownMenuItem<BigInt>(value: d.id, child: Text(d.nombre)),
          ],
          onChanged: deshabilitado ? null : onDestino,
        ),
        const SizedBox(height: Esp.m),
        TextField(
          controller: motivo,
          enabled: !deshabilitado,
          maxLength: _largoMotivo,
          maxLines: 2,
          minLines: 1,
          onChanged: (_) => onMotivo(),
          decoration: const InputDecoration(
            labelText: 'Motivo *',
            helperText: 'Queda registrado junto al cambio',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

/// El tipo de hoy, una flecha y el tipo elegido.
class _DeA extends StatelessWidget {
  const _DeA({required this.actual, required this.destino});

  final String actual;
  final String? destino;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    Widget pastilla(String texto, {required bool elegido}) => Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
        decoration: BoxDecoration(
          color: elegido ? cs.secondaryContainer : null,
          border: elegido ? null : Border.all(color: cs.outlineVariant),
          borderRadius: BorderRadius.circular(Esquina.pastilla),
        ),
        child: Text(
          texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: Peso.titulo,
            color: elegido ? cs.onSecondaryContainer : cs.onSurfaceVariant,
          ),
        ),
      ),
    );

    return Row(
      children: [
        pastilla(actual, elegido: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.s),
          child: Icon(Icons.arrow_forward, size: 20, color: cs.primary),
        ),
        pastilla(destino ?? 'elija el tipo', elegido: destino != null),
      ],
    );
  }
}

/// Pie con el error (si hay) y las acciones.
class _Pie extends StatelessWidget {
  const _Pie({required this.error, required this.acciones, this.movil = false});

  final Widget? error;
  final Widget acciones;
  final bool movil;

  @override
  Widget build(BuildContext context) {
    final e = error;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Esp.l,
        Esp.s,
        Esp.l,
        movil ? Esp.s : Esp.m,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (e != null) e, acciones],
      ),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.guardando,
    required this.puede,
    required this.onCancelar,
    required this.onConfirmar,
  });

  final bool guardando;
  final bool puede;
  final VoidCallback onCancelar;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: guardando ? null : onCancelar,
          child: const Text('Cancelar'),
        ),
        const SizedBox(width: Esp.s),
        BotonAccion(
          etiqueta: 'Mover',
          etiquetaOcupado: 'Moviendo…',
          icono: Icons.swap_horiz,
          ocupado: guardando,
          onPressed: puede ? onConfirmar : null,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Candado
// ---------------------------------------------------------------------------

/// La revision del candado: primero el veredicto y el costo; abajo, una fila
/// por lista. En movil las listas van plegadas y se abren solas si alguna falla.
class _RevisionCandado extends StatelessWidget {
  const _RevisionCandado({
    required this.candado,
    required this.activo,
    required this.compacto,
    required this.onReintentar,
  });

  final AsyncValue<List<CandadoListaEntity>> candado;

  /// El gramaje tiene la bandera candado: si es falsa la revision solo informa.
  final bool activo;
  final bool compacto;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Candado de utilidad', style: context.tituloSeccion()),
        Text(
          'Revisa que mover esto no deje artículos vendiéndose por debajo de lo '
          'que cuestan. Se compara el costo real con el precio más barato que '
          'tiene cada lista de precios.',
          style: context.apagado(),
        ),
        const SizedBox(height: Esp.s),
        switch (candado) {
          AsyncLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: Esp.m),
            child: LinearProgressIndicator(),
          ),
          AsyncError(:final error) => NotaDelDato(
            tono: TonoNota.aviso,
            texto:
                'No se pudo revisar el candado: ${textoParaUsuario(error)}. '
                'Si confirma, el sistema lo vuelve a revisar al mover.',
            accion: TextButton(
              onPressed: onReintentar,
              child: const Text('Reintentar'),
            ),
          ),
          AsyncData(:final value) when value.isEmpty => const NotaDelDato(
            texto:
                'Ninguna lista activa tiene precio para este gramaje: no hay '
                'nada que comparar.',
          ),
          AsyncData(:final value) => _Resultado(
            listas: value,
            activo: activo,
            compacto: compacto,
          ),
          _ => const SizedBox.shrink(),
        },
      ],
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.listas,
    required this.activo,
    required this.compacto,
  });

  final List<CandadoListaEntity> listas;
  final bool activo;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final fallan = listas.where((c) => !c.ok).length;
    final conCosto = listas.where((l) => !l.sinCosto).toList();

    final tabla = _TablaListas(listas: listas);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // El veredicto va primero: es lo que el usuario necesita saber.
        if (fallan > 0)
          NotaDelDato(
            tono: activo ? TonoNota.error : TonoNota.aviso,
            texto:
                activo
                    ? 'El candado está activo y falla en $fallan de '
                        '${listas.length} listas: no se puede mover. Suba esos '
                        'precios o desactive el candado de este gramaje.'
                    : 'Falla en $fallan de ${listas.length} listas. El '
                        'candado de este gramaje está desactivado: solo '
                        'informa.',
          )
        else if (conCosto.isNotEmpty)
          NotaDelDato(
            tono: TonoNota.exito,
            texto: 'Las ${listas.length} listas pasan el candado.',
          )
        else
          const NotaDelDato(
            texto:
                'SAP no tiene costo para este gramaje (sin stock): no hay '
                'nada que comparar.',
          ),
        if (conCosto.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Esp.s),
            child: Text(
              'Costo de estos artículos: '
              '${fmtMonto.format(conCosto.first.costoTon ?? 0)} por tonelada '
              '(SAP). Con IVA/IT: '
              '${fmtMonto.format(conCosto.first.costoConIvaIt ?? 0)}.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
            ),
          ),
        const SizedBox(height: Esp.s),
        if (compacto)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              dense: true,
              // Si alguna falla, se ve de entrada cual.
              initiallyExpanded: fallan > 0,
              title: Text(
                'Ver las ${listas.length} listas',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
              ),
              children: [tabla],
            ),
          )
        else
          tabla,
      ],
    );
  }
}

/// Las listas de precio en una tabla corta: lista, precio mas bajo y margen.
class _TablaListas extends StatelessWidget {
  const _TablaListas({required this.listas});

  final List<CandadoListaEntity> listas;

  @override
  Widget build(BuildContext context) {
    final familias = listas.fold<int>(
      0,
      (m, l) => l.familias > m ? l.familias : m,
    );
    final encabezado = context.apagado()?.copyWith(fontWeight: Peso.titulo);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(flex: 5, child: Text('Lista', style: encabezado)),
            Expanded(
              flex: 4,
              child: Text(
                'Precio más bajo',
                textAlign: TextAlign.end,
                style: encabezado,
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Margen',
                textAlign: TextAlign.end,
                style: encabezado,
              ),
            ),
            const SizedBox(width: 28),
          ],
        ),
        for (final l in listas) _FilaLista(lista: l),
        Padding(
          padding: const EdgeInsets.only(top: Esp.xs),
          child: Text(
            'Precio más bajo: el menor precio de esa lista entre las $familias '
            '${familias == 1 ? 'familia que tiene' : 'familias que tienen'} '
            'este gramaje; debajo, la familia que lo cobra. Margen: ese precio '
            'menos el costo con IVA/IT; en rojo, se vendería perdiendo plata.',
            style: context.apagado(),
          ),
        ),
      ],
    );
  }
}

class _FilaLista extends StatelessWidget {
  const _FilaLista({required this.lista});

  final CandadoListaEntity lista;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final (icono, color, estado) =
        lista.sinCosto
            ? (Icons.remove_circle_outline, cs.outline, 'Sin costo en SAP')
            : lista.ok
            ? (
              Icons.check_circle_rounded,
              tonosDeMatiz(matizVerde, cs).icono,
              'Pasa',
            )
            : (Icons.cancel_rounded, cs.error, 'Falla');

    final margen = lista.holgura;
    final textoMargen =
        margen == null
            ? 'sin costo'
            : '${margen >= 0 ? '+' : '−'}${fmtMonto.format(margen.abs())}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              'Lista ${lista.vpp} · ${lista.nombrePrecio}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: Peso.titulo),
            ),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  fmtMonto.format(lista.precioMasBajo),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (lista.familiaMasBarata != null)
                  Text(
                    'Familia ${lista.familiaMasBarata}',
                    style: context.apagado(),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              textoMargen,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: margen == null ? cs.outline : color,
                fontWeight: Peso.titulo,
              ),
            ),
          ),
          const SizedBox(width: Esp.xs),
          Semantics(label: estado, child: Icon(icono, size: 20, color: color)),
        ],
      ),
    );
  }
}
