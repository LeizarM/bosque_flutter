import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/data/models/det_limpieza_model.dart';
import 'package:bosque_flutter/data/models/elemento_model.dart';
import 'package:bosque_flutter/data/models/limpieza_model.dart';
import 'package:bosque_flutter/data/models/predio_elemento_model.dart';
import 'package:bosque_flutter/data/models/predio_model.dart';
import 'package:bosque_flutter/data/models/revision_mensual_model.dart';
import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';
import 'package:bosque_flutter/domain/repositories/limpieza_repository.dart';

/// Los filtros opcionales viajan solo si traen valor: el SP trata la ausencia
/// como «sin filtro» y un `0` filtraría por un id que no existe.
Map<String, dynamic> _filtros(Map<String, Object?> campos) => {
  for (final e in campos.entries)
    if (e.value != null)
      e.key: e.value is BigInt ? (e.value as BigInt).toInt() : e.value,
};

class LimpiezaImpl extends BaseApiRepository implements LimpiezaRepository {
  @override
  Future<List<PredioEntity>> misPredios() async {
    final r = await postAndReturnList<PredioModel>(
      endpoint: AppConstants.limpiezaMisPredios,
      fromJson: PredioModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<DetLimpiezaEntity>> obtenerMarcacion(BigInt idPredio) async {
    final r = await postAndReturnList<DetLimpiezaModel>(
      endpoint: AppConstants.limpiezaObtenerMarcacion,
      data: {'idPredio': idPredio.toInt()},
      fromJson: DetLimpiezaModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BigInt> marcarElemento({
    required BigInt idPredio,
    required BigInt idElemento,
    required bool limpiado,
    String? obs,
  }) => postAndReturnId(
    endpoint: AppConstants.limpiezaMarcarElemento,
    data: {
      'idPredio': idPredio.toInt(),
      'idElemento': idElemento.toInt(),
      'limpiado': limpiado,
      if (obs != null && obs.trim().isNotEmpty) 'obs': obs.trim(),
    },
    errorMessage: 'No se pudo registrar la limpieza',
  );

  @override
  Future<List<PredioEntity>> obtenerPredios({
    BigInt? idPredio,
    BigInt? codSucursal,
    int? estado,
  }) async {
    final r = await postAndReturnList<PredioModel>(
      endpoint: AppConstants.limpiezaObtenerPredios,
      data: _filtros({
        'idPredio': idPredio,
        'codSucursal': codSucursal,
        'estado': estado,
      }),
      fromJson: PredioModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BigInt> registrarPredio(PredioEntity predio) => postAndReturnId(
    endpoint: AppConstants.limpiezaRegistrarPredio,
    data: PredioModel.fromEntity(predio).toJson(),
    errorMessage: 'No se pudo guardar el predio',
  );

  @override
  Future<BigInt> eliminarPredio(BigInt idPredio) => postAndReturnId(
    endpoint: AppConstants.limpiezaEliminarPredio,
    data: {'idPredio': idPredio.toInt()},
    errorMessage: 'No se pudo eliminar el predio',
  );

  @override
  Future<List<ElementoEntity>> obtenerElementos({
    BigInt? idElemento,
    String? nombre,
    int? estado,
  }) async {
    final r = await postAndReturnList<ElementoModel>(
      endpoint: AppConstants.limpiezaObtenerElementos,
      data: _filtros({
        'idElemento': idElemento,
        'nombre': nombre,
        'estado': estado,
      }),
      fromJson: ElementoModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BigInt> registrarElemento(ElementoEntity elemento) => postAndReturnId(
    endpoint: AppConstants.limpiezaRegistrarElemento,
    data: ElementoModel.fromEntity(elemento).toJson(),
    errorMessage: 'No se pudo guardar el elemento',
  );

  @override
  Future<BigInt> eliminarElemento(BigInt idElemento) => postAndReturnId(
    endpoint: AppConstants.limpiezaEliminarElemento,
    data: {'idElemento': idElemento.toInt()},
    errorMessage: 'No se pudo eliminar el elemento',
  );

  @override
  Future<List<PredioElementoEntity>> obtenerPredioElementos({
    BigInt? idPredio,
    BigInt? idElemento,
    int? estado,
  }) async {
    final r = await postAndReturnList<PredioElementoModel>(
      endpoint: AppConstants.limpiezaObtenerPredioElementos,
      data: _filtros({
        'idPredio': idPredio,
        'idElemento': idElemento,
        'estado': estado,
      }),
      fromJson: PredioElementoModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BigInt> registrarPredioElemento(PredioElementoEntity e) =>
      postAndReturnId(
        endpoint: AppConstants.limpiezaRegistrarPredioElemento,
        data: PredioElementoModel.fromEntity(e).toJson(),
        errorMessage: 'No se pudo guardar el elemento del predio',
      );

  @override
  Future<BigInt> eliminarPredioElemento(BigInt idPredioElemento) =>
      postAndReturnId(
        endpoint: AppConstants.limpiezaEliminarPredioElemento,
        data: {'idPredioElemento': idPredioElemento.toInt()},
        errorMessage: 'No se pudo quitar el elemento del predio',
      );

  @override
  Future<List<RevisionMensualEntity>> resumenRevision({
    required int anio,
    required int mes,
    BigInt? codSucursal,
    BigInt? idPredio,
  }) async {
    final r = await postAndReturnList<RevisionMensualModel>(
      endpoint: AppConstants.limpiezaResumenRevision,
      data: {
        'anio': anio,
        'mes': mes,
        ..._filtros({'codSucursal': codSucursal, 'idPredio': idPredio}),
      },
      fromJson: RevisionMensualModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BigInt> registrarRevision({
    BigInt? idRevision,
    required BigInt idPredio,
    required int anio,
    required int mes,
    required int estado,
    String? obs,
    BigInt? idBitTarea,
  }) => postAndReturnId(
    endpoint: AppConstants.limpiezaRegistrarRevision,
    data:
        RevisionMensualModel(
          idRevision: idRevision,
          idPredio: idPredio,
          anio: anio,
          mes: mes,
          estado: estado,
          obs: (obs == null || obs.trim().isEmpty) ? null : obs.trim(),
          idBitTarea: idBitTarea,
        ).toJson(),
    errorMessage: 'No se pudo registrar la revisión',
  );

  @override
  Future<BigInt> eliminarRevision(BigInt idRevision) => postAndReturnId(
    endpoint: AppConstants.limpiezaEliminarRevision,
    data: {'idRevision': idRevision.toInt()},
    errorMessage: 'No se pudo eliminar la revisión',
  );

  @override
  Future<List<LimpiezaEntity>> obtenerLimpiezas({
    BigInt? idPredio,
    BigInt? codSucursal,
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    final r = await postAndReturnList<LimpiezaModel>(
      endpoint: AppConstants.limpiezaObtenerLimpiezas,
      data: _filtros({
        'idPredio': idPredio,
        'codSucursal': codSucursal,
        'fechaDesde': fechaDesde,
        'fechaHasta': fechaHasta,
      }),
      fromJson: LimpiezaModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<DetLimpiezaEntity>> obtenerDetalleLimpieza(
    BigInt idLimpieza,
  ) async {
    final r = await postAndReturnList<DetLimpiezaModel>(
      endpoint: AppConstants.limpiezaObtenerDetalleLimpieza,
      data: {'idLimpieza': idLimpieza.toInt()},
      fromJson: DetLimpiezaModel.fromJson,
    );
    return r.map((m) => m.toEntity()).toList();
  }
}
