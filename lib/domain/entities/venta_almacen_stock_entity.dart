/// Un almacén de una ciudad con el stock que queda para pedir de un artículo.
class VentaAlmacenStockEntity {
  final String codAlmacenSap;
  final String almacen;
  final int disponible;
  final int reservado;
  final int disponibleNeto;

  const VentaAlmacenStockEntity({
    required this.codAlmacenSap,
    required this.almacen,
    required this.disponible,
    required this.reservado,
    required this.disponibleNeto,
  });
}
