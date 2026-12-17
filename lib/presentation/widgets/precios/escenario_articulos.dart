/// Bloque "Reporte de articulos" del escenario: el reporte "Precios por tonelada
/// de todos los articulos" con el tipo real y el del escenario y el costo
/// promedio de cada uno. Llegan ~1100 filas: aqui se filtra y se pagina.
///
/// Escritorio (cajon de 1000 px o mas): tabla con filtros a la vista; si las
/// columnas no entran se desplaza en horizontal. Telefono y tableta: tarjetas
/// (una columna o dos), filtros plegados y sin desplazamiento horizontal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/escenario_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/escenario_filtros.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Desde este ancho del cajon el reporte se dibuja como tabla.
const double _anchoParaTabla = 1000;

/// Desde este ancho las tarjetas van en dos columnas.
const double _anchoDosColumnas = 600;

const int _porPaginaChico = 8;
const int _porPagina = 20;

class PanelEscenarioArticulos extends ConsumerStatefulWidget {
  const PanelEscenarioArticulos({
    super.key,
    required this.articulos,
    required this.colores,
    required this.aire,
  });

  final List<EscenarioArticuloEntity> articulos;
  final ColoresDeTipo colores;
  final Aire aire;

  @override
  ConsumerState<PanelEscenarioArticulos> createState() =>
      _PanelEscenarioArticulosState();
}

