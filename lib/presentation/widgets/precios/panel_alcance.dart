/// La barra de herramientas del paso de familias: buscador y alcance (grupo,
/// tipo, proveedores y gramajes) en una sola superficie, con el conteo de lo
/// que queda.
///
/// Escritorio: buscador y filtros en una fila, y debajo las vistas y el
/// resumen. Telefono: el buscador y un solo boton "Filtros (n)" que abre una
/// hoja inferior (los criterios se aplican al tocar «Aplicar»). La logica del
/// filtrado vive en `core/utils/alcance_familias.dart`.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/alcance_familias.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Los tipos que ofrece el filtro para un grupo (null = todos los grupos).
typedef TiposPara = List<String> Function(String? grupo);

/// Una de las vistas de la lista ("Todas", "En la propuesta", "Sin cargar").
/// La primera de la lista es la que no filtra.
typedef OpcionVista = ({String etiqueta, bool elegida, VoidCallback onElegir});

/// «Solo las del escenario (N)»: el interruptor que reduce la lista a las
/// familias que toca un escenario de tipos. [nota] es la linea que explica que
/// se esta viendo (o por que se apago solo). Null cuando la propuesta no sale de
/// un escenario.
typedef ChipEscenario =
    ({String etiqueta, bool activo, ValueChanged<bool> onCambio, String? nota});

Widget _chipEscenario(ChipEscenario e) => FilterChip(
  avatar: const Icon(Icons.layers_outlined, size: 16),
  label: Text(e.etiqueta),
  selected: e.activo,
  showCheckmark: false,
  visualDensity: VisualDensity.compact,
  onSelected: e.onCambio,
);

/// Cuantos criterios hay puestos: uno por filtro del alcance (el gramaje cuenta
/// uno aunque tenga desde y hasta) y uno si la vista no es la primera.
int criteriosDelAlcance(FiltroAlcance f, List<OpcionVista> vistas) =>
    [
      f.grupo != null,
      f.tipo != null,
      f.proveedores.isNotEmpty,
      f.tieneGramaje,
      f.soloCompletas,
    ].where((c) => c).length +
    (vistas.indexWhere((v) => v.elegida) > 0 ? 1 : 0);

class PanelAlcance extends StatelessWidget {
  const PanelAlcance({
    super.key,
    required this.compacto,
    required this.filtro,
    required this.onCambio,
    required this.grupos,
    required this.proveedores,
    required this.tiposPara,
    required this.resultado,
    required this.busqueda,
    required this.onBusqueda,
    this.pistaBusqueda = 'Buscar...',
    this.vistas = const <OpcionVista>[],
    this.aviso,
    this.escenario,
  });

  /// Solo si la propuesta sale de un escenario de tipos.
  final ChipEscenario? escenario;

  /// Algo que el usuario debe saber del filtro (por ejemplo, un dato que no
  /// se pudo leer).
  final String? aviso;

  /// Viene del ancho del cajon, no de `MediaQuery`.
  final bool compacto;
  final FiltroAlcance filtro;
  final ValueChanged<FiltroAlcance> onCambio;
  final List<String> grupos;
  final List<String> proveedores;
  final TiposPara tiposPara;

  /// Null mientras faltan los articulos para saber el alcance.
  final ResultadoAlcance? resultado;

  /// El texto del buscador y su pista.
  final String busqueda;
  final ValueChanged<String> onBusqueda;
  final String pistaBusqueda;

  /// Vacia mientras la propuesta no existe: sin ella todas estan sin cargar y
  /// los chips no separarian nada.
  final List<OpcionVista> vistas;

