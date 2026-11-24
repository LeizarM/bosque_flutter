/// Un predio a limpiar (`tlmp_Predio`). [nombreSucursal] es de solo lectura.
class PredioEntity {
  final BigInt? idPredio;
  final BigInt codSucursal;
  final String nombre;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombreSucursal;

  const PredioEntity({
    this.idPredio,
    required this.codSucursal,
    required this.nombre,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
    this.nombreSucursal = '',
  });

  bool get activo => estado == 1;
}
