/// Un pedido de venta de SAP (`tvta_Pedido`): orden (OV) u oferta (OF).
class VentaPedidoEntity {
  final BigInt idPedido;
  final int codEmpresa;
  final String tipoDoc;
  final String codCliente;
  final String datoCliente;
  final String razonSocial;
  final String estado;
  final BigInt? idPedidoBase;
  final BigInt? idPedidoOrden;
  final int? docNumSap;

  /// Número SAP de la oferta de origen (en una orden) y de la orden generada (en una oferta).
  final int? docNumBase;
  final int? docNumOrden;
  final String nombreSerie;
  final String? mensajeSap;
  final String obs;
  final int cantLineas;
  final double total;
  final String fecha;

  const VentaPedidoEntity({
    required this.idPedido,
    required this.codEmpresa,
    required this.tipoDoc,
    required this.codCliente,
    required this.datoCliente,
    this.razonSocial = '',
    required this.estado,
    this.idPedidoBase,
    this.idPedidoOrden,
    this.docNumSap,
    this.docNumBase,
    this.docNumOrden,
    this.nombreSerie = '',
    this.mensajeSap,
    this.obs = '',
    this.cantLineas = 0,
    this.total = 0,
    this.fecha = '',
  });

  bool get esOferta => tipoDoc == 'OF';

  /// Oferta ya en SAP y sin orden: es la que se imprime, modifica o aprueba.
  bool get ofertaAbierta =>
      esOferta && estado == 'ENV' && idPedidoOrden == null;

  /// Quedó a medias (error de envío o confirmado sin enviar).
  bool get pendienteDeEnvio => estado == 'ERR' || estado == 'PEN';
}
