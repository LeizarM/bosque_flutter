class PrestamoChoferEntity {
  final int idPrestamo;
  final int idCoche;
  final int idSolicitud;
  final int codSucursal;
  final DateTime fechaEntrega;
  final int codEmpChoferSolicitado;
  final int codEmpEntregadoPor;
  final double kilometrajeEntrega;
  final double kilometrajeRecepcion;
  final int nivelCombustibleEntrega;
  final int nivelCombustibleRecepcion;
  final int estadoLateralesEntrega;
  final int estadoInteriorEntrega;
  final int estadoDelanteraEntrega;
  final int estadoTraseraEntrega;
  final int estadoCapoteEntrega;
  final int estadoLateralRecepcion;
  final int estadoInteriorRecepcion;
  final int estadoDelanteraRecepcion;
  final int estadoTraseraRecepcion;
  final int estadoCapoteRecepcion;
  final int audUsuario;
  final String fechaSolicitud; // Cambiar de DateTime a String
  final String motivo;
  final String solicitante;
  final String cargo;
  final String coche;
  final String estadoDisponibilidad;
  final int requiereChofer;

  /// Por qué el coche no está disponible (vacío si lo está o si ya se entregó).
  final String motivoCoche;

  /// Permisos de quien consulta (tabla tpre_Responsable): 1 sí, 0 no.
  final int puedeAprobar;
  final int puedeEntregar;

  /// Quién la registró (solo si fue otra persona que el solicitante: un encargado por un gerente).
  final String registradoPor;

  /// 1 si quien consulta puede registrar la devolución: quien entrega y recibe, o el encargado o
  /// el gerente de una solicitud hecha a nombre de un gerente.
  final int puedeDevolver;

  final String estadoLateralesEntregaAux;
  final String estadoInteriorEntregaAux;
  final String estadoDelanteraEntregaAux;
  final String estadoTraseraEntregaAux;
  final String estadoCapoteEntregaAux;
  final String estadoLateralRecepcionAux;
  final String estadoInteriorRecepcionAux;
  final String estadoDelanteraRecepcionAux;
  final String estadoTraseraRecepcionAux;
  final String estadoCapoteRecepcionAux;

  PrestamoChoferEntity({
    required this.idPrestamo,
    required this.idCoche,
    required this.idSolicitud,
    required this.codSucursal,
    required this.fechaEntrega,
    required this.codEmpChoferSolicitado,
    required this.codEmpEntregadoPor,
    required this.kilometrajeEntrega,
    required this.kilometrajeRecepcion,
    required this.nivelCombustibleEntrega,
    required this.nivelCombustibleRecepcion,
    required this.estadoLateralesEntrega,
    required this.estadoInteriorEntrega,
    required this.estadoDelanteraEntrega,
    required this.estadoTraseraEntrega,
    required this.estadoCapoteEntrega,
    required this.estadoLateralRecepcion,
    required this.estadoInteriorRecepcion,
    required this.estadoDelanteraRecepcion,
    required this.estadoTraseraRecepcion,
    required this.estadoCapoteRecepcion,
    required this.audUsuario,
    required this.fechaSolicitud,
    required this.motivo,
    required this.solicitante,
    required this.cargo,
    required this.coche,
    required this.estadoDisponibilidad,
    required this.requiereChofer,
    required this.estadoLateralesEntregaAux,
    required this.estadoInteriorEntregaAux,
    required this.estadoDelanteraEntregaAux,
    required this.estadoTraseraEntregaAux,
    required this.estadoCapoteEntregaAux,
    required this.estadoLateralRecepcionAux,
    required this.estadoInteriorRecepcionAux,
    required this.estadoDelanteraRecepcionAux,
    required this.estadoTraseraRecepcionAux,
    required this.estadoCapoteRecepcionAux,
    this.motivoCoche = '',
    this.puedeAprobar = 0,
    this.puedeEntregar = 0,
    this.registradoPor = '',
    this.puedeDevolver = 0,
  });
}
