import 'package:excel/excel.dart';

import 'package:bosque_flutter/core/utils/descargar_archivo.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';
import 'package:bosque_flutter/domain/repositories/ban_bancarizacion_repository.dart';

/// Excel de bancarización para subir al SIAT: una hoja por reporte
/// (Transacciones, Ventas y Compras), con los encabezados del formato SIAT en
/// la primera fila y una fila por registro debajo. Lleva las correcciones
/// hechas en pantalla y deja afuera las columnas internas (referencias a SAP y
/// Control).
///
/// Sin títulos ni filas de más arriba de los encabezados: el archivo se sube
/// tal cual, no se lee a mano. Por la misma razón:
///  - los montos van como número con 2 decimales (lo que pide el SIAT),
///    mostrados con coma de miles (`#,##0.00`; el valor no cambia);
///  - las fechas van como texto `dd/mm/aaaa`, para que no cambien de formato
///    según la configuración regional de cada equipo;
///  - NIT, cuentas, números de factura y de transacción van como texto, para
///    no perder ceros a la izquierda ni dígitos de números largos;
///  - una celda sin dato queda vacía, no en cero.
class BancarizacionExcelService {
  const BancarizacionExcelService._();

  static const _mimeExcel =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Genera y entrega el archivo. Devuelve false si el usuario canceló.
  static Future<bool> exportar({
    required BanConsulta consulta,
    required Map<BanReporte, List<BanFilaEntity>> reportes,
  }) async {
    final excel = Excel.createExcel();
    final porDefecto = excel.getDefaultSheet() ?? 'Sheet1';

    final cabecera = CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );
    final monto = CellStyle(numberFormat: NumFormat.standard_4);

    for (final (i, reporte) in BanReporte.values.indexed) {
      // La hoja que trae el libro nuevo pasa a ser la primera; así no queda
      // una «Sheet1» vacía que el SIAT podría tomar como la de datos.
      if (i == 0) excel.rename(porDefecto, reporte.titulo);
      final hoja = excel[reporte.titulo];
      final columnas = reporte.columnasExcel;

      for (final (c, columna) in columnas.indexed) {
        final celda = hoja.cell(
          CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
        );
        celda.value = TextCellValue(columna.titulo);
        celda.cellStyle = cabecera;
        hoja.setColumnWidth(c, columna.ancho / 7);
      }

      final filas = reportes[reporte] ?? const <BanFilaEntity>[];
      for (final (f, fila) in filas.indexed) {
        for (final (c, columna) in columnas.indexed) {
          final valor = _celda(columna.tipo, fila.valor(columna.campo));
          if (valor == null) continue;
          final celda = hoja.cell(
            CellIndex.indexByColumnRow(columnIndex: c, rowIndex: f + 1),
          );
          celda.value = valor;
          if (columna.tipo == BanTipoDato.decimal) celda.cellStyle = monto;
        }
      }
    }
    excel.setDefaultSheet(BanReporte.values.first.titulo);

    final bytes = excel.encode();
    if (bytes == null) return false;

    final mes = consulta.mes.toString().padLeft(2, '0');
    final nombre =
        'Bancarizacion-${consulta.baseDatos}-${consulta.anio}-$mes.xlsx';
    return descargarBytes(bytes, nombre, _mimeExcel);
  }

  static CellValue? _celda(BanTipoDato tipo, Object? v) {
    if (v == null) return null;
    return switch (tipo) {
      BanTipoDato.texto =>
        v.toString().isEmpty ? null : TextCellValue(v.toString()),
      BanTipoDato.entero => IntCellValue((v as num).toInt()),
      BanTipoDato.decimal => DoubleCellValue(
        double.parse((v as num).toStringAsFixed(2)),
      ),
      BanTipoDato.fecha => TextCellValue(_fecha(v as DateTime)),
    };
  }

  static String _fecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/'
      '${f.month.toString().padLeft(2, '0')}/${f.year}';
}
