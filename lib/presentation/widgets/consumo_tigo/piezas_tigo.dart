/// Piezas visuales propias de Consumo Tigo: la tabla paginada, el árbol del
/// detalle y las etiquetas de estado del módulo.
///
/// **Por qué no `BosqueFlatTable` / `BosqueTreeTable`.** Las comparte el módulo
/// de Precios, y para que Tigo siga el tema (nueve semillas, claro y oscuro),
/// mida el cajón y no la ventana, y use los estados del kit había que cambiarlas
/// por dentro. Aquí se arman sobre `core/ui/` sin tocar lo que usa Precios. Si
/// un tercer módulo las necesita, el lugar es `core/ui/`, no otra copia.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';

// ═══════════════════════════════════════════════════════════════════════════
// TABLA PAGINADA
// ═══════════════════════════════════════════════════════════════════════════

/// Una columna de [TablaTigo].
class ColumnaTigo<T> {
  const ColumnaTigo({
    required this.etiqueta,
    required this.celda,
    this.flex = 1,
    this.ancho,
    this.alineacion = Alignment.centerLeft,
  });

  final String etiqueta;
  final Widget Function(T item) celda;
  final int flex;

  /// Ancho fijo (p. ej. la columna de acciones). Si se da, ignora [flex].
  final double? ancho;
  final Alignment alineacion;
}

/// Listado paginado del backend: tabla con cabecera fija si hay aire, tarjetas
/// si no.
///
/// Decide con el ancho del **cajón** ([Aire] dentro de `LayoutBuilder`), no de
/// la ventana: dentro del dashboard el sidebar se come su parte. Trae los
/// cuatro estados del kit: esqueleto en la primera carga, barra de 2 px en las
/// recargas (la lista se queda quieta), [MensajeError] con Reintentar y el
/// [vacio] que le pase la pantalla.
class TablaTigo<T> extends StatelessWidget {
  const TablaTigo({
    super.key,
    required this.items,
    required this.columnas,
    required this.tarjeta,
    this.cargando = false,
    this.error,
    this.onReintentar,
    this.vacio,
    this.buscador,
    this.pistaBusqueda = 'Buscar...',
    this.onBuscar,
    this.filtros = const [],
    this.pagina,
    this.totalPaginas,
    this.primeraFila,
    this.ultimaFila,
    this.onPagina,
    this.tamanoPagina,
    this.onTamanoPagina,
    this.altoFila = 52,
  });

  final List<T> items;
  final List<ColumnaTigo<T>> columnas;
  final Widget Function(T item) tarjeta;
  final bool cargando;
  final Object? error;
  final VoidCallback? onReintentar;
  final Widget? vacio;

  final TextEditingController? buscador;
  final String pistaBusqueda;
  final ValueChanged<String>? onBuscar;
  final List<Widget> filtros;

  final int? pagina;
  final int? totalPaginas;
  final int? primeraFila;
  final int? ultimaFila;
  final ValueChanged<int>? onPagina;
  final int? tamanoPagina;
  final ValueChanged<int>? onTamanoPagina;

