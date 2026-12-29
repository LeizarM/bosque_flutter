/// PRODUCTIVA PAPEL: sin precios ni stock en Bosque; precio y almacén se escriben a mano.
const int codEmpresaManual = 8;

/// Un artículo del catálogo local de una empresa sin precios ni stock en Bosque (PRODUCTIVA).
class VentaArticuloEntity {
  final String codArticulo;
  final String datoArt;
  final String unidadMedida;

  const VentaArticuloEntity({
    required this.codArticulo,
    required this.datoArt,
    this.unidadMedida = '',
  });
}
