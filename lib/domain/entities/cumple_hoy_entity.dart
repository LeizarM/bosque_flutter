/// Un empleado activo que cumple años hoy. El día de referencia (el del
/// servidor), la edad y el [mensaje] los calcula SQL (p_list_Empleado 'W1').
class CumpleHoyEntity {
  final int codEmpleado;
  final String nombreCompleto;
  final String sucursal;
  final int edad;

  /// "NOMBRE de la Agencia: SUCURSAL cumple N años"
  final String mensaje;

  const CumpleHoyEntity({
    required this.codEmpleado,
    required this.nombreCompleto,
    required this.sucursal,
    required this.edad,
    required this.mensaje,
  });
}
