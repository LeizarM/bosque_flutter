/// Premio de un juego: el principal (`orden` 1) o un secundario. Sin
/// `codGanador` no tiene titular; los `puede…` los decide el SP.
class TtkBingoPremioEntity {
  final BigInt? codPremio;
  final BigInt? codJuego;
  final BigInt? codBingo;
  final int nroJuego;
  final String nombreJuego;
  final int orden;
  final String tipoTexto;
  final String? descripcion;
  final String etiqueta;
  final BigInt? codGanador;
  final BigInt? codCarton;
  final int? nroCarton;
  final BigInt? codEmpleado;
  final String? nombreTitular;
  final bool entregado;
  final DateTime? fechaEntrega;
  final DateTime? fechaAsignacion;
  final String? observacion;
  final bool puedeEditar;
  final bool puedeQuitar;
  final bool puedeAsignar;
  final bool puedeLiberar;
  final bool puedeEntregar;

  const TtkBingoPremioEntity({
    this.codPremio,
    this.codJuego,
    this.codBingo,
    this.nroJuego = 0,
    this.nombreJuego = '',
    this.orden = 1,
    this.tipoTexto = '',
    this.descripcion,
    this.etiqueta = '',
    this.codGanador,
    this.codCarton,
    this.nroCarton,
    this.codEmpleado,
    this.nombreTitular,
    this.entregado = false,
    this.fechaEntrega,
    this.fechaAsignacion,
    this.observacion,
    this.puedeEditar = false,
    this.puedeQuitar = false,
    this.puedeAsignar = false,
    this.puedeLiberar = false,
    this.puedeEntregar = false,
  });

  bool get esPrincipal => orden == 1;
  bool get tieneTitular => codGanador != null;
}
