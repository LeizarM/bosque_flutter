import 'package:flutter/material.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/tigo_ejecutado_entity.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';

/// Configuración del árbol de Tigo (ejecutado y preview): las dos vistas
/// comparten columnas, así que se definen una sola vez aquí.
///
/// Sin colores fijos: el rojo de "sin asignar" lo pone [ArbolTigo] con la
/// familia de error del tema (fila entera), y aquí las celdas heredan la letra
/// de su fila. Antes cada celda pintaba `Colors.black`, que en oscuro era negro
/// sobre gris oscuro.
class TigoTreeConfig {
  TigoTreeConfig._(); // No instanciable

  /// Verifica si una entidad corresponde a "SIN ASIGNAR"
  static bool esSinAsignar(TigoEjecutadoEntity e) =>
      e.nombreCompleto.trim().toUpperCase() == 'SIN ASIGNAR';

  /// Nombre limpio sin prefijo ZZZ (prefijo de ordenación SQL)
  static String nombreLimpio(TigoEjecutadoEntity e) =>
      e.nombreCompleto.startsWith('ZZZ')
          ? e.nombreCompleto.replaceFirst(RegExp(r'^ZZZ\s*'), '').trim()
          : e.nombreCompleto;

  // ═══════════════════════════════════════════════════════════════════
  // ESCRITORIO (ArbolTigo)
  // ═══════════════════════════════════════════════════════════════════

  static List<ColumnaArbolTigo<TigoEjecutadoEntity>> getColumns({
    required bool mostrarEstado,
  }) {
    // El padre (nivel 0) va en peso de título: es el empleado, sus filas
    // hijas son sus líneas.
    TextStyle? peso(int nivel) =>
        nivel == 0 ? const TextStyle(fontWeight: Peso.titulo) : null;

    return [
      ColumnaArbolTigo(
        etiqueta: 'Teléfono',
        flex: 2,
        celda:
            (e, nivel) => Builder(
              builder:
                  (context) =>
                      // El empleado con varias líneas no tiene un teléfono
                      // propio: se dice cuántas tiene en vez de dejar el hueco.
                      (e.corporativo ?? '').isEmpty && e.items.isNotEmpty
                          ? Text(
                            '${e.items.length} líneas',
                            style: context.apagado(),
                          )
                          : Text(
                            e.corporativo ?? '',
                            style: context.numero(
                              color: DefaultTextStyle.of(context).style.color,
                            ),
                          ),
            ),
      ),
      ColumnaArbolTigo(
        etiqueta: 'Nombre',
        flex: 4,
        celda:
            (e, nivel) => Row(
              children: [
                if (esSinAsignar(e)) ...[
                  const Icon(Icons.warning_amber_rounded, size: 16),
                  const SizedBox(width: Esp.xs),
                ],
                Expanded(child: Text(nombreLimpio(e), style: peso(nivel))),
              ],
            ),
      ),
      ColumnaArbolTigo(
        etiqueta: 'Descripción',
        flex: 3,
        // Sin negrita: es lo que imprime la factura (en la línea principal, los
        // nombres del empleado) y en negrita competía con el nombre.
        celda: (e, nivel) => Text(e.descripcion),
      ),
      ColumnaArbolTigo(
        etiqueta: 'Empresa',
        flex: 2,
        celda: (e, nivel) => Text(e.empresa ?? ''),
      ),
      if (mostrarEstado)
        ColumnaArbolTigo(
          etiqueta: 'Estado',
          flex: 2,
          celda: (e, nivel) => buildEstadoWidget(e) ?? const SizedBox.shrink(),
        ),
      ColumnaArbolTigo(
        etiqueta: 'Total',
        flex: 2,
        alineacion: Alignment.centerRight,
        celda: (e, nivel) => _celdaMonto(e.totalCobradoXCuenta),
      ),
      ColumnaArbolTigo(
        etiqueta: 'Empresa paga',
        flex: 2,
        alineacion: Alignment.centerRight,
        // Lo que cubre la empresa es secundario: sin negrita, así el ojo va
        // al total y a lo que se descuenta al empleado.
        celda:
            (e, nivel) => _celdaMonto(e.montoCubiertoXEmpresa, fuerte: false),
      ),
      ColumnaArbolTigo(
        etiqueta: 'Empleado paga',
        flex: 2,
        alineacion: Alignment.centerRight,
        celda: (e, nivel) => _celdaMonto(e.montoEmpleado),
      ),
    ];
  }

  /// Monto de una celda: cifras tabulares para que los decimales queden en
  /// columna. Sin color: hereda el de la fila (normal o "sin asignar").
  static Widget _celdaMonto(double valor, {bool fuerte = true}) => Builder(
    builder:
        (context) => Text(
          FormatoMoneda.monto.format(valor),
          // numero() trae el color del textTheme; se pide el de la fila.
          style: context.numero(
            fuerte: fuerte,
            color: DefaultTextStyle.of(context).style.color,
          ),
        ),
  );

  // ═══════════════════════════════════════════════════════════════════
  // LAYOUT ANGOSTO (tarjetas)
  // ═══════════════════════════════════════════════════════════════════

  /// Los tres montos en columnas (usada en hojas y padres, layout angosto).
  ///
  /// Antes era una sola línea "Total: … | Empresa: … | Empleado: …" que a
  /// 360 px se partía en cualquier lado. En columnas, etiqueta arriba y cifra
  /// tabular abajo, los montos de una tarjeta quedan alineados con los de la
  /// siguiente y se comparan de un vistazo.
  static Widget buildMontosRow(TigoEjecutadoEntity nodo) {
    return Builder(
      builder: (context) {
        Widget monto(String etiqueta, double valor, {bool fuerte = false}) =>
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(etiqueta, style: context.apagado()),
                  Text(
                    FormatoMoneda.monto.format(valor),
                    style: context.numero(fuerte: fuerte),
                  ),
                ],
              ),
            );
        return Padding(
          padding: const EdgeInsets.only(top: Esp.xs),
          child: Row(
            children: [
              monto('Total Bs', nodo.totalCobradoXCuenta, fuerte: true),
              monto('Empresa Bs', nodo.montoCubiertoXEmpresa),
              monto('Empleado Bs', nodo.montoEmpleado, fuerte: true),
            ],
          ),
        );
      },
    );
  }

  /// Estado de la línea (solo si viene). EJECUTADO es el estado final
  /// esperado; cualquier otro todavía pide atención.
  static Widget? buildEstadoWidget(TigoEjecutadoEntity nodo) {
    if (nodo.estado.isEmpty) return null;
    final ejecutado = nodo.estado.toUpperCase() == 'EJECUTADO';
    return Etiqueta(
      texto: nodo.estado,
      tono: ejecutado ? TonoEtiqueta.exito : TonoEtiqueta.aviso,
    );
  }
}
