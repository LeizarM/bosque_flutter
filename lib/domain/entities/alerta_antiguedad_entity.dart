class AlertaAntiguedadEntity {
  final int fila;
  final int codEmpleado;
  final String nombreCompleto;
  final String ciNumero;
  final String nombreEmpresa;
  final String nombreCargo;
  final String nombreArea;
  final String fechaIngreso;
  final String fechaLimite5Anios;
  final String antiguedad;
  final int mesesAntiguedad;
  final int diasRestantes;
  final String tiempoRestante;
  final String estadoAlerta;
  final String nivelAlerta;

  const AlertaAntiguedadEntity({
    required this.fila,
    required this.codEmpleado,
    required this.nombreCompleto,
    required this.ciNumero,
    required this.nombreEmpresa,
    required this.nombreCargo,
    required this.nombreArea,
    required this.fechaIngreso,
    required this.fechaLimite5Anios,
    required this.antiguedad,
    required this.mesesAntiguedad,
    required this.diasRestantes,
    required this.tiempoRestante,
    required this.estadoAlerta,
    required this.nivelAlerta,
  });
}
