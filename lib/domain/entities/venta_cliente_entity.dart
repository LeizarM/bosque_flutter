/// Un cliente de SAP para elegir a quién va el pedido.
class VentaClienteEntity {
  final String codCliente;
  final String datoCliente;
  final String razonSocial;
  final String nit;
  final String datoCiudad;
  final String esVigente;

  const VentaClienteEntity({
    required this.codCliente,
    required this.datoCliente,
    required this.razonSocial,
    required this.nit,
    required this.datoCiudad,
    required this.esVigente,
  });
}
