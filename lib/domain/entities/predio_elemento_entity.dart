/// Un elemento asignado a un predio con su vigencia (`tlmp_PredioElemento`).
/// Las fechas son `yyyy-MM-dd` tal como llegan; [fechaFin] null = sin fin.
class PredioElementoEntity {
  final BigInt? idPredioElemento;
  final BigInt idPredio;
  final BigInt idElemento;
  final String fechaInicio;
  final String? fechaFin;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final String nombreElemento;

  const PredioElementoEntity({
    this.idPredioElemento,
    required this.idPredio,
    required this.idElemento,
    required this.fechaInicio,
    this.fechaFin,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.nombreElemento = '',
  });

  bool get activo => estado == 1;
}
