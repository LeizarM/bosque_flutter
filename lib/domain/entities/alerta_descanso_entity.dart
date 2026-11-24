class AlertaDescansoEntity {
  final int fila;
  final int codEmpleado;
  final String nombreCompleto;
  final String empresa;
  final String inicioDescanso;
  final int diasDescanso;
  final String tiempoTranscurrido;
  final String estado;
  final String estadoAlerta;
  final String nivelAlerta;

  const AlertaDescansoEntity({
    this.fila = 0,
    this.codEmpleado = 0,
    required this.nombreCompleto,
    required this.empresa,
    required this.inicioDescanso,
    this.diasDescanso = 0,
    required this.tiempoTranscurrido,
    required this.estado,
    this.estadoAlerta = 'EN_DESCANSO',
    this.nivelAlerta = 'INFO',
  });

  /// Determina si supera los 2 meses de descanso (consultar con RRHH / Empresa sin asignar)
  bool get esCritico {
    final estadoLower = estado.toLowerCase();
    return estadoLower.contains('más') ||
        estadoLower.contains('mas') ||
        estadoLower.contains('rrhh') ||
        estadoLower.contains('asignar') ||
        estadoAlerta == 'SIN_ASIGNAR' ||
        nivelAlerta == 'CRITICO' ||
        diasDescanso > 60;
  }
}