  Future<void> _abrirHoja(BuildContext context) async {
    final nuevo = await showModalBottomSheet<FiltroAlcance>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder:
          (_) => _HojaAlcance(
            inicial: filtro,
            grupos: grupos,
            proveedores: proveedores,
            tiposPara: tiposPara,
            vistas: vistas,
          ),
    );
    if (nuevo != null) onCambio(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = resultado;
    final notas = <Widget>[
      if (escenario?.nota != null)
        NotaDelDato(tono: TonoNota.info, texto: escenario!.nota!),
      if (aviso != null) NotaDelDato(tono: TonoNota.aviso, texto: aviso!),
      if (r != null && r.cantidadParciales > 0)
        NotaDelDato(
          tono: TonoNota.aviso,
          texto:
              '${r.cantidadParciales == 1 ? '1 familia queda' : '${r.cantidadParciales} familias quedan'} '
              'a medias: el precio es por familia, así que cambiarla también '
              'cambia sus artículos que quedan fuera del alcance.',
        ),
    ];

    final buscador = _Buscador(
      texto: busqueda,
      pista: pistaBusqueda,
      alCambiar: onBusqueda,
    );

    if (compacto) {
      final n = criteriosDelAlcance(filtro, vistas);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: buscador),
              const SizedBox(width: Esp.s),
              FilledButton.tonalIcon(
                onPressed: () => _abrirHoja(context),
                icon: const Icon(Icons.tune, size: 18),
                label: Text(n == 0 ? 'Filtros' : 'Filtros ($n)'),
              ),
            ],
          ),
          if (escenario != null) ...[
            const SizedBox(height: Esp.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: _chipEscenario(escenario!),
            ),
          ],
          const SizedBox(height: Esp.xs),
          Row(
            children: [
              Expanded(child: _Contador(resultado: r)),
              if (filtro.activo)
                TextButton.icon(
                  onPressed: () => onCambio(const FiltroAlcance()),
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Limpiar'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          if (filtro.activo)
            Text(
              resumenAlcance(filtro),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.apagado(),
            ),
          ...notas,
        ],
      );
    }

    final controles = ControlesAlcance(
      compacto: false,
      filtro: filtro,
      onCambio: onCambio,
      grupos: grupos,
      proveedores: proveedores,
      tiposPara: tiposPara,
    );

    // Material y no un Container con color: los chips de abajo pintan su
    // tinta en el Material mas cercano.
    return Material(
      color: cs.surfaceContainerLow,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder:
                  (context, caja) =>
                      caja.maxWidth >= 1000
                          ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: buscador),
                              const SizedBox(width: Esp.m),
                              controles,
                            ],
                          )
                          : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              buscador,
                              const SizedBox(height: Esp.s),
                              controles,
                            ],
                          ),
            ),
            const SizedBox(height: Esp.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: Esp.s,
                    runSpacing: Esp.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (escenario != null) _chipEscenario(escenario!),
                      for (final v in vistas)
                        ChoiceChip(
                          label: Text(v.etiqueta),
                          selected: v.elegida,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => v.onElegir(),
                        ),
                      Tooltip(
                        message:
                            'Deja aparte las familias que quedan a medias: el '
                            'precio es por familia',
                        child: FilterChip(
                          label: const Text('Solo familias completas'),
                          selected: filtro.soloCompletas,
                          visualDensity: VisualDensity.compact,
                          onSelected:
                              (v) =>
                                  onCambio(filtro.copyWith(soloCompletas: v)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Esp.m),
                _Contador(resultado: r),
                if (filtro.activo)
                  TextButton.icon(
                    onPressed: () => onCambio(const FiltroAlcance()),
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Limpiar'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
            ...notas,
          ],
        ),
      ),
    );
  }
}

/// El buscador de la barra: el mismo alto que los filtros.
class _Buscador extends StatelessWidget {
  const _Buscador({
    required this.texto,
    required this.pista,
    required this.alCambiar,
  });

  final String texto;
  final String pista;
  final ValueChanged<String> alCambiar;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: texto,
    onChanged: alCambiar,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: pista,
      prefixIcon: const Icon(Icons.search, size: 20),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Esp.m,
        vertical: _vertical,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
    ),
  );
}

