import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';

/// Una fila de `p_list_BANCARIZACION` leída según el catálogo de columnas de
/// su reporte. Lectura tolerante (número o texto) con los mismos ayudantes que
/// Horas Extras. Solo lectura: nada vuelve al backend.
class BanFilaModel {
  const BanFilaModel(this.entidad);

  final BanFilaEntity entidad;

  factory BanFilaModel.fromJson(
    BanReporte reporte,
    int indice,
    Map<String, dynamic> j,
  ) {
    final valores = <String, Object?>{
      for (final c in reporte.columnas)
        c.campo: leerValorBan(c.tipo, j[c.campo]),
    };
    return BanFilaModel(
      BanFilaEntity(indice: indice, valores: valores, originales: valores),
    );
  }

  BanFilaEntity toEntity() => entidad;
}

/// Un valor JSON convertido al tipo de su columna. Las fechas llegan como
/// `yyyy-MM-dd` y se quedan en el día, sin hora ni zona.
Object? leerValorBan(BanTipoDato tipo, Object? v) => switch (tipo) {
  BanTipoDato.texto => hexTextoN(v)?.trim(),
  BanTipoDato.entero => hexIntN(v),
  BanTipoDato.decimal => hexDecimalN(v),
  BanTipoDato.fecha => _soloDia(hexFecha(v)),
};

DateTime? _soloDia(DateTime? f) =>
    f == null ? null : DateTime(f.year, f.month, f.day);
