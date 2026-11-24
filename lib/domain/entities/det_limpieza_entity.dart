/// La marca de un elemento dentro de una limpieza (`tlmp_DetLimpieza`).
/// En `obtener-marcacion` los elementos sin marca llegan con [limpiado] false.
class DetLimpiezaEntity {
  final BigInt? idDetLimpieza;
  final BigInt? idLimpieza;
  final BigInt idElemento;
  final bool limpiado;
  final BigInt? codEmpleado;
  final BigInt? idBitTarea;
  final String? fechaMarcado;
  final String? obs;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombreElemento;

  const DetLimpiezaEntity({
    this.idDetLimpieza,
    this.idLimpieza,
    required this.idElemento,
    this.limpiado = false,
    this.codEmpleado,
    this.idBitTarea,
    this.fechaMarcado,
    this.obs,
    this.audUsuario,
    this.audFecha,
    this.nombreElemento = '',
  });
}
