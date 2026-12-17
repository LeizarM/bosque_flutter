/// Los articulos de UN gramaje de un grupo, detras del conteo de la tabla de
/// gramajes del escenario: codigo, articulo, familia, grupo, tipo real, tipo
/// en el escenario, disponible y toneladas, con buscador y orden natural.
///
/// Tres disposiciones segun el ancho de la ventana:
/// * escritorio y tableta (600 px o mas): dialogo; con 900 px o mas de
///   contenido, tabla con columnas; si no, tarjetas.
/// * telefono (menos de 600 px): hoja inferior con tarjetas.
///
/// Un articulo sin familia en Bosque (lo tiene SAP y Bosque no) dice «Sin
/// familia en Bosque»: no es un error, es parte del conteo de la foto de SAP.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/escenario_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Desde este ancho de contenido la lista se dibuja como tabla.
const double _anchoParaTabla = 900;

const String textoSinFamilia = 'Sin familia en Bosque';

/// Abre la lista: hoja inferior en telefono, dialogo en lo demas.
Future<void> mostrarArticulosGramaje(
  BuildContext context, {
  required EscenarioGramajeEntity fila,
  required String nombre,
  required ColoresDeTipo colores,
}) {
  final tam = MediaQuery.sizeOf(context);
  if (Aire.de(tam.width) == Aire.justo) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder:
          (_) => SizedBox(
            height: tam.height * 0.9,
            child: _Contenido(
              fila: fila,
              nombre: nombre,
              colores: colores,
              hoja: true,
            ),
          ),
    );
  }
  final ancho = tam.width * 0.9 < 1100 ? tam.width * 0.9 : 1100.0;
  final alto = tam.height * 0.88 < 760 ? tam.height * 0.88 : 760.0;
  return showDialog<void>(
    context: context,
    builder:
        (_) => Dialog(
          insetPadding: const EdgeInsets.all(Esp.l),
          child: SizedBox(
            width: ancho,
            height: alto,
            child: _Contenido(
              fila: fila,
              nombre: nombre,
              colores: colores,
              hoja: false,
            ),
          ),
        ),
  );
}

class _Contenido extends ConsumerStatefulWidget {
  const _Contenido({
    required this.fila,
    required this.nombre,
    required this.colores,
    required this.hoja,
  });

  final EscenarioGramajeEntity fila;
  final String nombre;
  final ColoresDeTipo colores;
  final bool hoja;

