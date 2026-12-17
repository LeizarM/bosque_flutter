import 'package:bosque_flutter/domain/entities/estado_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/historial_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_solicitud_entity.dart';

abstract class PrestamoVehiculosRepository {
  Future<bool> registerSolicitudChofer(SolicitudChoferEntity mb);

  Future<List<SolicitudChoferEntity>> obtainSolicitudes(int codEmpleado);

  Future<List<EstadoChoferEntity>> lstEstados();

  Future<bool> registerPrestamo(PrestamoChoferEntity mb);

  Future<List<SolicitudChoferEntity>> obtainCoches();

  Future<List<PrestamoChoferEntity>> lstSolicitudesPretamos(
    int codSucursal,
    int codEmpEntregadoPor,
  );

  Future<bool> actualizarSolicitud(SolicitudChoferEntity mb);

  Future<List<TipoSolicitudEntity>> lstTipoSolicitudes();

  /// Permisos del usuario actual; sin permisos si no es responsable.
  Future<ResponsablePrestamoEntity> misPermisos();

  Future<List<ResponsablePrestamoEntity>> lstResponsables();

  /// Gerentes vigentes con su cargo: el selector «a nombre de» de una solicitud de tipo gerente.
  Future<List<ResponsablePrestamoEntity>> lstGerentes();

  /// Empleados activos que aún no son responsables (mínimo 3 letras).
  Future<List<ResponsablePrestamoEntity>> lstCandidatos(String texto);

  /// Alta (idResp == 0) o cambio de permisos.
  Future<void> registrarResponsable(ResponsablePrestamoEntity mb);

  Future<void> eliminarResponsable(int idResp);

  /// Historial de la sucursal con fecha de solicitud entre [desde] y [hasta] (ambas inclusive).
  Future<List<HistorialPrestamoEntity>> lstHistorial(
    int codSucursal,
    DateTime desde,
    DateTime hasta,
  );
}
