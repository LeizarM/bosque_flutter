/// Una fila del historial de préstamos entre fechas. Las fechas llegan ya como texto.
class HistorialPrestamoEntity {
  final int idSolicitud;
  final String fechaSolicitud;
  final String solicitante;
  final String cargo;
  final String coche;
  final String motivo;
  final String estado;
  final String fechaEntrega;
  final String fechaDevolucion;
  final double kilometrajeEntrega;
  final double kilometrajeRecepcion;
  final String entregadoPor;
  final String registradoPor;
  final String sucursal;

  const HistorialPrestamoEntity({
    required this.idSolicitud,
    required this.fechaSolicitud,
    required this.solicitante,
    required this.cargo,
    required this.coche,
    required this.motivo,
    required this.estado,
    required this.fechaEntrega,
    required this.fechaDevolucion,
    required this.kilometrajeEntrega,
    required this.kilometrajeRecepcion,
    required this.entregadoPor,
    required this.registradoPor,
    this.sucursal = '',
  });

  /// Km recorridos; null si el coche aún no se devolvió.
  double? get kmRecorridos =>
      kilometrajeRecepcion > 0 ? kilometrajeRecepcion - kilometrajeEntrega : null;
}