class _PanelEscenarioArticulosState
    extends ConsumerState<PanelEscenarioArticulos> {
  // El grupo y el buscador viven en providers: el boton "Exportar PDF" de la
  // cabecera del bloque los imprime como filtros.
  late final _buscador = TextEditingController(
    text: ref.read(escenarioFiltroBusquedaProvider),
  );

  /// Vacio: todos los grupos.
  String _grupo = '';
  bool _soloDisponible = false;
  bool _verPrecios = false;
  int _pagina = 0;

  // Si el desplegable de filtros (telefono) esta abierto. Se guarda aqui y no
  // con una PageStorageKey: el TextField de adentro tiene su propio Scrollable
  // y se toparia con el bool del ExpansionTile ("Algo salio mal").
  bool _filtrosAbiertos = false;

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  List<String> get _grupos => ordenadosPor({
    for (final a in widget.articulos)
      if (a.grpFam.isNotEmpty) a.grpFam,
  }, (g) => g);

  List<EscenarioArticuloEntity> _filtrados() => filtrarArticulosEscenario(
    widget.articulos,
    grupo: _grupo,
    busqueda: _buscador.text,
    soloDisponible: _soloDisponible,
  );

  void _guardarBusqueda() =>
      ref.read(escenarioFiltroBusquedaProvider.notifier).state = _buscador.text;

  /// Un filtro cambio: se vuelve a la primera pagina.
  void _cambiar(VoidCallback f) => setState(() {
    f();
    _pagina = 0;
  });

  @override
  Widget build(BuildContext context) {
    _grupo = ref.watch(escenarioFiltroGrupoProvider);
    ref.watch(escenarioFiltroBusquedaProvider);
    final filtrados = _filtrados();
    final porPagina = widget.aire.esChico ? _porPaginaChico : _porPagina;
    final totalPaginas =
        filtrados.isEmpty ? 1 : ((filtrados.length - 1) ~/ porPagina) + 1;
    // La pagina se acota al dibujar: una actualizacion de los datos puede
    // dejar menos filas que la pagina guardada.
    final pagina = _pagina.clamp(0, totalPaginas - 1);
    final desde = pagina * porPagina;
    final hasta =
        desde + porPagina < filtrados.length
            ? desde + porPagina
            : filtrados.length;
    final visibles = filtrados.sublist(desde, hasta);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _filtros(total: widget.articulos.length, filtradas: filtrados.length),
        const SizedBox(height: Esp.m),
        if (filtrados.isEmpty)
          const SizedBox(
            height: 200,
            child: MensajeVacio(
              icono: Icons.search_off_outlined,
              titulo: 'Ningún artículo coincide',
              detalle: 'Pruebe con otro texto o quite algún filtro.',
            ),
          )
        else ...[
          LayoutBuilder(
            builder:
                (context, caja) =>
                    caja.maxWidth >= _anchoParaTabla
                        ? _Tabla(
                          filas: visibles,
                          colores: widget.colores,
                          conPrecios: _verPrecios,
                          ancho: caja.maxWidth,
                        )
                        : _Tarjetas(
                          filas: visibles,
                          colores: widget.colores,
                          ancho: caja.maxWidth,
                        ),
          ),
          if (totalPaginas > 1)
            PaginadorEscenario(
              pagina: pagina,
              totalPaginas: totalPaginas,
              desde: desde + 1,
              hasta: hasta,
              total: filtrados.length,
              onCambiar: (p) => setState(() => _pagina = p),
            ),
        ],
      ],
    );
  }

  Widget _filtros({required int total, required int filtradas}) {
    final cs = context.cs;
    final esChico = widget.aire.esChico;

    final buscador = TextField(
      controller: _buscador,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        hintText: 'Buscar por código, artículo, familia o tipo',
        border: const OutlineInputBorder(),
        suffixIcon:
            _buscador.text.isEmpty
                ? null
                : IconButton(
                  tooltip: 'Limpiar',
                  icon: const Icon(Icons.close),
                  onPressed:
                      () => _cambiar(() {
                        _buscador.clear();
                        _guardarBusqueda();
                      }),
                ),
      ),
      onChanged: (_) => _cambiar(_guardarBusqueda),
    );

    final grupos = _grupos;
    final grupo = InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Grupo',
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: Esp.m, vertical: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _grupo.isEmpty || grupos.contains(_grupo) ? _grupo : '',
          onChanged:
              (v) => _cambiar(
                () =>
                    ref.read(escenarioFiltroGrupoProvider.notifier).state =
                        v ?? '',
              ),
          items: [
            const DropdownMenuItem(value: '', child: Text('Todos los grupos')),
            for (final g in grupos)
              DropdownMenuItem(
                value: g,
                child: Text(g, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );

    final disponible = FilterChip(
      label: const Text('Solo con disponible'),
      selected: _soloDisponible,
      onSelected: (v) => _cambiar(() => _soloDisponible = v),
    );
    final precios = FilterChip(
      label: const Text('Ver precios por lista'),
      selected: _verPrecios,
      onSelected: (v) => setState(() => _verPrecios = v),
    );

    final resumen = Text(
      filtradas == total
          ? textoArticulos(total)
          : '${fmtEnteroEsc(filtradas)} de ${textoArticulos(total)}',
      style: context.apagado(),
    );

    if (esChico) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: cs.outlineVariant),
          borderRadius: BorderRadius.circular(Esquina.media),
        ),
        child: ExpansionTile(
          key: const ValueKey('filtros-articulos'),
          initiallyExpanded: _filtrosAbiertos,
          onExpansionChanged: (abierto) => _filtrosAbiertos = abierto,
          // Sin las lineas del ExpansionTile: ya hay un borde afuera.
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.m),
          leading: const Icon(Icons.filter_list),
          title: const Text('Filtros'),
          subtitle: resumen,
          children: [
            buscador,
            const SizedBox(height: Esp.m),
            grupo,
            const SizedBox(height: Esp.s),
            Align(alignment: Alignment.centerLeft, child: disponible),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: buscador),
            const SizedBox(width: Esp.m),
            Expanded(flex: 2, child: grupo),
          ],
        ),
        const SizedBox(height: Esp.s),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: Esp.s,
                runSpacing: Esp.xs,
                children: [disponible, precios],
              ),
            ),
            resumen,
          ],
        ),
      ],
    );
  }
}

// Escritorio

class _Tabla extends StatefulWidget {
  const _Tabla({
    required this.filas,
    required this.colores,
    required this.conPrecios,
    required this.ancho,
  });