/// Relleno vertical comun de los campos de la barra: los pone a la misma altura.
const double _vertical = 11;

/// «11 familias · 88 artículos» y, si las hay, la etiqueta de parciales.
class _Contador extends StatelessWidget {
  const _Contador({required this.resultado});

  final ResultadoAlcance? resultado;

  @override
  Widget build(BuildContext context) {
    final r = resultado;
    if (r == null) {
      return Text('Calculando el alcance…', style: context.apagado());
    }
    final fuerte = context.numero(fuerte: true);
    return Wrap(
      spacing: Esp.s,
      runSpacing: Esp.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${r.familias.length}', style: fuerte),
              TextSpan(text: r.familias.length == 1 ? ' familia' : ' familias'),
              const TextSpan(text: ' · '),
              TextSpan(text: '${r.articulos}', style: fuerte),
              TextSpan(text: r.articulos == 1 ? ' artículo' : ' artículos'),
            ],
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (r.cantidadParciales > 0)
          Etiqueta(
            texto:
                r.cantidadParciales == 1
                    ? '1 parcial'
                    : '${r.cantidadParciales} parciales',
            tono: TonoEtiqueta.aviso,
          ),
      ],
    );
  }
}

/// «Parcial 4/7» para la fila de una familia con artículos dentro y fuera.
class EtiquetaParcial extends StatelessWidget {
  const EtiquetaParcial({super.key, required this.dentro, required this.total});

  final int dentro;
  final int total;

  @override
  Widget build(BuildContext context) => Tooltip(
    message:
        '$dentro de $total artículos de la familia entran en el alcance. El '
        'precio es por familia: cambia también los otros ${total - dentro}.',
    child: Etiqueta(texto: 'Parcial $dentro/$total', tono: TonoEtiqueta.aviso),
  );
}

/// Los filtros puestos, en una linea: para la tarjeta cerrada del telefono.
String resumenAlcance(FiltroAlcance f) {
  String g(double v) => gramajeATexto(v);
  final gramaje = switch ((f.gramajeDesde, f.gramajeHasta)) {
    (null, null) => null,
    (final d?, final h?) when d == h => '${g(d)} g',
    (final d?, final h?) => '${g(d)}–${g(h)} g',
    (final d?, null) => 'desde ${g(d)} g',
    (null, final h?) => 'hasta ${g(h)} g',
  };
  return [
    if (f.grupo != null) f.grupo!,
    if (f.tipo != null) f.tipo!,
    if (f.proveedores.isNotEmpty)
      f.proveedores.length == 1
          ? f.proveedores.first
          : '${f.proveedores.length} proveedores',
    if (gramaje != null) gramaje,
    if (f.soloCompletas) 'solo completas',
  ].join(' · ');
}

// Los controles

/// Los seis controles del alcance. Se usa en linea (escritorio) y dentro de la
/// hoja (telefono): cada cambio sale por [onCambio] ya sin un tipo que el grupo
/// elegido no ofrece.
class ControlesAlcance extends StatefulWidget {
  const ControlesAlcance({
    super.key,
    required this.compacto,
    required this.filtro,
    required this.onCambio,
    required this.grupos,
    required this.proveedores,
    required this.tiposPara,
  });

  final bool compacto;
  final FiltroAlcance filtro;
  final ValueChanged<FiltroAlcance> onCambio;
  final List<String> grupos;
  final List<String> proveedores;
  final TiposPara tiposPara;

  @override
  State<ControlesAlcance> createState() => _ControlesAlcanceState();
}

class _ControlesAlcanceState extends State<ControlesAlcance> {
  late final TextEditingController _desde = TextEditingController(
    text: _texto(widget.filtro.gramajeDesde),
  );
  late final TextEditingController _hasta = TextEditingController(
    text: _texto(widget.filtro.gramajeHasta),
  );

  static String _texto(double? v) => v == null ? '' : gramajeATexto(v);

