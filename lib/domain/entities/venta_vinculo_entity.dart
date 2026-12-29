/// Un ejecutivo comercial: usuario, vendedor de SAP y la ciudad con la que pide.
/// El mismo tipo sirve para un vendedor suelto (listado de vendedores): ahí solo
/// vienen [idVendedor], [nomVenSAP] y los códigos por empresa.
class VentaVinculoEntity {
  final int? idVU;
  final int codUsuario;
  final String login;
  final int idVendedor;
  final String nomVenSAP;
  final int? codCiudad;
  final String nomCiudad;
  final int? codVenIMPEXPAP;
  final int? codVenESPPAPEL;
  final int? codVenPRODPAP;

  const VentaVinculoEntity({
    this.idVU,
    this.codUsuario = 0,
    this.login = '',
    required this.idVendedor,
    required this.nomVenSAP,
    this.codCiudad,
    this.nomCiudad = '',
    this.codVenIMPEXPAP,
    this.codVenESPPAPEL,
    this.codVenPRODPAP,
  });
}
