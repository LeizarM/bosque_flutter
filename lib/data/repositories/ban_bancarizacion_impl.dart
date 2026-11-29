import 'package:dio/dio.dart';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:bosque_flutter/data/models/ban_fila_model.dart';
import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';
import 'package:bosque_flutter/domain/repositories/ban_bancarizacion_repository.dart';
import 'package:bosque_flutter/domain/repositories/ban_errores.dart';

/// Bancarización contra `/bancarizacion`, con el mismo trato de respuestas que
/// Horas Extras: 204 es éxito sin filas, 403 y 400 llegan como [ErrorBan] con
/// el texto del servidor y el resto como `Exception` técnica.
class BanBancarizacionImpl extends BaseApiRepository
    implements BanBancarizacionRepository {
  /// El SP lee SAP por un servidor vinculado: un mes grande puede tardar más
  /// que los 30 s del cliente.
  static const Duration _espera = Duration(minutes: 3);

  @override
  Future<List<BanFilaEntity>> listar(
    BanReporte reporte,
    BanConsulta consulta,
  ) async {
    final Response<Object?> r;
    try {
      r = await dio.post<Object?>(
        _endpoint(reporte),
        data: {
          'baseDatos': consulta.baseDatos,
          'anio': consulta.anio,
          'mes': consulta.mes,
        },
        options: Options(receiveTimeout: _espera),
      );
    } on DioException catch (e) {
      final mensaje = DioClient.handleDioError(
        e,
        'No se pudo consultar la bancarización.',
      );
      throw switch (e.response?.statusCode) {
        403 => SinPermisoBan(mensaje),
        400 => NegocioBan(mensaje),
        _ => Exception(mensaje),
      };
    }
    if (r.statusCode == 204) return const [];
    final sobre = r.data;
    final filas = hexFilas(sobre is Map ? sobre['data'] : sobre);
    return [
      for (var i = 0; i < filas.length; i++)
        BanFilaModel.fromJson(reporte, i, filas[i]).toEntity(),
    ];
  }

  static String _endpoint(BanReporte reporte) => switch (reporte) {
    BanReporte.transacciones => AppConstants.banTransacciones,
    BanReporte.ventas => AppConstants.banVentas,
    BanReporte.compras => AppConstants.banCompras,
  };
}
