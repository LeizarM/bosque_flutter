import 'dart:typed_data';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:dio/dio.dart';
import 'package:bosque_flutter/data/models/aguinaldo_model.dart';
import 'package:bosque_flutter/data/models/aguinaldo_detalle_model.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';
import 'package:bosque_flutter/domain/repositories/aguinaldo_repository.dart';

class AguinaldoImpl extends BaseApiRepository implements AguinaldoRepository {
  final Dio _dio = DioClient.getInstance();

  @override
  Future<List<AguinaldoEntity>> listarAguinaldo({
    required int pagina,
    required int tamanoPagina,
    int? codEmpresa,
    String? estado,
    int? gestion,
    String? tipo,
  }) async {
    final modelos = await postAndReturnList<AguinaldoModel>(
      endpoint: AppConstants.aguinaldoListarAguinaldo,
      data: {
        'pagina': pagina,
        'tamanoPagina': tamanoPagina,
        'codEmpresa': codEmpresa,
        'estado': estado,
        'gestion': gestion,
        'tipo': tipo,
      },
      fromJson: (json) => AguinaldoModel.fromJson(json),
    );
    return modelos.map((e) => e.toEntity()).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> listarGestiones() async {
    return await postAndReturnList<Map<String, dynamic>>(
      endpoint: AppConstants.aguinaldoListarGestiones,
      data: {},
      fromJson: (json) => Map<String, dynamic>.from(json),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> listarTipos({int? gestion}) async {
    return await postAndReturnList<Map<String, dynamic>>(
      endpoint: AppConstants.aguinaldoListarTipos,
      data: gestion != null ? {'gestion': gestion} : {},
      fromJson: (json) => Map<String, dynamic>.from(json),
    );
  }

  @override
  Future<List<AguinaldoDetalleEntity>> listarAguinaldoDetalle({
    required int pagina,
    required int tamanoPagina,
    required int codAguinaldo,
    String? search,
  }) async {
    final modelos = await postAndReturnList<AguinaldoDetalleModel>(
      endpoint: AppConstants.aguinaldoListarDetalle,
      data: {
        'pagina': pagina,
        'tamanoPagina': tamanoPagina,
        'codAguinaldo': codAguinaldo,
        'search': search,
      },
      fromJson: (json) => AguinaldoDetalleModel.fromJson(json),
    );
    return modelos.map((e) => e.toEntity()).toList();
  }

  @override
  Future<AguinaldoResponse> generarAguinaldo({
    required int gestion,
    required String tipo,
    required int audUsuarioI,
  }) async {
    final responseMap = await postAndReturnFullResponse<AguinaldoResponse>(
      endpoint: AppConstants.aguinaldoGenerar,
      data: {'gestion': gestion, 'tipo': tipo, 'audUsuarioI': audUsuarioI},
      fromJson: (json) => AguinaldoResponse.fromJson(json),
    );
    return responseMap;
  }

  @override
  Future<AguinaldoResponse> ejecutarAguinaldo({
    required int gestion,
    required String tipo,
    bool soloValidar = false,
    int? audUsuarioI,
  }) async {
    final responseMap = await postAndReturnFullResponse<AguinaldoResponse>(
      endpoint: AppConstants.aguinaldoEjecutar,
      data: {
        'gestion': gestion,
        'tipo': tipo,
        'soloValidar': soloValidar,
        if (audUsuarioI != null) 'audUsuarioI': audUsuarioI,
      },
      fromJson: (json) => AguinaldoResponse.fromJson(json),
    );
    return responseMap;
  }

  @override
  Future<AguinaldoResponse> abmDetalle({
    required Map<String, dynamic> datos,
  }) async {
    final responseMap = await postAndReturnFullResponse<AguinaldoResponse>(
      endpoint: AppConstants.aguinaldoAbmDetalle,
      data: datos,
      fromJson: (json) => AguinaldoResponse.fromJson(json),
    );
    return responseMap;
  }

  @override
  Future<Uint8List> descargarExcelAguinaldo({required int codAguinaldo}) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoExcel}',
      data: {'codAguinaldo': codAguinaldo},
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar el Excel de Aguinaldo');
    }
  }

  @override
  Future<Uint8List> descargarBoletaAguinaldo({
    required int codAguinaldo,
    int? codEmpleado,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoPdfBoleta}',
      data: {
        'codAguinaldo': codAguinaldo,
        if (codEmpleado != null) 'codEmpleado': codEmpleado,
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar la boleta de pago de aguinaldo');
    }
  }

  @override
  Future<Uint8List> descargarPlanillaAguinaldo({
    required int codAguinaldo,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoPdfPlanilla}',
      data: {'codAguinaldo': codAguinaldo},
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar la planilla de aguinaldo');
    }
  }

  @override
  Future<Uint8List> descargarPlanillaAguinaldoInterno({
    required int codAguinaldo,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoPdfPlanillaInterno}',
      data: {'codAguinaldo': codAguinaldo},
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar la planilla de aguinaldo interna');
    }
  }

  @override
  Future<Uint8List> descargarPdfDescuentosAguinaldo({
    int? codAguinaldo,
    int? gestion,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoPdfDescuentos}',
      data: {
        if (codAguinaldo != null) 'codAguinaldo': codAguinaldo,
        if (gestion != null) 'gestion': gestion,
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar el reporte de descuentos de aguinaldo (PDF)');
    }
  }

  @override
  Future<Uint8List> descargarPdfEstimadoPagoAguinaldo({
    required int gestion,
    String? tipo,
  }) async {
    final response = await _dio.post(
      '${AppConstants.baseUrl}${AppConstants.aguinaldoPdfEstimadoPago}',
      data: {
        'gestion': gestion,
        if (tipo != null && tipo.isNotEmpty) 'tipo': tipo,
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar el estimado de pago de aguinaldo');
    }
  }
}
