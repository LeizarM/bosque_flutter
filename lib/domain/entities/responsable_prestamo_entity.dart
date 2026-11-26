/// Quien aprueba y/o entrega y recibe coches (tabla tpre_Responsable).
class ResponsablePrestamoEntity {
  final int idResp;
  final int codEmpleado;
  final String nombreCompleto;
  final bool puedeAprobar;
  final bool puedeEntregar;

  /// Solo en la lista de gerentes: su cargo vigente.
  final String cargo;

  const ResponsablePrestamoEntity({
    required this.idResp,
    required this.codEmpleado,
    required this.nombreCompleto,
    required this.puedeAprobar,
    required this.puedeEntregar,
    this.cargo = '',
  });
}
