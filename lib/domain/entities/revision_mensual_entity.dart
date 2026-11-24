/// Revisión mensual de un predio (`tlmp_RevisionMensual`). [estado]: 0
/// pendiente sin revisión, 1 aprobado, 2 observado. [esperados] y [cumplidos]
/// los calcula el servidor.
class RevisionMensualEntity {
  static const int pendiente = 0;
  static const int aprobado = 1;
  static const int observado = 2;

  final BigInt? idRevision;
  final BigInt idPredio;
  final int anio;
  final int mes;
  final BigInt? idBitTarea;
  final BigInt? codEmpleadoRevisor;
  final int esperados;
  final int cumplidos;
  final int estado;
  final String? obs;
  final String? fechaRevisado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final BigInt? codSucursal;
  final String nombreSucursal;

  const RevisionMensualEntity({
    this.idRevision,
    required this.idPredio,
    required this.anio,
    required this.mes,
    this.idBitTarea,
    this.codEmpleadoRevisor,
    this.esperados = 0,
    this.cumplidos = 0,
    this.estado = pendiente,
    this.obs,
    this.fechaRevisado,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.codSucursal,
    this.nombreSucursal = '',
  });

  /// Porcentaje cumplido; 0 si no se esperaba nada.
  double get porcentaje => esperados <= 0 ? 0 : cumplidos * 100 / esperados;
}