  static double? _numero(String t) {
    final limpio = t.trim().replaceAll(',', '.');
    return limpio.isEmpty ? null : double.tryParse(limpio);
  }

  @override
  void didUpdateWidget(ControlesAlcance old) {
    super.didUpdateWidget(old);
    // Un cambio de afuera (Limpiar) no pasa por los campos: se refleja aqui sin
    // pisar lo que se esta escribiendo ("9," sigue siendo 9).
    if (_numero(_desde.text) != widget.filtro.gramajeDesde) {
      _desde.text = _texto(widget.filtro.gramajeDesde);
    }
    if (_numero(_hasta.text) != widget.filtro.gramajeHasta) {
      _hasta.text = _texto(widget.filtro.gramajeHasta);
    }
  }

  @override
  void dispose() {
    _desde.dispose();
    _hasta.dispose();
    super.dispose();
  }

  void _emitir(FiltroAlcance f) {
    final validos = widget.tiposPara(f.grupo);
    widget.onCambio(
      f.tipo != null && !validos.contains(f.tipo)
          ? f.copyWith(limpiarTipo: true)
          : f,
    );
  }

  Widget _combo({
    required String etiqueta,
    required String? valor,
    required List<String> opciones,
    required ValueChanged<String?> onChanged,
    required double? ancho,
  }) {
    final campo = DropdownButtonFormField<String?>(
      value: opciones.contains(valor) ? valor : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: etiqueta,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: ancho == null ? null : _relleno,
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
        for (final o in ordenadosPor(opciones, (o) => o))
          DropdownMenuItem<String?>(
            value: o,
            child: Text(o, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
    return ancho == null ? campo : SizedBox(width: ancho, child: campo);
  }

  Widget _campoGramaje(
    TextEditingController c,
    String etiqueta,
    ValueChanged<double?> alCambiar, {
    String? error,
  }) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    onChanged: (t) => alCambiar(_numero(t)),
    decoration: InputDecoration(
      labelText: etiqueta,
      suffixText: 'g',
      errorText: error,
      border: const OutlineInputBorder(),
      isDense: true,
    ),
  );

  bool _foco = false;

  /// Escritorio: «Gramaje (g)» es un solo control con dos campos, desde y
  /// hasta, y la etiqueta entera arriba.
  Widget _gramajeEnBarra(FiltroAlcance f, {required bool invertido}) {
    Widget campo(
      TextEditingController c,
      String pista,
      ValueChanged<double?> alCambiar,
    ) => Expanded(
      child: TextField(
        controller: c,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        onChanged: (t) => alCambiar(_numero(t)),
        style: context.numero(),
        decoration: InputDecoration(
          hintText: pista,
          isCollapsed: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );

    return SizedBox(
      width: 180,
      child: Focus(
        onFocusChange: (v) => setState(() => _foco = v),
        child: InputDecorator(
          isFocused: _foco,
          decoration: InputDecoration(
            labelText: 'Gramaje (g)',
            border: const OutlineInputBorder(),
            isDense: true,
            contentPadding: _relleno,
            errorText: invertido ? 'El desde pasa del hasta' : null,
          ),
          child: SizedBox(
            height: 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                campo(
                  _desde,
                  'Desde',
                  (v) => _emitir(
                    v == null
                        ? f.copyWith(limpiarGramajeDesde: true)
                        : f.copyWith(gramajeDesde: v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
                  child: Text('–', style: context.apagado()),
                ),
                campo(
                  _hasta,
                  'Hasta',
                  (v) => _emitir(
                    v == null
                        ? f.copyWith(limpiarGramajeHasta: true)
                        : f.copyWith(gramajeHasta: v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filtro;
    final compacto = widget.compacto;
    final d = f.gramajeDesde;
    final h = f.gramajeHasta;
    final invertido = d != null && h != null && d > h;

    final grupo = _combo(
      etiqueta: 'Grupo de familia SAP',
      valor: f.grupo,
      opciones: widget.grupos,
      ancho: compacto ? null : 180,
      onChanged:
          (g) => _emitir(
            g == null ? f.copyWith(limpiarGrupo: true) : f.copyWith(grupo: g),
          ),
    );
    final tipo = _combo(
      etiqueta: 'Tipo',
      valor: f.tipo,
      opciones: widget.tiposPara(f.grupo),
      ancho: compacto ? null : 130,
      onChanged:
          (t) => _emitir(
            t == null ? f.copyWith(limpiarTipo: true) : f.copyWith(tipo: t),
          ),
    );
    final proveedor = _SelectorProveedores(
      opciones: widget.proveedores,
      elegidos: f.proveedores,
      ancho: compacto ? null : 180,
      onCambio: (p) => _emitir(f.copyWith(proveedores: p)),
    );
    final desde = _campoGramaje(
      _desde,
      'Gramaje desde',
      (v) => _emitir(
        v == null
            ? f.copyWith(limpiarGramajeDesde: true)
            : f.copyWith(gramajeDesde: v),
      ),
    );
    final hasta = _campoGramaje(
      _hasta,
      'hasta',
      (v) => _emitir(
        v == null
            ? f.copyWith(limpiarGramajeHasta: true)
            : f.copyWith(gramajeHasta: v),
      ),
      error: invertido ? 'Menor que el desde' : null,
    );
    final completas = SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      value: f.soloCompletas,
      onChanged: (v) => _emitir(f.copyWith(soloCompletas: v)),
      title: const Text('Solo familias completas dentro del alcance'),
      subtitle: const Text('Deja aparte las que quedan a medias'),
    );

    if (compacto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          grupo,
          const SizedBox(height: Esp.m),
          tipo,
          const SizedBox(height: Esp.m),
          proveedor,
          const SizedBox(height: Esp.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: desde),
              const SizedBox(width: Esp.s),
              Expanded(child: hasta),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs),
            child: Text(
              'Para un gramaje exacto, escriba el mismo valor en los dos.',
              style: context.apagado(),
            ),
          ),
          const SizedBox(height: Esp.s),
          completas,
        ],
      );
    }

    // El «solo completas» lo pone la barra, junto a las vistas.
    return Wrap(
      spacing: Esp.s,
      runSpacing: Esp.s,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        grupo,
        tipo,
        proveedor,
        _gramajeEnBarra(f, invertido: invertido),
      ],
    );
  }
}

/// Relleno de los campos de la barra de escritorio.
const EdgeInsets _relleno = EdgeInsets.symmetric(
  horizontal: Esp.m,
  vertical: _vertical,
);

/// Multiseleccion de proveedores: un campo que dice cuantos hay elegidos y abre
/// un cuadro con buscador y casillas.
class _SelectorProveedores extends StatelessWidget {
  const _SelectorProveedores({
    required this.opciones,
    required this.elegidos,
    required this.onCambio,
    this.ancho,
  });

  final List<String> opciones;
  final Set<String> elegidos;
  final ValueChanged<Set<String>> onCambio;
  final double? ancho;

  Future<void> _abrir(BuildContext context) async {
    final nuevo = await showDialog<Set<String>>(
      context: context,
      builder:
          (_) => _DialogoProveedores(opciones: opciones, elegidos: elegidos),
    );
    if (nuevo != null) onCambio(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    final texto = switch (elegidos.length) {
      0 => 'Todos',
      1 => elegidos.first,
      final n => '$n proveedores',
    };
    final campo = InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: opciones.isEmpty ? null : () => _abrir(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Marca o proveedor',
          border: const OutlineInputBorder(),
          isDense: true,
          contentPadding: ancho == null ? null : _relleno,
          enabled: opciones.isNotEmpty,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
    return ancho == null ? campo : SizedBox(width: ancho, child: campo);
  }
}

class _DialogoProveedores extends StatefulWidget {
  const _DialogoProveedores({required this.opciones, required this.elegidos});

  final List<String> opciones;
  final Set<String> elegidos;

  @override
  State<_DialogoProveedores> createState() => _DialogoProveedoresState();
}

class _DialogoProveedoresState extends State<_DialogoProveedores> {
  late final Set<String> _marcados = {...widget.elegidos};
  late final List<String> _ordenadas = ordenadosPor(widget.opciones, (o) => o);
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final pantalla = MediaQuery.sizeOf(context);
    final visibles = [
      for (final o in _ordenadas)
        if (o.toLowerCase().contains(_busqueda.trim().toLowerCase())) o,
    ];

    return AlertDialog(
      title: const Text('Marca o proveedor'),
      // Medidas fijas: una lista adentro del AlertDialog no tiene tamaño propio.
      content: SizedBox(
        width: math.min(360, pantalla.width - 112),
        height: math.min(420, pantalla.height * 0.55),
        child: Column(
          children: [
            TextField(
              onChanged: (t) => setState(() => _busqueda = t),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 20),
                hintText: 'Buscar',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: Esp.s),
            Expanded(
              child:
                  visibles.isEmpty
                      ? const Center(child: Text('Ninguno coincide'))
                      : ListView(
                        children: [
                          for (final o in visibles)
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: _marcados.contains(o),
                              title: Text(o),
                              onChanged:
                                  (v) => setState(
                                    () =>
                                        v == true
                                            ? _marcados.add(o)
                                            : _marcados.remove(o),
                                  ),
                            ),
                        ],
                      ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _marcados.isEmpty ? null : () => setState(_marcados.clear),
          child: const Text('Ninguno'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _marcados),
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}

/// La hoja inferior del telefono: edita una copia y la devuelve al aplicar.
class _HojaAlcance extends StatefulWidget {
  const _HojaAlcance({
    required this.inicial,
    required this.grupos,
    required this.proveedores,
    required this.tiposPara,
    required this.vistas,
  });

  final FiltroAlcance inicial;
  final List<String> grupos;
  final List<String> proveedores;
  final TiposPara tiposPara;
  final List<OpcionVista> vistas;

  @override
  State<_HojaAlcance> createState() => _HojaAlcanceState();
}

class _HojaAlcanceState extends State<_HojaAlcance> {
  late FiltroAlcance _borrador = widget.inicial;
  late int _vista = widget.vistas.indexWhere((v) => v.elegida);

  @override
  Widget build(BuildContext context) => Padding(
    // Sube con el teclado: los dos campos de gramaje son numericos.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, Esp.s),
          child: Text('Filtros', style: context.tituloSeccion()),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Esp.l, Esp.xs, Esp.l, Esp.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Las vistas se aplican al tocarlas: no son parte del alcance.
                if (widget.vistas.isNotEmpty) ...[
                  Text('Mostrar', style: context.apagado()),
                  const SizedBox(height: Esp.xs),
                  Wrap(
                    spacing: Esp.s,
                    runSpacing: Esp.xs,
                    children: [
                      for (final (i, v) in widget.vistas.indexed)
                        ChoiceChip(
                          label: Text(v.etiqueta),
                          selected: _vista == i,
                          showCheckmark: false,
                          onSelected: (_) {
                            setState(() => _vista = i);
                            v.onElegir();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: Esp.l),
                ],
                ControlesAlcance(
                  compacto: true,
                  filtro: _borrador,
                  onCambio: (f) => setState(() => _borrador = f),
                  grupos: widget.grupos,
                  proveedores: widget.proveedores,
                  tiposPara: widget.tiposPara,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Row(
            children: [
              TextButton(
                onPressed:
                    _borrador.activo
                        ? () =>
                            setState(() => _borrador = const FiltroAlcance())
                        : null,
                child: const Text('Limpiar'),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: Esp.s),
              FilledButton(
                onPressed: () => Navigator.pop(context, _borrador),
                child: const Text('Aplicar'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
