/// Si la orden de un pedido ya se facturó en SAP.
class VentaFacturaEntity {
  static const sinOrden = 'SIN_ORDEN';
  static const sinFactura = 'SIN_FACTURA';
  static const enProceso = 'EN_PROCESO';
  static const facturada = 'FACTURADA';

  /// [sinOrden], [sinFactura], [enProceso] (factura sin documento electrónico) o [facturada].
  final String estado;
  final List<VentaFacturaDoc> facturas;

  const VentaFacturaEntity({required this.estado, this.facturas = const []});
}

class VentaFacturaDoc {
  final int? docNum;

  /// Número de factura impreso (`NumAtCard`).
  final String nroFactura;
  final String fecha;
  final bool conDocumento;

  /// Enlace al documento electrónico (`U_B_path`); vacío si aún no hay.
  final String urlDocumento;

  const VentaFacturaDoc({
    this.docNum,
    this.nroFactura = '',
    this.fecha = '',
    this.conDocumento = false,
    this.urlDocumento = '',
  });
}
