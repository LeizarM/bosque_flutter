class SolicitudChoferEntity {
  final int idSolicitud;
  final DateTime fechaSolicitud;
  final String motivo;
  final int codEmpSoli;
  final String cargo;
  final int estado;
  final int idCocheSol;
  final int idES;
  final int requiereChofer;
  final int audUsuario;
  final String fechaSolicitudCad;
  final String estadoCad;
  final int codSucursal;
  final String coche;

  /// 1 si el coche se puede solicitar; 0 si está prestado, en ruta o inactivo.
  final int disponible;

  /// Por qué no está disponible (vacío si lo está).
  final String motivoCoche;

  /// Quién lo tiene ahora (chofer en ruta o solicitante del préstamo); vacío si está libre.
  final String usuarioCoche;

  /// «Mis solicitudes»: quién la registró (solo si fue otra persona) y a nombre de quién está.
  final String registradoPor;
  final String solicitante;

  SolicitudChoferEntity({
    required this.idSolicitud,
    required this.fechaSolicitud,
    required this.motivo,
    required this.codEmpSoli,
    required this.cargo,
    required this.estado,
    required this.idCocheSol,
    required this.idES,
    required this.requiereChofer,
    required this.audUsuario,
    required this.fechaSolicitudCad,
    required this.estadoCad,
    required this.codSucursal,
    required this.coche,
    this.disponible = 1,
    this.motivoCoche = '',
    this.usuarioCoche = '',
    this.registradoPor = '',
    this.solicitante = '',
  });
}
