import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/carga_factura_tigo_entity.dart';
import 'package:flutter/material.dart';

/// Elegir a mano qué columna del Excel corresponde a cada dato de la factura.
///
/// Se usa solo cuando el backend no reconoció el formato (o el usuario quiere
/// corregir lo que leyó). Pensado para alguien que no conoce el formato:
/// - los 4 datos necesarios arriba, con cuántos faltan; los opcionales plegados;
/// - cada dato dice cómo se ve ("ej. 78888231") y, al elegir una columna,
///   muestra sus valores reales del archivo para confirmar a simple vista.
///
/// Solo valida la forma (obligatorios elegidos, sin columnas repetidas). Si los
/// datos tienen sentido lo dice el SP al verificar.
class PanelColumnasExcelTigo extends StatelessWidget {
  const PanelColumnasExcelTigo({
    super.key,
    required this.hojas,
    required this.hoja,
    required this.columnas,
    required this.onHoja,
    required this.onColumna,
    this.habilitado = true,
  });

  final List<HojaExcelTigoEntity> hojas;
  final HojaExcelTigoEntity hoja;

  /// Clave de campo → índice de columna elegido (ausente = sin asignar).
  final Map<String, int> columnas;
  final ValueChanged<HojaExcelTigoEntity> onHoja;
  final void Function(String clave, int? indice) onColumna;
  final bool habilitado;

  static final _requeridos =
      CampoFacturaTigo.todos.where((c) => c.requerido).toList();
  static final _opcionales =
      CampoFacturaTigo.todos.where((c) => !c.requerido).toList();

  /// Campos que comparten columna con otro (para marcarlos).
  static Set<String> repetidos(Map<String, int> columnas) {
    final porIndice = <int, List<String>>{};
    columnas.forEach((k, v) => porIndice.putIfAbsent(v, () => []).add(k));
    return {
      for (final l in porIndice.values)
        if (l.length > 1) ...l,
    };
  }

  /// Datos necesarios ya elegidos.
  static int listos(Map<String, int> columnas) =>
      _requeridos.where((c) => columnas.containsKey(c.clave)).length;

  static int get necesarios => _requeridos.length;

  /// Obligatorios elegidos y ninguna columna repetida.
  static bool completo(Map<String, int> columnas) =>
      listos(columnas) == necesarios && repetidos(columnas).isEmpty;

  @override
  Widget build(BuildContext context) {
    final rep = repetidos(columnas);
    final hechos = listos(columnas);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hojas.length > 1) ...[
          _hojas(context),
          const SizedBox(height: Esp.xl),
        ],
        Row(
          children: [
            Expanded(
              child: Text('Datos necesarios', style: context.tituloSeccion()),
            ),
            Etiqueta(
              texto:
                  hechos == necesarios
                      ? 'Listos'
                      : 'Faltan ${necesarios - hechos} de $necesarios',
              tono:
                  hechos == necesarios
                      ? TonoEtiqueta.exito
                      : TonoEtiqueta.aviso,
            ),
          ],
        ),
        const SizedBox(height: Esp.m),
        for (final campo in _requeridos) ...[
          _combo(context, campo, rep.contains(campo.clave)),
          const SizedBox(height: Esp.l),
        ],
        // Plegados: no hacen falta para cargar y distraen del objetivo.
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: Esp.s),
            initiallyExpanded: _opcionales.any(
              (c) => columnas.containsKey(c.clave) && rep.contains(c.clave),
            ),
            title: Text('Datos opcionales', style: context.tituloSeccion()),
            subtitle: Text(
              'No hacen falta para cargar; si los indicas, se guardan.',
              style: context.apagado(),
            ),
            children: [
              for (final campo in _opcionales) ...[
                _combo(context, campo, rep.contains(campo.clave)),
                const SizedBox(height: Esp.l),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _hojas(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: hoja.nombre,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Hoja del detalle',
        helperText: 'La que tiene una fila por cada línea (no la del resumen).',
        helperMaxLines: 2,
        prefixIcon: Icon(Icons.table_chart_outlined),
        border: OutlineInputBorder(),
      ),
      items: [
        for (final h in hojas)
          DropdownMenuItem(
            value: h.nombre,
            child: Text(
              h.oculta ? '${h.nombre} (oculta)' : h.nombre,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged:
          !habilitado
              ? null
              : (n) {
                final elegida = hojas.firstWhere((h) => h.nombre == n);
                if (elegida.nombre != hoja.nombre) onHoja(elegida);
              },
    );
  }

  Widget _combo(BuildContext context, CampoFacturaTigo campo, bool repetido) {
    final cs = Theme.of(context).colorScheme;
    final valor = columnas[campo.clave];
    // Si la hoja cambió y el índice ya no existe, se muestra sin asignar.
    final columna = hoja.columnas.where((c) => c.indice == valor).firstOrNull;
    final elegida = columna != null;

    // Elegida: sus valores reales, para confirmar que es la correcta.
    // Sin elegir: cómo se ve el dato, para encontrarla.
    final ayuda =
        elegida && columna.muestras.isNotEmpty
            ? 'Esta columna trae, por ejemplo: ${_ejemplos(columna)}'
            : campo.ayuda;

    return DropdownButtonFormField<int?>(
      value: columna?.indice,
      isExpanded: true,
      // Sin tope, la lista de columnas tapa todo el diálogo.
      menuMaxHeight: 320,
      decoration: InputDecoration(
        labelText: campo.etiqueta,
        hintText: 'Elige la columna',
        helperText: ayuda.isEmpty ? null : ayuda,
        helperMaxLines: 2,
        errorText:
            repetido ? 'Esta columna ya la elegiste para otro dato' : null,
        errorMaxLines: 2,
        border: const OutlineInputBorder(),
        prefixIcon:
            elegida && !repetido
                ? Icon(Icons.check_circle, color: cs.primary)
                : Icon(
                  Icons.radio_button_unchecked,
                  color: cs.onSurfaceVariant,
                ),
      ),
      // En el campo cerrado basta el encabezado; las muestras van debajo.
      selectedItemBuilder:
          (_) => [
            Text('Sin elegir', style: context.apagado()),
            for (final c in hoja.columnas)
              Text(c.encabezado, overflow: TextOverflow.ellipsis),
          ],
      items: [
        DropdownMenuItem<int?>(
          value: null,
          child: Text('Sin elegir', style: context.apagado()),
        ),
        for (final c in hoja.columnas)
          DropdownMenuItem<int?>(value: c.indice, child: _opcion(context, c)),
      ],
      onChanged: habilitado ? (v) => onColumna(campo.clave, v) : null,
    );
  }

  /// Encabezado arriba y valores de ejemplo abajo: el nombre de la columna a
  /// veces no dice nada y los valores sí ("2026 - 10", "80.00").
  Widget _opcion(BuildContext context, ColumnaExcelTigoEntity c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          c.encabezado,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: Peso.titulo),
        ),
        if (c.muestras.isNotEmpty)
          Text(
            'Ej.: ${_ejemplos(c)}',
            overflow: TextOverflow.ellipsis,
            style: context.apagado(),
          ),
      ],
    );
  }

  /// Valores de muestra sin repetir ("9268908" y no "9268908 · 9268908 ·
  /// 9268908"), separados con " / " porque algunos traen guiones o comas
  /// ("FCM - IA - 2674261", "1,234.50").
  static String _ejemplos(ColumnaExcelTigoEntity c) =>
      c.muestras.toSet().join('  /  ');
}
