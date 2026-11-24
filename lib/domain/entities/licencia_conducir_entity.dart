class LicenciaConducirEntity {
  final int codLicencia;
  final int codPersona;
  final String categoria;
  final DateTime fechaCaducidad;
  final int audUsuario;

  /// Calculado por el servidor (p_list_Licencia) con su propia fecha: el
  /// cliente no compara contra el reloj del dispositivo.
  final bool esVencida;

  LicenciaConducirEntity({
    required this.codLicencia,
    required this.codPersona,
    required this.categoria,
    required this.fechaCaducidad,
    required this.audUsuario,
    this.esVencida = false,
  });
}
