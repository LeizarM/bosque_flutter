/// Un elemento limpiable (gradas, baños, oficinas...), `tlmp_Elemento`.
class ElementoEntity {
  final BigInt? idElemento;
  final String nombre;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;

  const ElementoEntity({
    this.idElemento,
    required this.nombre,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
  });

  bool get activo => estado == 1;
}
