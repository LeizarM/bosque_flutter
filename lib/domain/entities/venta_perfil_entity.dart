/// Si el usuario puede hacer pedidos de venta, con qué empresas y desde qué
/// ciudad. Lo decide el backend (ejecutivo comercial con vendedor de SAP).
class VentaPerfilEntity {
  final bool puedePedir;
  final bool admin;
  final List<int> empresas;

  /// Ciudad fija del ejecutivo (El Alto ya cuenta como La Paz); `null` para un
  /// administrador sin ciudad fija.
  final int? codCiudad;
  final String? nomCiudad;

  const VentaPerfilEntity({
    required this.puedePedir,
    required this.admin,
    required this.empresas,
    this.codCiudad,
    this.nomCiudad,
  });

  static const VentaPerfilEntity ninguno = VentaPerfilEntity(
    puedePedir: false,
    admin: false,
    empresas: [],
  );
}
