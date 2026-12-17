class SolicitudPermisoEntity {
  final int? codSolicitud;
  final int codEmpleado;
  final int codRelEmplEmpr;
  final String tipoPermiso;
  final DateTime desde;
  final DateTime hasta;
  final String motivo;
  final double cantidadDias;
  final int estado;
  final int audUsuarioI;
  // ── Auxiliares (vienen del listado de pendientes) ──
  final String? nombreEmpleado;
  final String? cargoEmpleado;
  final String? sucursalEmpleado;
  final DateTime? fechaSolicitud;
  final String? pasoActual;
  final int? codPermiso;
  final String? autorizador;
  final double? diasDisponibles;
  final String? diasDisponiblesTxt;
  final String? motivoRechazo;
  final String? fechasTxt;

  // ── Auxiliares para previsualizar saldo (acción 'C') ──────────
  final double? diasSolicitados;
  final String? diasSolicitadosTxt;
  final double? saldoRestante;
  final String? saldoRestanteTxt;
  final double? saldoActualBase;
  final String? saldoActualBaseTxt;

  // ── Solicitud imprevista (pedida sin anticipación) ──
  // La regla y los textos viven en SQL (f_SolVac_Imprevisto): el texto ya
  // viene redactado para quien lo ve (empleado, RRHH o historial).
  final bool esImprevista;
  final String? avisoImprevisto;

  /// Cuándo se creó la solicitud, `dd/mm/aaaa hh:mm`. No cambia al modificarla.
  final String? fechaSolicitudTxt;

  SolicitudPermisoEntity({
    required this.codEmpleado,
    required this.codRelEmplEmpr,
    required this.tipoPermiso,
    required this.desde,
    required this.hasta,
    required this.motivo,
    required this.cantidadDias,
    required this.estado,
    required this.audUsuarioI,
    this.codSolicitud,
    this.nombreEmpleado,
    this.cargoEmpleado,
    this.sucursalEmpleado,
    this.fechaSolicitud,
    this.pasoActual,
    this.codPermiso,
    this.autorizador,
    this.diasDisponibles,
    this.diasDisponiblesTxt,
    this.motivoRechazo,
    this.fechasTxt,
    this.diasSolicitados,
    this.diasSolicitadosTxt,
    this.saldoRestante,
    this.saldoRestanteTxt,
    this.saldoActualBase,
    this.saldoActualBaseTxt,
    this.esImprevista = false,
    this.avisoImprevisto,
    this.fechaSolicitudTxt,
  });
}
