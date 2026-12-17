/// Ganador confirmado de un juego. El encargado lo ve con su cartón; la sala,
/// solo con nombre y foto (codEmpleado; sin él es un invitado).
class TtkBingoGanadorEntity {
  final BigInt? codGanador;
  final BigInt? codJuego;
  final BigInt? codBingo;
  final int nroJuego;
  final String nombreJuego;
  final BigInt? codCarton;
  final int nroCarton;
  final BigInt? codEmpleado;
  final String? nombreEmpleado;
  final int? ordenBolillo;
  final int? nroBolillo;
  final bool puedeAnular;

  /// Ganó el desempate entre los confirmados del juego; los demás empataron.
  final bool ganoDesempate;
  final String? motivoDesempate;
  final DateTime? fechaDesempate;

  /// Premio que tiene (0/null: ninguno todavía) y si compite en un desempate.
  final BigInt? codPremio;
  final int? premioOrden;
  final String? premioTipo;
  final String? premioDescripcion;
  final bool empato;
  final bool sinPremio;
  final BigInt? audUsuario;
  final DateTime? audFecha;

  const TtkBingoGanadorEntity({
    this.codGanador,
    this.codJuego,
    this.codBingo,
    this.nroJuego = 0,
    this.nombreJuego = '',
    this.codCarton,
    this.nroCarton = 0,
    this.codEmpleado,
    this.nombreEmpleado,
    this.ordenBolillo,
    this.nroBolillo,
    this.puedeAnular = false,
    this.ganoDesempate = false,
    this.motivoDesempate,
    this.fechaDesempate,
    this.codPremio,
    this.premioOrden,
    this.premioTipo,
    this.premioDescripcion,
    this.empato = false,
    this.sinPremio = false,
    this.audUsuario,
    this.audFecha,
  });

  /// «Principal: …» / «Secundario: …» o null si aún no tiene premio.
  String? get premioEtiqueta =>
      premioTipo == null
          ? null
          : '$premioTipo${premioDescripcion == null ? '' : ': $premioDescripcion'}';
}
