import 'package:bosque_flutter/data/models/ttk_json.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_premio_entity.dart';

/// Columnas de `p_list_ttk_BingoPremio` L. `toJson` es el cuerpo de
/// `/bingo/premio/guardar` (sin `codPremio` agrega un secundario).
class TtkBingoPremioModel {
  const TtkBingoPremioModel(this.entidad);

  final TtkBingoPremioEntity entidad;

  factory TtkBingoPremioModel.fromJson(Map<String, dynamic> j) =>
      TtkBingoPremioModel(
        TtkBingoPremioEntity(
          codPremio: ttkBigInt(j['codPremio']),
          codJuego: ttkBigInt(j['codJuego']),
          codBingo: ttkBigInt(j['codBingo']),
          nroJuego: ttkInt(j['nroJuego']),
          nombreJuego: ttkTexto(j['nombreJuego']),
          orden: ttkInt(j['orden']),
          tipoTexto: ttkTexto(j['tipoTexto']),
          descripcion: ttkTextoN(j['descripcion']),
          etiqueta: ttkTexto(j['etiqueta']),
          codGanador: ttkBigInt(j['codGanador']),
          codCarton: ttkBigInt(j['codCarton']),
          nroCarton: ttkIntN(j['nroCarton']),
          codEmpleado: ttkBigInt(j['codEmpleado']),
          nombreTitular: ttkTextoN(j['nombreTitular']),
          entregado: ttkBool(j['entregado']),
          fechaEntrega: ttkFecha(j['fechaEntrega']),
          fechaAsignacion: ttkFecha(j['fechaAsignacion']),
          observacion: ttkTextoN(j['observacion']),
          puedeEditar: ttkBool(j['puedeEditar']),
          puedeQuitar: ttkBool(j['puedeQuitar']),
          puedeAsignar: ttkBool(j['puedeAsignar']),
          puedeLiberar: ttkBool(j['puedeLiberar']),
          puedeEntregar: ttkBool(j['puedeEntregar']),
        ),
      );

  factory TtkBingoPremioModel.fromEntity(TtkBingoPremioEntity e) =>
      TtkBingoPremioModel(e);

  TtkBingoPremioEntity toEntity() => entidad;

  Map<String, dynamic> toJson() => ttkCuerpo({
    'codPremio': entidad.codPremio,
    'codJuego': entidad.codJuego,
    'descripcion': entidad.descripcion ?? '',
  });
}
