/// El documento que SAP creó o actualizó.
class VentaPedidoResultadoEntity {
  final BigInt idPedido;
  final int docEntrySap;
  final int docNumSap;

  const VentaPedidoResultadoEntity({
    required this.idPedido,
    required this.docEntrySap,
    required this.docNumSap,
  });
}
