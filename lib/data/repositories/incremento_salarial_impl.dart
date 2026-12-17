import 'dart:typed_data';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:dio/dio.dart';

class IncrementoSalarialImpl extends BaseApiRepository {
  final Dio _dio = DioClient.getInstance();

  Future<IncrementoParametrosEntity> obtenerParametros() async {
    final result = await postAndReturnObject<IncrementoParametrosEntity>(
      endpoint: AppConstants.incSalarialParametros,
      data: {},
      fromJson: (json) => IncrementoParametrosEntity.fromJson(json),
    );
    return result ??
        IncrementoParametrosEntity(
          smnActual: 2500.0,
          gestionActual: DateTime.now().year,
        );
  }

  Future<List<SimulacionHaberEntity>> simularIncremento({
    required double porcentaje,
    required double smnNuevo,
    int? codEmpresa,
    int? codSeguro,
    String? search,
  }) async {
    return await postAndReturnList<SimulacionHaberEntity>(
      endpoint: AppConstants.incSalarialSimular,
      data: {
        'porcentaje': porcentaje,
        'smnNuevo': smnNuevo,
        if (codEmpresa != null) 'codEmpresa': codEmpresa,
        if (codSeguro != null) 'codSeguro': codSeguro,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      fromJson: (json) => SimulacionHaberEntity.fromJson(json),
    );
  }

  Future<IncrementoSpResponse> aplicarIncremento({
    required int gestion,
    required double porcentaje,
    required double smnNuevo,
    required bool actualizarSmn,
    String? observacion,
    required String xmlEmpleados,
    required int audUsuarioI,
  }) async {
    return await postAndReturnFullResponse<IncrementoSpResponse>(
      endpoint: AppConstants.incSalarialAplicar,
      data: {
        'gestion': gestion,
        'porcentaje': porcentaje,
        'smnNuevo': smnNuevo,
        'actualizarSmn': actualizarSmn,
        if (observacion != null && observacion.trim().isNotEmpty)
          'observacion': observacion.trim(),
        'xmlEmpleados': xmlEmpleados,
        'audUsuarioI': audUsuarioI,
      },
      fromJson: (json) => IncrementoSpResponse.fromJson(json),
    );
  }

  Future<List<HistorialIncrementoEntity>> listarHistorialIncremento({
    int? gestion,
  }) async {
    return await postAndReturnList<HistorialIncrementoEntity>(
      endpoint: AppConstants.incSalarialListarHistorial,
      data: {if (gestion != null) 'gestion': gestion},
      fromJson: (json) => HistorialIncrementoEntity.fromJson(json),
    );
  }

  Future<List<HistorialIncrementoDetalleEntity>> listarDetalleIncremento({
    required int codIncremento,
  }) async {
    return await postAndReturnList<HistorialIncrementoDetalleEntity>(
      endpoint: AppConstants.incSalarialListarDetalleHistorial,
      data: {'codIncremento': codIncremento},
      fromJson: (json) => HistorialIncrementoDetalleEntity.fromJson(json),
    );
  }

  Future<List<PlanillaRetroactivoEntity>> listarPlanillaRetroactivo({
    required int pagina,
    required int tamanoPagina,
    int? gestion,
    int? codEmpresa,
    int? codSeguro,
    String? estado,
  }) async {
    return await postAndReturnList<PlanillaRetroactivoEntity>(
      endpoint: AppConstants.incSalarialListarPlanillaRetro,
      data: {
        'pagina': pagina,
        'tamanoPagina': tamanoPagina,
        if (gestion != null) 'gestion': gestion,
        if (codEmpresa != null) 'codEmpresa': codEmpresa,
        if (codSeguro != null) 'codSeguro': codSeguro,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
      },
      fromJson: (json) => PlanillaRetroactivoEntity.fromJson(json),
    );
  }

  Future<List<PlanillaRetroactivoDetalleEntity>>
  listarPlanillaRetroactivoDetalle({
    required int pagina,
    required int tamanoPagina,
    required int codPlanillaRetro,
    String? search,
  }) async {
    return await postAndReturnList<PlanillaRetroactivoDetalleEntity>(
      endpoint: AppConstants.incSalarialListarPlanillaRetroDet,
      data: {
        'pagina': pagina,
        'tamanoPagina': tamanoPagina,
        'codPlanillaRetro': codPlanillaRetro,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      fromJson: (json) => PlanillaRetroactivoDetalleEntity.fromJson(json),
    );
  }

  /// Empleados de la planilla de la gestión que quedan fuera de los archivos
  /// del banco por no tener cuenta bancaria activa (ACCION 'D', @soloSinCuenta).
  Future<List<PlanillaRetroactivoDetalleEntity>> listarSinCuentaBancaria({
    required int gestion,
  }) async {
    return await postAndReturnList<PlanillaRetroactivoDetalleEntity>(
      endpoint: AppConstants.incSalarialListarPlanillaRetroDet,
      data: {
        'gestion': gestion,
        'soloSinCuenta': true,
        'pagina': 1,
        'tamanoPagina': 1000,
      },
      fromJson: (json) => PlanillaRetroactivoDetalleEntity.fromJson(json),
    );
  }

  /// Devuelve la fila al cálculo automático (el SP regenera la planilla).
  Future<IncrementoSpResponse> quitarAjusteRetroactivo({
    required int codPlanillaRetroDet,
    required int audUsuarioI,
  }) async {
    return await postAndReturnFullResponse<IncrementoSpResponse>(
      endpoint: AppConstants.incSalarialEditarDetalleRetro,
      data: {
        'codPlanillaRetroDet': codPlanillaRetroDet,
        'quitarAjuste': true,
        'audUsuarioI': audUsuarioI,
      },
      fromJson: (json) => IncrementoSpResponse.fromJson(json),
    );
  }

  /// El SP (ACCION 'G') toma el % y los SMN del incremento aplicado en la
  /// gestión (tpl_incrementoSalarial); no se envían desde la app.
  Future<IncrementoSpResponse> generarPlanillaRetroactivo({
    required int gestion,
    required int audUsuarioI,
  }) async {
    return await postAndReturnFullResponse<IncrementoSpResponse>(
      endpoint: AppConstants.incSalarialGenerarPlanillaRetro,
      data: {'gestion': gestion, 'audUsuarioI': audUsuarioI},
      fromJson: (json) => IncrementoSpResponse.fromJson(json),
    );
  }

  Future<IncrementoSpResponse> editarDetalleRetroactivo({
    required int codPlanillaRetroDet,
    required int codPlanillaRetro,
    required int codEmpleado,
    required double hbEnero,
    required double baEnero,
    required double hbFebrero,
    required double baFebrero,
    required double hbMarzo,
    required double baMarzo,
    required double hbAbril,
    required double baAbril,
    required double otrosDescuentos,
    required int audUsuarioI,
  }) async {
    return await postAndReturnFullResponse<IncrementoSpResponse>(
      endpoint: AppConstants.incSalarialEditarDetalleRetro,
      data: {
        'codPlanillaRetroDet': codPlanillaRetroDet,
        'codPlanillaRetro': codPlanillaRetro,
        'codEmpleado': codEmpleado,
        'hbEnero': hbEnero,
        'baEnero': baEnero,
        'hbFebrero': hbFebrero,
        'baFebrero': baFebrero,
        'hbMarzo': hbMarzo,
        'baMarzo': baMarzo,
        'hbAbril': hbAbril,
        'baAbril': baAbril,
        'otrosDescuentos': otrosDescuentos,
        'audUsuarioI': audUsuarioI,
      },
      fromJson: (json) => IncrementoSpResponse.fromJson(json),
    );
  }

  Future<IncrementoSpResponse> ejecutarPlanillaRetroactivo({
    required int gestion,
    required bool actualizarSmn,
    bool soloValidar = false,
    required int audUsuarioI,
  }) async {
    return await postAndReturnFullResponse<IncrementoSpResponse>(
      endpoint: AppConstants.incSalarialEjecutarPlanillaRetro,
      data: {
        'gestion': gestion,
        'actualizarSmn': actualizarSmn,
        'soloValidar': soloValidar,
        'audUsuarioI': audUsuarioI,
      },
      fromJson: (json) => IncrementoSpResponse.fromJson(json),
    );
  }

  Future<Uint8List> descargarPdfPlanillaRetroactivo({
    int? codPlanillaRetro,
    int? gestion,
    int? codEmpresa,
    int? codSeguro,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.incSalarialPdfPlanillaRetro}',
      data: {
        if (codPlanillaRetro != null) 'codPlanillaRetro': codPlanillaRetro,
        if (gestion != null) 'gestion': gestion,
        if (codEmpresa != null) 'codEmpresa': codEmpresa,
        if (codSeguro != null) 'codSeguro': codSeguro,
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo generar el PDF de la Planilla Retroactiva.');
    }
  }

  Future<Uint8List> descargarExcelPlanillaRetroactivo({
    int? codPlanillaRetro,
    int? gestion,
    int? codEmpresa,
    int? codSeguro,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.incSalarialExcelPlanillaRetro}',
      data: {
        if (codPlanillaRetro != null) 'codPlanillaRetro': codPlanillaRetro,
        if (gestion != null) 'gestion': gestion,
        if (codEmpresa != null) 'codEmpresa': codEmpresa,
        if (codSeguro != null) 'codSeguro': codSeguro,
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception(
        'No se pudo descargar el Excel de la Planilla Retroactiva.',
      );
    }
  }
}
