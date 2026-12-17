import 'package:bosque_flutter/domain/entities/carga_factura_tigo_entity.dart';

/// JSON de `/tigo/SubirExcel`: `{ok, msg, codigo?, analisis?}`.
class ResultadoCargaFacturaTigoModel {
  static ResultadoCargaFacturaTigoEntity fromJson(Map<String, dynamic> json) {
    final analisis = json['analisis'];
    return ResultadoCargaFacturaTigoEntity(
      ok: json['ok'] == 'success',
      mensaje: (json['msg'] ?? json['message'] ?? '').toString(),
      codigo: (json['codigo'] ?? '').toString(),
      analisis:
          analisis is List
              ? analisis
                  .whereType<Map>()
                  .map((h) => _hoja(Map<String, dynamic>.from(h)))
                  .toList()
              : const [],
    );
  }

  static HojaExcelTigoEntity _hoja(Map<String, dynamic> json) {
    final columnas = json['columnas'];
    final propuesta = json['propuesta'];
    return HojaExcelTigoEntity(
      nombre: (json['nombre'] ?? '').toString(),
      oculta: json['oculta'] == true,
      filaEncabezado: _entero(json['filaEncabezado']) ?? 0,
      columnas:
          columnas is List
              ? columnas.whereType<Map>().map((c) {
                final m = Map<String, dynamic>.from(c);
                final muestras = m['muestras'];
                return ColumnaExcelTigoEntity(
                  indice: _entero(m['indice']) ?? 0,
                  encabezado: (m['encabezado'] ?? '').toString(),
                  muestras:
                      muestras is List
                          ? muestras.map((e) => e.toString()).toList()
                          : const [],
                );
              }).toList()
              : const [],
      propuesta: {
        if (propuesta is Map)
          for (final e in propuesta.entries)
            if (_entero(e.value) != null) e.key.toString(): _entero(e.value)!,
      },
    );
  }

  static int? _entero(Object? v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}'));
}

class MapeoExcelTigoModel {
  /// Solo lo mínimo que necesita el backend.
  static Map<String, dynamic> toJson(MapeoExcelTigoEntity m) => {
    'hoja': m.hoja,
    'filaEncabezado': m.filaEncabezado,
    'columnas': m.columnas,
  };
}
