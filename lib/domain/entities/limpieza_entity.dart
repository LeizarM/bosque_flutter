/// La limpieza de un predio en un día (`tlmp_Limpieza`).
/// [nombrePredio] y [elementosLimpiados] son de solo lectura.
class LimpiezaEntity {
  final BigInt? idLimpieza;
  final BigInt idPredio;
  final String fecha;
  final String? obs;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final int elementosLimpiados;

  const LimpiezaEntity({
    this.idLimpieza,
    required this.idPredio,
    required this.fecha,
    this.obs,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.elementosLimpiados = 0,
  });
}
