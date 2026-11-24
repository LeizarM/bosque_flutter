class AguinaldoEntity {
  final int codAguinaldo;
  final int gestion;
  final String tipo;
  final DateTime? fechaEjecucion;
  final String estado;
  final int codEmpresa;
  final String empresa;
  final int codSeguro;
  final String caja;
  final int totalEmpleados;
  final double totalLiquido;
  final double totalAguinaldo;
  final double totalGanado;

  // Paginación y utilitarios
  final int fila;
  final int totalRegistros;
  final int totalPaginas;

  AguinaldoEntity({
    required this.codAguinaldo,
    required this.gestion,
    required this.tipo,
    this.fechaEjecucion,
    required this.estado,
    required this.codEmpresa,
    required this.empresa,
    required this.codSeguro,
    required this.caja,
    required this.totalEmpleados,
    required this.totalLiquido,
    required this.totalAguinaldo,
    required this.totalGanado,
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
  });
}
