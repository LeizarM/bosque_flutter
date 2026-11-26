import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';

// ── Estados de una solicitud (los escribe p_list_tpre_prestamo 'A', tal cual) ──
const estadoPendienteAprobacion = 'Disponible - Pendiente Aprobación';
const estadoPendienteEntrega = 'Aprobado - Pendiente Entrega';
const estadoCocheNoDisponible = 'Aprobado - Coche No Disponible';
const estadoPendienteDevolucion = 'Aprobado - En Uso - Pendiente Devolución';
const estadoNoDisponibleEnUso = 'No Disponible - En Uso';
const estadoNoDisponibleEnRuta = 'No Disponible - En Ruta';
const estadoNoDisponibleInactivo = 'No Disponible - Inactivo';
const estadoNoDisponibleReservado = 'No Disponible - Reservado';

/// Estado → texto corto para los filtros.
const etiquetasFiltroEstado = <String, String>{
  estadoPendienteAprobacion: 'Pendiente de aprobación',
  estadoNoDisponibleEnUso: 'No disponible: en uso',
  estadoNoDisponibleEnRuta: 'No disponible: en ruta',
  estadoNoDisponibleInactivo: 'No disponible: inactivo',
  estadoNoDisponibleReservado: 'No disponible: reservado',
  estadoPendienteEntrega: 'Pendiente de entrega',
  estadoCocheNoDisponible: 'Aprobada sin coche libre',
  estadoPendienteDevolucion: 'Pendiente de devolución',
};

bool esNoDisponible(String estado) => estado.startsWith('No Disponible');

/// El color solo dice en qué está la solicitud: aviso = espera una acción,
/// error = bloqueada o con devolución pendiente, éxito = lista para entregar.
TonoEtiqueta tonoDeEstadoPrestamo(String estado) {
  if (estado == estadoPendienteEntrega) return TonoEtiqueta.exito;
  if (estado == estadoPendienteAprobacion) return TonoEtiqueta.aviso;
  if (esNoDisponible(estado) ||
      estado == estadoCocheNoDisponible ||
      estado == estadoPendienteDevolucion) {
    return TonoEtiqueta.error;
  }
  return TonoEtiqueta.neutro;
}

enum AccionPrestamo {
  aprobar('Aprobar', Icons.check_circle_outline),
  rechazar('Rechazar', Icons.cancel_outlined),

  /// Una solicitud ya aprobada que no se entregó: se cancela para liberar el coche reservado.
  cancelar('Cancelar solicitud', Icons.event_busy_outlined),
  entregar('Entregar vehículo', Icons.key_outlined),
  recibir('Recibir vehículo', Icons.assignment_return_outlined);

  const AccionPrestamo(this.texto, this.icono);
  final String texto;
  final IconData icono;
}

/// Qué puede hacer quien consulta con esta fila: depende del estado y de sus
/// permisos (`tpre_Responsable`). Aprobar y entregar son permisos distintos.
List<AccionPrestamo> accionesDe(PrestamoChoferEntity p) {
  final e = p.estadoDisponibilidad;
  final aprueba = p.puedeAprobar == 1;
  final entrega = p.puedeEntregar == 1;
  return [
    if (aprueba && e == estadoPendienteAprobacion) AccionPrestamo.aprobar,
    if (aprueba && (e == estadoPendienteAprobacion || esNoDisponible(e)))
      AccionPrestamo.rechazar,
    if (aprueba && (e == estadoPendienteEntrega || e == estadoCocheNoDisponible))
      AccionPrestamo.cancelar,
    if (entrega && e == estadoPendienteEntrega) AccionPrestamo.entregar,
    // Devuelve quien entrega y recibe y, en una solicitud a nombre de un gerente, también el encargado o el gerente.
    if (p.puedeDevolver == 1 && e == estadoPendienteDevolucion) AccionPrestamo.recibir,
  ];
}

// ── Lista: tabla desde 600 px, tarjetas debajo ─────────────────────────────

class ColumnaPrestamo {
  const ColumnaPrestamo(
    this.titulo, {
    this.flex = 1,
    this.ancho,
    this.soloAmplio = false,
  });
  final String titulo;
  final int flex;

  /// Ancho fijo (acciones, id); si es null la columna se reparte por [flex].
  final double? ancho;

  /// Se oculta entre 600 y 1000 px para que el resto respire.
  final bool soloAmplio;
}

/// La misma lista en dos diseños según el ancho del cajón: tabla con columnas
/// (escritorio y tablet) o tarjetas (teléfono). Nunca scroll horizontal.
class ListaPrestamo<T> extends StatelessWidget {
  const ListaPrestamo({
    super.key,
    required this.items,
    required this.columnas,
    required this.celdas,
    required this.tarjeta,
  });