  final List<EscenarioArticuloEntity> filas;
  final ColoresDeTipo colores;
  final bool conPrecios;
  final double ancho;

  @override
  State<_Tabla> createState() => _TablaState();
}

class _TablaState extends State<_Tabla> {
  /// Ancho minimo de la columna del articulo antes de desplazar.
  static const double _minArticulo = 170;

  final _desplazamiento = ScrollController();

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  List<EscenarioArticuloEntity> get filas => widget.filas;
  ColoresDeTipo get colores => widget.colores;
  bool get conPrecios => widget.conPrecios;
  double get ancho => widget.ancho;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final anchos = <double?>[
      120, // grupo y familia
      90, // codigo
      null, // articulo
      88, // tipo real
      96, // tipo escenario
      76, // costo TM
      96, // costo promedio SAP
      92, // costo escenario
      104, // diferencia
      60, // UTM
      96, // disponible (3 empresas)
      76, // disponible por tonelada
      if (conPrecios) ...List.filled(12, 78.0),
    ];
    final fijo = anchos.whereType<double>().fold<double>(0, (s, a) => s + a);
    final minimo = fijo + _minArticulo;
    final tabla = Table(
      columnWidths: {
        for (final (i, a) in anchos.indexed)
          i: a == null ? const FlexColumnWidth() : FixedColumnWidth(a),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: _borde(cs),
          children: [
            const TituloColumna('Grupo / familia'),
            const TituloColumna('Código'),
            const TituloColumna('Artículo'),
            const TituloColumna('Tipo real'),
            const TituloColumna('Tipo escenario'),
            const TituloColumna('Costo TM', derecha: true),
            const TituloColumna('Costo Promedio SAP', derecha: true),
            const TituloColumna('Costo Escenario', derecha: true),
            const TituloColumna('Diferencia', derecha: true),
            const TituloColumna('UTM', derecha: true),
            const TituloColumna('Disponible (3 empresas)', derecha: true),
            const TituloColumna('Disp. / ton', derecha: true),
            if (conPrecios)
              for (var i = 1; i <= 12; i++)
                TituloColumna('Precio $i', derecha: true),
          ],
        ),
        for (final a in filas) _fila(context, a, cs),
      ],
    );

    final ajustada = SizedBox(
      width: ancho < minimo ? minimo : ancho,
      child: tabla,
    );
    if (ancho >= minimo) return ajustada;
    // Las columnas no entran: se desplaza en horizontal (solo escritorio).
    return Scrollbar(
      controller: _desplazamiento,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _desplazamiento,
        scrollDirection: Axis.horizontal,
        child: ajustada,
      ),
    );
  }

  BoxDecoration _borde(ColorScheme cs, {Color? fondo}) => BoxDecoration(
    color: fondo,
    border: Border(
      bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
    ),
  );

  TableRow _fila(
    BuildContext context,
    EscenarioArticuloEntity a,
    ColorScheme cs,
  ) {
    final estiloNum = context.numero();
    Widget derecha(String t, {bool fuerte = false}) =>
        CeldaNumero(t, fuerte: fuerte);
    return TableRow(
      key: ValueKey('art-${a.codArticulo}'),
      decoration: _borde(
        cs,
        fondo:
            a.cambiaDeTipo ? cs.primaryContainer.withValues(alpha: 0.35) : null,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Esp.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                a.grpFam,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: Peso.titulo),
              ),
              Text('Familia ${a.codigoFamilia}', style: context.apagado()),
            ],
          ),
        ),
        Text(a.codArticulo, style: estiloNum),
        Padding(
          padding: const EdgeInsets.only(right: Esp.s),
          child: Text(
            a.datoArt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: PastillaTipo(tipo: a.tipoReal, color: colores.de(a.tipoReal)),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: PastillaTipo(
            tipo: a.tipoEscenario,
            color: colores.de(a.tipoEscenario),
          ),
        ),
        derecha(fmtCostoEsc(a.costoTM)),
        derecha(fmtCostoEsc(a.costoPromedioReal)),
        derecha(fmtCostoEsc(a.costoPromedioEscenario), fuerte: true),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Esp.xs),
          child: DiferenciaCosto(diferencia: a.diferencia),
        ),
        derecha(fmtCantidadEsc(a.utm)),
        derecha(fmtCantidadEsc(a.disponible)),
        derecha(fmtCantidadEsc(a.disponiblePorTonelada)),
        if (conPrecios)
          for (final p in a.precios) derecha(fmtCostoEsc(p)),
      ],
    );
  }
}

