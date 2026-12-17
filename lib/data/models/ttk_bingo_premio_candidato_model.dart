import 'package:bosque_flutter/data/models/ttk_json.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_premio_candidato_entity.dart';

/// Columnas de `p_list_ttk_BingoPremio` C (candidatos a un premio).
class TtkBingoPremioCandidatoModel {
  const TtkBingoPremioCandidatoModel(this.entidad);

  final TtkBingoPremioCandidatoEntity entidad;

  factory TtkBingoPremioCandidatoModel.fromJson(Map<String, dynamic> j) =>
      TtkBingoPremioCandidatoModel(
        TtkBingoPremioCandidatoEntity(
          codGanador: ttkBigInt(j['codGanador']),
          codJuego: ttkBigInt(j['codJuego']),
          nroJuego: ttkInt(j['nroJuego']),
          codCarton: ttkBigInt(j['codCarton']),
          nroCarton: ttkInt(j['nroCarton']),
          codEmpleado: ttkBigInt(j['codEmpleado']),
          nombreEmpleado: ttkTextoN(j['nombreEmpleado']),
          ordenBolillo: ttkIntN(j['ordenBolillo']),
          esDelJuego: ttkBool(j['esDelJuego']),
          empato: ttkBool(j['empato']),
          codPremioActual: ttkBigInt(j['codPremioActual']),
          premioActual: ttkTextoN(j['premioActual']),
        ),
      );

  factory TtkBingoPremioCandidatoModel.fromEntity(
    TtkBingoPremioCandidatoEntity e,
  ) => TtkBingoPremioCandidatoModel(e);

  TtkBingoPremioCandidatoEntity toEntity() => entidad;

  Map<String, dynamic> toJson() => ttkCuerpo({
    'codGanador': entidad.codGanador,
    'codJuego': entidad.codJuego,
    'nroCarton': entidad.nroCarton,
  });
}
