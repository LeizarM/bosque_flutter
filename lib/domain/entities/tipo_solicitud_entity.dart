class TipoSolicitudEntity {
  final int idES;
  final String descripcion;
  final int estado;
  final int audUsuario;

  /// 1 si este tipo se pide a nombre de un gerente (lo registra un encargado).
  final int paraGerente;

  TipoSolicitudEntity({
    required this.idES,
    required this.descripcion,
    required this.estado,
    required this.audUsuario,
    this.paraGerente = 0,
  });
}