  final List<T> items;
  final List<ColumnaPrestamo> columnas;

  /// Una celda por columna, en el orden de [columnas].
  final List<Widget> Function(T item) celdas;
  final Widget Function(T item) tarjeta;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final aire = Aire.de(constraints.maxWidth);
      if (aire.esChico) {
        return ListView.separated(
          // Margen inferior: el botón flotante de «Nueva solicitud» no tapa la última.
          padding: const EdgeInsets.fromLTRB(Esp.m, Esp.xs, Esp.m, 96),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: Esp.s),
          itemBuilder: (_, i) => tarjeta(items[i]),
        );
      }

      final cs = Theme.of(context).colorScheme;
      final visibles = [
        for (var i = 0; i < columnas.length; i++)
          if (aire == Aire.amplio || !columnas[i].soloAmplio) i,
      ];

      Widget fila(Color? fondo, List<Widget> hijos, {double alto = Esp.m}) =>
          Container(
            color: fondo,
            padding: EdgeInsets.symmetric(horizontal: Esp.l, vertical: alto),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var k = 0; k < visibles.length; k++) ...[
                  if (k > 0) const SizedBox(width: Esp.m),
                  columnas[visibles[k]].ancho != null
                      ? SizedBox(
                        width: columnas[visibles[k]].ancho,
                        child: hijos[k],
                      )
                      : Expanded(
                        flex: columnas[visibles[k]].flex,
                        child: hijos[k],
                      ),
                ],
              ],
            ),
          );

      return Padding(
        padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, Esp.l),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: contornoSuperficie(cs),
          child: Column(
            children: [
              fila(cs.surfaceContainerHighest, [
                for (final i in visibles)
                  Text(
                    columnas[i].titulo,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: Peso.titulo,
                    ),
                  ),
              ], alto: Esp.s),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final todas = celdas(items[i]);
                    return fila(null, [for (final k in visibles) todas[k]]);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Un texto de tabla: dos líneas y puntos suspensivos, sin crecer sin límite.
class CeldaTexto extends StatelessWidget {
  const CeldaTexto(this.texto, {super.key, this.maxLines = 2, this.apagado = false});
  final String texto;
  final int maxLines;
  final bool apagado;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: apagado ? context.apagado() : null,
  );
}

/// «Etiqueta: valor» en un solo texto que se acomoda al ancho (no hay anchos fijos
/// que revienten con la letra grande).
class DatoPrestamo extends StatelessWidget {
  const DatoPrestamo(this.etiqueta, this.valor, {super.key});
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Esp.xs),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$etiqueta  ', style: context.apagado()),
          TextSpan(text: valor.isEmpty ? '--' : valor),
        ],
      ),
    ),
  );
}

/// La tarjeta del teléfono: título, estado, datos, una nota opcional y las acciones.
class TarjetaPrestamo extends StatelessWidget {
  const TarjetaPrestamo({
    super.key,
    required this.titulo,
    required this.etiqueta,
    required this.datos,
    this.nota,
    this.acciones,
  });

  final String titulo;
  final Widget etiqueta;
  final List<(String, String)> datos;
  final Widget? nota;
  final Widget? acciones;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: context.tituloSeccion()),
            const SizedBox(height: Esp.xs),
            etiqueta,
            const SizedBox(height: Esp.s),
            for (final d in datos) DatoPrestamo(d.$1, d.$2),
            if (nota != null) nota!,
            if (acciones != null)
              Padding(
                padding: const EdgeInsets.only(top: Esp.m),
                child: acciones!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Filtros: visibles en fila desde 600 px; en el teléfono, plegados detrás de
/// «Filtros» con lo elegido como resumen.
class PanelFiltros extends StatelessWidget {
  const PanelFiltros({super.key, required this.resumen, required this.children});
  final String resumen;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cs = Theme.of(context).colorScheme;
      final chico = Aire.de(constraints.maxWidth).esChico;
      return Padding(
        padding: EdgeInsets.fromLTRB(chico ? Esp.m : Esp.l, Esp.m, chico ? Esp.m : Esp.l, Esp.s),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: contornoSuperficie(cs),
          child:
              chico
                  ? ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: const Icon(Icons.filter_list),
                    title: const Text('Filtros'),
                    subtitle: Text(resumen),
                    childrenPadding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.m),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < children.length; i++) ...[
                        if (i > 0) const SizedBox(height: Esp.m),
                        children[i],
                      ],
                    ],
                  )
                  : Padding(
                    padding: const EdgeInsets.all(Esp.m),
                    child: Wrap(
                      spacing: Esp.m,
                      runSpacing: Esp.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [...children, Text(resumen, style: context.apagado())],
                    ),
                  ),
        ),
      );
    },
  );
}
