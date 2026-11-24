class AguinaldoDetalleEntity {
  final int codAguinaldo;
  final int codEmpleado;
  final String ciNumero;
  final String apellidos;
  final String nombres;
  final String nombreCompleto;
  final String nacionalidad;
  final DateTime? fechaNacimiento;
  final String sexo;
  final String cargo;
  final DateTime? fechaIngreso;
  final DateTime? fechaSalida;
  final bool esActivo;
  final int diasTrabajados;
  final double haberBasico;
  final double bAntiguedad;
  final double bonoAntiguedad;
  final double bProduccion;
  final double bonoProduccion;
  final double totalGanado;
  final double total;
  final double aguinaldo;
  final double liquido;
  final double descuento;
  final String? motivoDescuento;
  final double liquidoPagable;
  final double saldoPrestamo;

  final String? estadoAguinaldo;
  final int? gestion;
  final String? tipo;

  // Totales de resumen para pie de grilla
  final double totalHaberBasico;
  final double totalBonoAntiguedad;
  final double totalBonoProduccion;
  final double sumTotalGanado;
  final double totalAguinaldo;
  final double totalDescuento;
  final double totalLiquido;
  final double totalLiquidoPagable;

  // Paginación y utilitarios
  final int fila;
  final int totalRegistros;
  final int totalPaginas;

  // Validación de negocio
  final bool tieneError;
  final String? mensajeError;

  // Auditoría
  final int? audUsuario;
  final DateTime? audFecha;

  AguinaldoDetalleEntity({
    required this.codAguinaldo,
    required this.codEmpleado,
    required this.ciNumero,
    required this.apellidos,
    required this.nombres,
    required this.nombreCompleto,
    required this.nacionalidad,
    this.fechaNacimiento,
    required this.sexo,
    required this.cargo,
    this.fechaIngreso,
    this.fechaSalida,
    this.esActivo = true,
    required this.diasTrabajados,
    required this.haberBasico,
    required this.bAntiguedad,
    required this.bonoAntiguedad,
    required this.bProduccion,
    required this.bonoProduccion,
    required this.totalGanado,
    required this.total,
    required this.aguinaldo,
    required this.liquido,
    this.descuento = 0.0,
    this.motivoDescuento,
    double? liquidoPagable,
    this.saldoPrestamo = 0.0,
    this.estadoAguinaldo,
    this.gestion,
    this.tipo,
    required this.totalHaberBasico,
    required this.totalBonoAntiguedad,
    required this.totalBonoProduccion,
    required this.sumTotalGanado,
    required this.totalAguinaldo,
    this.totalDescuento = 0.0,
    required this.totalLiquido,
    double? totalLiquidoPagable,
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
    this.tieneError = false,
    this.mensajeError,
    this.audUsuario,
    this.audFecha,
  })  : liquidoPagable = liquidoPagable ?? (aguinaldo - (descuento)),
        totalLiquidoPagable =
            totalLiquidoPagable ?? (totalAguinaldo - totalDescuento);
}
