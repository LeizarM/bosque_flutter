import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/data/models/estado_chofer_model.dart';
import 'package:bosque_flutter/data/models/historial_prestamo_model.dart';
import 'package:bosque_flutter/data/models/prestamo_chofer_model.dart';
import 'package:bosque_flutter/data/models/responsable_prestamo_model.dart';
import 'package:bosque_flutter/data/models/solicitud_chofer_model.dart';
import 'package:bosque_flutter/data/models/tipo_solicitud_model.dart';
import 'package:bosque_flutter/domain/entities/estado_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/historial_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_solicitud_entity.dart';
import 'package:bosque_flutter/domain/repositories/prestamo_vehiculos_repository.dart';

/// Si el backend rechaza una regla de negocio (coche no disponible, sin permiso, km menor)
/// responde 400 con el motivo; [BaseApiRepository] lo deja como `Exception(motivo)` para
/// que la pantalla lo muestre tal cual.
class PrestamoVehiculosImpl extends BaseApiRepository
    implements PrestamoVehiculosRepository {
  @override
  Future<bool> actualizarSolicitud(SolicitudChoferEntity mb) async {
    // Sin las fechas: las pone el backend.
    final data =
        SolicitudChoferModel.fromEntity(mb).toJson()
          ..remove('fechaSolicitud')
          ..remove('fechaSolicitudCad');

    await postAndReturnId(
      endpoint: AppConstants.preActualizarSolicitud,
      data: data,
      errorMessage: 'No se pudo actualizar la solicitud',
    );
    return true;
  }

  @override
  Future<List<EstadoChoferEntity>> lstEstados() async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preEstados,
      fromJson: EstadoChoferModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<PrestamoChoferEntity>> lstSolicitudesPretamos(
    int codSucursal,
    int codEmpEntregadoPor,
  ) async {
    // El empleado que consulta lo toma el backend del token; se manda por compatibilidad.
    final items = await postAndReturnList(
      endpoint: AppConstants.preListarSolicitudesPrestamos,
      data: {
        'codSucursal': codSucursal,
        'codEmpEntregadoPor': codEmpEntregadoPor,
      },
      fromJson: PrestamoChoferModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<TipoSolicitudEntity>> lstTipoSolicitudes() async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preTipoSolicitudes,
      fromJson: TipoSolicitudModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<SolicitudChoferEntity>> obtainCoches() async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preCoches,
      fromJson: SolicitudChoferModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<SolicitudChoferEntity>> obtainSolicitudes(int codEmpleado) async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preSolicitudesXEmp,
      data: {'codEmpSoli': codEmpleado},
      fromJson: SolicitudChoferModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<bool> registerPrestamo(PrestamoChoferEntity mb) async {
    // Sin las fechas: las calcula el backend (un "" no deserializa a Date).
    final data =
        PrestamoChoferModel.fromEntity(mb).toJson()
          ..remove('fechaEntrega')
          ..remove('fechaSolicitud');

    await postAndReturnId(
      endpoint: AppConstants.preRegistrarPrestamo,
      data: data,
      errorMessage: 'No se pudo registrar el préstamo',
    );
    return true;
  }

  @override
  Future<bool> registerSolicitudChofer(SolicitudChoferEntity mb) async {
    final data =
        SolicitudChoferModel.fromEntity(mb).toJson()
          ..remove('fechaSolicitud')
          ..remove('fechaSolicitudCad');

    await postAndReturnId(
      endpoint: AppConstants.preRegister,
      data: data,
      errorMessage: 'No se pudo registrar la solicitud',
    );
    return true;
  }

  @override
  Future<ResponsablePrestamoEntity> misPermisos() async {
    final model = await postAndReturnObject(
      endpoint: AppConstants.preMisPermisos,
      data: {},
      fromJson: ResponsablePrestamoModel.fromJson,
    );
    return (model ??
            const ResponsablePrestamoModel(
              idResp: 0,
              codEmpleado: 0,
              nombreCompleto: '',
              puedeAprobar: 0,
              puedeEntregar: 0,
            ))
        .toEntity();
  }

  @override
  Future<List<ResponsablePrestamoEntity>> lstResponsables() async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preResponsables,
      fromJson: ResponsablePrestamoModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<ResponsablePrestamoEntity>> lstGerentes() async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preGerentes,
      fromJson: ResponsablePrestamoModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<ResponsablePrestamoEntity>> lstCandidatos(String texto) async {
    final items = await postAndReturnList(
      endpoint: AppConstants.preResponsablesCandidatos,
      data: {'texto': texto},
      fromJson: ResponsablePrestamoModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }

  @override
  Future<void> registrarResponsable(ResponsablePrestamoEntity mb) async {
    await postAndReturnId(
      endpoint: AppConstants.preRegistroResponsable,
      data: ResponsablePrestamoModel.fromEntity(mb).toJson(),
      errorMessage: 'No se pudo guardar el responsable',
    );
  }

  @override
  Future<void> eliminarResponsable(int idResp) async {
    await postAndReturnId(
      endpoint: AppConstants.preEliminarResponsable,
      data: {'idResp': idResp},
      errorMessage: 'No se pudo quitar el responsable',
    );
  }

  @override
  Future<List<HistorialPrestamoEntity>> lstHistorial(
    int codSucursal,
    DateTime desde,
    DateTime hasta,
  ) async {
    String dia(DateTime d) => d.toIso8601String().substring(0, 10);
    final items = await postAndReturnList(
      endpoint: AppConstants.preHistorial,
      data: {
        'codSucursal': '$codSucursal',
        'fechaDesde': dia(desde),
        'fechaHasta': dia(hasta),
      },
      fromJson: HistorialPrestamoModel.fromJson,
    );
    return items.map((m) => m.toEntity()).toList();
  }
}