  final double altoFila;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, cajon) {
        final aire = Aire.de(cajon.maxWidth);
        final hayFilas = items.isNotEmpty && error == null;
        return Column(
          children: [
            _barra(context, aire),
            if (cargando && hayFilas)
              const LinearProgressIndicator(minHeight: 2)
            else
              const SizedBox(height: 2),
            Expanded(child: _cuerpo(context, aire)),
            if (hayFilas && pagina != null && onPagina != null)
              PaginadorTigo(
                pagina: pagina!,
                totalPaginas: (totalPaginas ?? 1) < 1 ? 1 : totalPaginas!,
                primeraFila: primeraFila,
                ultimaFila: ultimaFila,
                onPagina: onPagina!,
                tamanoPagina: tamanoPagina,
                onTamanoPagina: onTamanoPagina,
                compacto: aire.esChico,
              ),
          ],
        );
      },
    );
  }

  Widget _barra(BuildContext context, Aire aire) {
    final campo =
        onBuscar == null
            ? null
            : TextField(
              controller: buscador,
              onChanged: onBuscar,
              decoration: InputDecoration(
                hintText: pistaBusqueda,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Esquina.chica),
                ),
              ),
            );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        aire.esChico ? Esp.m : Esp.l,
        Esp.m,
        aire.esChico ? Esp.m : Esp.l,
        Esp.s,
      ),
      child: Wrap(
        spacing: Esp.m,
        runSpacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (campo != null)
            SizedBox(width: aire.esChico ? double.infinity : 320, child: campo),
          ...filtros,
        ],
      ),
    );
  }

  Widget _cuerpo(BuildContext context, Aire aire) {
    if (error != null) {
      return MensajeError(error: error, onReintentar: onReintentar);
    }
    if (items.isEmpty) {
      if (cargando) {
        return EsqueletoLista(altoFila: aire.esChico ? 96 : altoFila);
      }
      return vacio ??
          const MensajeVacio(
            icono: Icons.inbox_outlined,
            titulo: 'No hay registros',
            detalle: 'Prueba con otro filtro.',
          );
    }
    if (aire.esChico) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(Esp.m, Esp.s, Esp.m, Esp.xxl * 2),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: Esp.s),
        itemBuilder: (_, i) => tarjeta(items[i]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.l),
      child: _tabla(context),
    );
  }

  /// Cabecera fija + `ListView.builder` con alto de fila constante: solo se
  /// arman las filas visibles y el ritmo de la planilla no cambia.
  Widget _tabla(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final estiloCabecera = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: Peso.titulo,
    );

    Widget fila(List<Widget> celdas) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m),
      child: Row(
        children: [
          for (var i = 0; i < columnas.length; i++)
            columnas[i].ancho != null
                // Mismo respiro que las columnas flexibles: sin él, el "#"
                // alineado a la derecha quedaba pegado a la columna siguiente.
                ? SizedBox(
                  width: columnas[i].ancho,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
                    child: Align(
                      alignment: columnas[i].alineacion,
                      child: celdas[i],
                    ),
                  ),
                )
                : Expanded(
                  flex: columnas[i].flex,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
                    child: Align(
                      alignment: columnas[i].alineacion,
                      child: celdas[i],
                    ),
                  ),
                ),
        ],
      ),
    );

    return Material(
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 40,
            color: cs.surfaceContainerHigh,
            child: fila([
              for (final c in columnas)
                Text(
                  c.etiqueta,
                  style: estiloCabecera,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ]),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemExtent: altoFila,
              itemBuilder: (context, i) {
                final item = items[i];
                return DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: cs.outlineVariant),
                    ),
                  ),
                  child: DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: fila([for (final c in columnas) c.celda(item)]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Paginación del backend (`totalPaginas` del SP).
class PaginadorTigo extends StatelessWidget {
  const PaginadorTigo({
    super.key,
    required this.pagina,
    required this.totalPaginas,
    required this.onPagina,
    this.primeraFila,
    this.ultimaFila,
    this.tamanoPagina,
    this.onTamanoPagina,
    this.compacto = false,
  });

  final int pagina;
  final int totalPaginas;
  final ValueChanged<int> onPagina;
  final int? primeraFila;
  final int? ultimaFila;
  final int? tamanoPagina;
  final ValueChanged<int>? onTamanoPagina;
  final bool compacto;

  static const _tamanos = [10, 15, 25, 50];

  @override
  Widget build(BuildContext context) {
    final rango =
        (primeraFila != null && ultimaFila != null)
            ? 'Filas $primeraFila–$ultimaFila'
            : null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compacto ? Esp.m : Esp.l,
          vertical: Esp.s,
        ),
        child: Row(
          children: [
            if (rango != null && !compacto)
              Text(rango, style: context.apagado()),
            if (tamanoPagina != null && onTamanoPagina != null) ...[
              if (!compacto) const SizedBox(width: Esp.l),
              DropdownButton<int>(
                value:
                    _tamanos.contains(tamanoPagina)
                        ? tamanoPagina
                        : _tamanos[1],
                underline: const SizedBox.shrink(),
                isDense: true,
                items: [
                  for (final t in _tamanos)
                    DropdownMenuItem(value: t, child: Text('$t por página')),
                ],
                onChanged: (t) {
                  if (t != null) onTamanoPagina!(t);
                },
              ),
            ],
            const Spacer(),
            IconButton(
              tooltip: 'Página anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: pagina > 1 ? () => onPagina(pagina - 1) : null,
            ),
            Text(
              '$pagina de $totalPaginas',
              style: context.numero(fuerte: true),
            ),
            IconButton(
              tooltip: 'Página siguiente',
              icon: const Icon(Icons.chevron_right),
              onPressed:
                  pagina < totalPaginas ? () => onPagina(pagina + 1) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de un registro en el layout angosto: borde del tema, sin sombra.
class TarjetaTigo extends StatelessWidget {
  const TarjetaTigo({
    super.key,
    required this.child,
    this.onTap,
    this.destacada = false,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Pide atención (un pendiente): borde de la familia terciaria.
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: contornoSuperficie(cs, color: destacada ? cs.tertiary : null),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(Esp.m), child: child),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ÁRBOL DEL DETALLE (padres con sus líneas)
// ═══════════════════════════════════════════════════════════════════════════

/// Una columna de [ArbolTigo]. La celda recibe el nivel (0 = padre).
class ColumnaArbolTigo<T> {
  const ColumnaArbolTigo({
    required this.etiqueta,
    required this.celda,
    this.flex = 1,
    this.alineacion = Alignment.centerLeft,
  });

  final String etiqueta;
  final Widget Function(T item, int nivel) celda;
  final int flex;
  final Alignment alineacion;
}

/// Tabla de dos niveles: cada fila padre se despliega con sus hijas.
///
/// Se aplana a una lista y se dibuja con `ListView.builder` de alto fijo (son
/// cientos de líneas por período). El color solo marca estado: la fila que
/// [esProblema] da por cierta usa la familia de error —una línea sin titular
/// sí es un problema—; el resto, neutros del tema.
class ArbolTigo<T> extends StatefulWidget {
  const ArbolTigo({
    super.key,
    required this.items,
    required this.columnas,
    required this.id,
    required this.hijos,
    this.esProblema,
    this.vacio,
    this.altoFila = 48,
  });

  final List<T> items;
  final List<ColumnaArbolTigo<T>> columnas;
  final String Function(T) id;
  final List<T> Function(T) hijos;
  final bool Function(T)? esProblema;
  final Widget? vacio;
  final double altoFila;

  @override
  State<ArbolTigo<T>> createState() => _ArbolTigoState<T>();
}

class _ArbolTigoState<T> extends State<ArbolTigo<T>> {
  final Set<String> _abiertos = {};

  List<(T, int)> _aplanar() => [
    for (final p in widget.items) ...[
      (p, 0),
      if (_abiertos.contains(widget.id(p)))
        for (final h in widget.hijos(p)) (h, 1),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return widget.vacio ??
          const MensajeVacio(
            icono: Icons.inbox_outlined,
            titulo: 'No hay líneas',
            detalle: 'Prueba con otro filtro.',
          );
    }
    final cs = Theme.of(context).colorScheme;
    final filas = _aplanar();
    final estiloCabecera = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: Peso.titulo,
    );

    Widget fila(List<Widget> celdas, {Widget? inicio}) => Row(
      children: [
        SizedBox(width: 40, child: inicio),
        for (var i = 0; i < widget.columnas.length; i++)
          Expanded(
            flex: widget.columnas[i].flex,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
              child: Align(
                alignment: widget.columnas[i].alineacion,
                child: celdas[i],
              ),
            ),
          ),
        const SizedBox(width: Esp.m),
      ],
    );

    return Material(
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 40,
            color: cs.surfaceContainerHigh,
            child: fila([
              for (final c in widget.columnas)
                Text(
                  c.etiqueta,
                  style: estiloCabecera,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ]),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Expanded(
            child: ListView.builder(
              itemCount: filas.length,
              itemExtent: widget.altoFila,
              itemBuilder: (context, i) {
                final (item, nivel) = filas[i];
                final problema = widget.esProblema?.call(item) ?? false;
                final hijos = nivel == 0 ? widget.hijos(item) : const [];
                final abierto = _abiertos.contains(widget.id(item));
                final fondo =
                    problema
                        ? cs.errorContainer
                        : nivel > 0
                        ? cs.surfaceContainerLow
                        : cs.surface;
                final letra = problema ? cs.onErrorContainer : cs.onSurface;

                return Material(
                  color: fondo,
                  child: InkWell(
                    onTap:
                        hijos.isEmpty
                            ? null
                            : () => setState(() {
                              final id = widget.id(item);
                              abierto
                                  ? _abiertos.remove(id)
                                  : _abiertos.add(id);
                            }),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: cs.outlineVariant),
                          // La hija se marca con un filete del color principal:
                          // dice "esto cuelga de la fila de arriba" sin pintar
                          // la fila entera.
                          left:
                              nivel > 0
                                  ? BorderSide(color: cs.primary, width: 3)
                                  : BorderSide.none,
                        ),
                      ),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: letra),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: fila(
                          [
                            for (final c in widget.columnas)
                              c.celda(item, nivel),
                          ],
                          inicio:
                              hijos.isEmpty
                                  ? null
                                  : Icon(
                                    abierto
                                        ? Icons.expand_more
                                        : Icons.chevron_right,
                                    size: 20,
                                    color: letra,
                                  ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ETIQUETAS DEL MÓDULO
// ═══════════════════════════════════════════════════════════════════════════

/// Número de fila: apagado, es referencia y no dato.
Widget numeroDeFila(BuildContext context, int fila) => Text(
  fila > 0 ? '$fila' : '—',
  style: context.numero(color: Theme.of(context).colorScheme.onSurfaceVariant),
);

/// "Titular anterior → titular nuevo" en una sola lectura: el anterior
/// apagado, el nuevo en peso de título. Antes eran dos columnas ("De",
/// "Pasa a") y costaba ver que era un movimiento.
class CambioDeTitular extends StatelessWidget {
  const CambioDeTitular({
    super.key,
    required this.origen,
    required this.destino,
    this.enTarjeta = false,
  });

  final String origen;
  final String destino;

  /// En tarjeta puede ocupar dos renglones por nombre; en tabla, uno.
  final bool enTarjeta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lineas = enTarjeta ? 2 : 1;
    final de = origen.trim().isEmpty ? 'Sin titular' : origen.trim();
    final a = destino.trim().isEmpty ? '—' : destino.trim();
    return Tooltip(
      message: 'De $de a $a',
      child: Row(
        children: [
          Flexible(
            child: Text(
              de,
              maxLines: lineas,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Esp.s),
            child: Icon(Icons.arrow_forward, size: 16, color: cs.primary),
          ),
          Flexible(
            child: Text(
              a,
              maxLines: lineas,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: Peso.titulo),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tipo de titular de una línea. Neutro: es una categoría, no un estado; "SIN
/// ASIGNAR" sí pide atención (aviso).
Widget etiquetaTipoSocio(String tipo) => Etiqueta(
  texto: switch (tipo) {
    'EMPLEADO' => 'Empleado',
    'EXTERNO' => 'Externo',
    'SIN ASIGNAR' => 'Sin asignar',
    _ => tipo,
  },
  tono: tipo == 'SIN ASIGNAR' ? TonoEtiqueta.aviso : TonoEtiqueta.neutro,
);

/// Cambio de línea pendiente (P) o aplicado (A).
Widget etiquetaEstadoCambio(String estado, {String? periodo}) =>
    estado == 'P'
        ? Etiqueta(
          texto: periodo == null ? 'Pendiente' : 'Pendiente · $periodo',
          tono: TonoEtiqueta.aviso,
        )
        : const Etiqueta(texto: 'Aplicado', tono: TonoEtiqueta.exito);