  @override
  ConsumerState<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends ConsumerState<_Contenido> {
  final _buscador = TextEditingController();

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  ClaveArticulosGramaje get _clave => (
    nombre: widget.nombre,
    idGrpFamiliaSap: widget.fila.idGrpFamiliaSap,
    gramaje: widget.fila.gramaje,
  );

  List<EscenarioArticuloGramajeEntity> _filtrar(
    List<EscenarioArticuloGramajeEntity> todos,
  ) {
    final q = _buscador.text.trim().toLowerCase();
    if (q.isEmpty) return todos;
    return [
      for (final a in todos)
        if ('${a.codArticulo} ${a.datoArt} ${a.codigoFamilia ?? 'sin familia'} '
                '${a.grpFam} ${a.tipoReal} ${a.tipoEscenario}'
            .toLowerCase()
            .contains(q))
          a,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.fila;
    final async = ref.watch(escenarioArticulosGramajeProvider(_clave));
    final total = async.valueOrNull?.length;
    final titulo =
        '${f.grpFam} ${f.gramajeLegible} g - '
        '${total == null ? 'cargando artículos' : textoArticulos(total)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            Esp.l,
            widget.hoja ? 0 : Esp.m,
            Esp.xs,
            Esp.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: Peso.titulo),
                ),
              ),
              IconButton(
                tooltip: 'Cerrar',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, Esp.s),
          child: Text(
            'Tipo real: ${f.tipoReal}. Tipo en el escenario: '
            '${f.tipoEscenario}.',
            style: context.apagado(),
          ),
        ),
        Divider(height: 1, color: context.cs.outlineVariant),
        Expanded(
          child: async.when(
            loading: () => const EsqueletoLista(filas: 5, altoFila: 56),
            error:
                (e, _) => MensajeError(
                  error: e,
                  onReintentar:
                      () => ref.invalidate(
                        escenarioArticulosGramajeProvider(_clave),
                      ),
                ),
            data: (todos) {
              if (todos.isEmpty) {
                return const MensajeVacio(
                  icono: Icons.inventory_2_outlined,
                  titulo: 'Este gramaje no tiene artículos',
                  detalle:
                      'La foto de costos de SAP no trae artículos de este '
                      'gramaje. Actualícela si espera ver alguno.',
                );
              }
              final filtrados = _filtrar(todos);
              return Padding(
                padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.l, Esp.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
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
                                  onPressed: () => setState(_buscador.clear),
                                ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: Esp.xs),
                    Text(
                      filtrados.length == todos.length
                          ? textoArticulos(todos.length)
                          : '${fmtEnteroEsc(filtrados.length)} de '
                              '${textoArticulos(todos.length)}',
                      style: context.apagado(),
                    ),
                    const SizedBox(height: Esp.xs),
                    Expanded(
                      child:
                          filtrados.isEmpty
                              ? const MensajeVacio(
                                icono: Icons.search_off_outlined,
                                titulo: 'Ningún artículo coincide',
                                detalle: 'Pruebe con otro texto.',
                              )
                              : LayoutBuilder(
                                builder:
                                    (context, caja) =>
                                        caja.maxWidth >= _anchoParaTabla
                                            ? _Tabla(
                                              filas: filtrados,
                                              colores: widget.colores,
                                            )
                                            : _Tarjetas(
                                              filas: filtrados,
                                              colores: widget.colores,
                                            ),
                              ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// Escritorio

const _anchos = <double>[110, 0, 150, 120, 104, 104, 92, 92];

class _Tabla extends StatelessWidget {
  const _Tabla({required this.filas, required this.colores});

  final List<EscenarioArticuloGramajeEntity> filas;
  final ColoresDeTipo colores;

  Widget _celda(int i, Widget hijo) {
    final padding = const EdgeInsets.only(right: Esp.s);
    return _anchos[i] == 0
        ? Expanded(child: Padding(padding: padding, child: hijo))
        : SizedBox(
          width: _anchos[i],
          child: Padding(padding: padding, child: hijo),
        );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    Widget titulo(int i, String t, {bool derecha = false}) =>
        _celda(i, TituloColumna(t, derecha: derecha));

    return Column(
      children: [
        Row(
          children: [
            titulo(0, 'Código'),
            titulo(1, 'Artículo'),
            titulo(2, 'Familia'),
            titulo(3, 'Grupo'),
            titulo(4, 'Tipo real'),
            titulo(5, 'Tipo escenario'),
            titulo(6, 'Disponible (3 empresas)', derecha: true),
            titulo(7, 'Toneladas', derecha: true),
          ],
        ),
        Divider(height: 1, color: cs.outlineVariant),
        Expanded(
          child: ListView.builder(
            itemCount: filas.length,
            itemBuilder: (context, i) {
              final a = filas[i];
              return DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      a.cambiaDeTipo
                          ? cs.primaryContainer.withValues(alpha: 0.35)
                          : null,
                  border: Border(
                    bottom: BorderSide(
                      color: cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Esp.s),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _celda(0, Text(a.codArticulo, style: context.numero())),
                      _celda(1, Text(a.datoArt, style: tt.bodySmall)),
                      _celda(2, _Familia(articulo: a)),
                      _celda(
                        3,
                        Text(
                          a.grpFam,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall,
                        ),
                      ),
                      _celda(
                        4,
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PastillaTipo(
                            tipo: a.tipoReal,
                            color: colores.de(a.tipoReal),
                          ),
                        ),
                      ),
                      _celda(
                        5,
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PastillaTipo(
                            tipo: a.tipoEscenario,
                            color: colores.de(a.tipoEscenario),
                          ),
                        ),
                      ),
                      _celda(
                        6,
                        Text(
                          fmtCantidadEsc(a.disponible),
                          textAlign: TextAlign.right,
                          style: context.numero(),
                        ),
                      ),
                      _celda(
                        7,
                        Text(
                          fmtToneladasEsc(a.toneladas),
                          textAlign: TextAlign.right,
                          style: context.numero(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// El codigo de familia o «Sin familia en Bosque».
class _Familia extends StatelessWidget {
  const _Familia({required this.articulo});

  final EscenarioArticuloGramajeEntity articulo;

  @override
  Widget build(BuildContext context) =>
      articulo.sinFamilia
          ? const Align(
            alignment: Alignment.centerLeft,
            child: Etiqueta(texto: textoSinFamilia, tono: TonoEtiqueta.aviso),
          )
          : Text('${articulo.codigoFamilia}', style: context.numero());
}

// Telefono y tableta

class _Tarjetas extends StatelessWidget {
  const _Tarjetas({required this.filas, required this.colores});

  final List<EscenarioArticuloGramajeEntity> filas;
  final ColoresDeTipo colores;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    return ListView.separated(
      itemCount: filas.length,
      separatorBuilder: (_, __) => const SizedBox(height: Esp.s),
      itemBuilder: (context, i) {
        final a = filas[i];
        return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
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
                  '${a.codArticulo} · ${a.grpFam}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.apagado(),
                ),
                const SizedBox(height: Esp.xs),
                Wrap(
                  spacing: Esp.s,
                  runSpacing: Esp.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (a.sinFamilia)
                      const Etiqueta(
                        texto: textoSinFamilia,
                        tono: TonoEtiqueta.aviso,
                      )
                    else
                      Text(
                        'Familia ${a.codigoFamilia}',
                        style: context.apagado(),
                      ),
                    PastillaTipo(
                      tipo: a.tipoReal,
                      color: colores.de(a.tipoReal),
                    ),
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
                const SizedBox(height: Esp.xs),
                Text(
                  'Disponible (3 empresas) ${fmtCantidadEsc(a.disponible)} · '
                  '${fmtToneladasEsc(a.toneladas)} t',
                  style: context.numero(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