// Telefono y tableta

class _Tarjetas extends StatelessWidget {
  const _Tarjetas({
    required this.filas,
    required this.colores,
    required this.ancho,
  });

  final List<EscenarioArticuloEntity> filas;
  final ColoresDeTipo colores;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final dos = ancho >= _anchoDosColumnas;
    final ancha = dos ? (ancho - Esp.s) / 2 : ancho;
    return Wrap(
      spacing: Esp.s,
      runSpacing: Esp.s,
      children: [
        for (final a in filas)
          SizedBox(
            width: ancha,
            child: _TarjetaArticulo(articulo: a, colores: colores),
          ),
      ],
    );
  }
}

class _TarjetaArticulo extends StatelessWidget {
  const _TarjetaArticulo({required this.articulo, required this.colores});

  final EscenarioArticuloEntity articulo;
  final ColoresDeTipo colores;

  @override
  Widget build(BuildContext context) {
    final a = articulo;
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;

    Widget dato(String titulo, String valor, {bool fuerte = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(titulo, style: context.apagado()),
        Text(valor, style: context.numero(fuerte: fuerte)),
      ],
    );

    return Card(
      key: ValueKey('art-${a.codArticulo}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color:
          a.cambiaDeTipo
              ? cs.primaryContainer.withValues(alpha: 0.35)
              : cs.surface,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              a.datoArt,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tt.bodyMedium?.copyWith(fontWeight: Peso.titulo),
            ),
            Text(
              '${a.codArticulo} · ${a.grpFam} · Familia ${a.codigoFamilia}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.apagado(),
            ),
            const SizedBox(height: Esp.s),
            Wrap(
              spacing: Esp.s,
              runSpacing: Esp.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PastillaTipo(tipo: a.tipoReal, color: colores.de(a.tipoReal)),
                if (a.cambiaDeTipo) ...[
                  Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  PastillaTipo(
                    tipo: a.tipoEscenario,
                    color: colores.de(a.tipoEscenario),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Esp.s),
            Wrap(
              spacing: Esp.xl,
              runSpacing: Esp.s,
              children: [
                dato('Costo TM', fmtCostoEsc(a.costoTM)),
                dato('Costo Promedio SAP', fmtCostoEsc(a.costoPromedioReal)),
                dato(
                  'Costo Escenario',
                  fmtCostoEsc(a.costoPromedioEscenario),
                  fuerte: true,
                ),
              ],
            ),
            const SizedBox(height: Esp.s),
            DiferenciaCosto(
              diferencia: a.diferencia,
              alineacion: Alignment.centerLeft,
            ),
            const SizedBox(height: Esp.s),
            Wrap(
              spacing: Esp.xl,
              runSpacing: Esp.s,
              children: [
                dato('UTM', fmtCantidadEsc(a.utm)),
                dato('Disponible (3 empresas)', fmtCantidadEsc(a.disponible)),
                dato('Disp. / ton', fmtCantidadEsc(a.disponiblePorTonelada)),
              ],
            ),
            ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: Esp.s),
              title: Text('Precios por lista', style: tt.bodySmall),
              children: [
                Wrap(
                  spacing: Esp.m,
                  runSpacing: Esp.s,
                  children: [
                    for (final (i, p) in a.precios.indexed)
                      dato('Lista ${i + 1}', fmtCostoEsc(p)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
