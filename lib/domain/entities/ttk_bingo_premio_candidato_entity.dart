/// Ganador al que se puede asignar un premio. `empato` = hay desempate por
/// resolver; `premioActual` ≠ null = asignarlo es cambiarle ese premio.
class TtkBingoPremioCandidatoEntity {
  final BigInt? codGanador;
  final BigInt? codJuego;
  final int nroJuego;
  final BigInt? codCarton;
  final int nroCarton;
  final BigInt? codEmpleado;
  final String? nombreEmpleado;
  final int? ordenBolillo;
  final bool esDelJuego;
  final bool empato;
  final BigInt? codPremioActual;
  final String? premioActual;

  const TtkBingoPremioCandidatoEntity({
    this.codGanador,
    this.codJuego,
    this.nroJuego = 0,
    this.codCarton,
    this.nroCarton = 0,
    this.codEmpleado,
    this.nombreEmpleado,
    this.ordenBolillo,
    this.esDelJuego = false,
    this.empato = false,
    this.codPremioActual,
    this.premioActual,
  });
}
