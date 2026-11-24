/// Completitud de la ficha y estado de advertencia/bloqueo, tal como los
/// calcula SQL (p_list_FichaCompletitud / f_fichaAlertas). Flutter no decide
/// nada: solo muestra estos textos.
class FichaAlertaEntity {
  final int orden;
  final String codigo;

  /// persona | telefono | email | documentos | licencia
  final String seccion;
  final String mensaje;

  /// error | aviso
  final String nivel;
  final bool bloqueante;

  const FichaAlertaEntity({
    required this.orden,
    required this.codigo,
    required this.seccion,
    required this.mensaje,
    required this.nivel,
    required this.bloqueante,
  });

  bool get esError => nivel == 'error';
}

class FichaEstadoBloqueoEntity {
  final int codUsuario;
  final bool esPropia;
  final bool tieneAdvertencia;
  final bool bloqueado;
  final DateTime? fechaLimite;

  /// Calculado por el servidor: el cliente no compara contra su reloj.
  final int segundosRestantes;
  final String mensaje;

  /// Punto GPS "sin ubicación" (tb_parametro fichaLatDef / fichaLngDef).
  /// null si el servidor no lo mandó.
  final double? latDef;
  final double? lngDef;

  /// Revisión de RRHH del empleado consultado (p_list_FichaCompletitud 'E').
  final DateTime? fechaRevRrhh;
  final String observacionRrhh;
  final EstadoRrhh estadoRrhh;

  const FichaEstadoBloqueoEntity({
    required this.codUsuario,
    required this.esPropia,
    required this.tieneAdvertencia,
    required this.bloqueado,
    required this.fechaLimite,
    required this.segundosRestantes,
    required this.mensaje,
    this.latDef,
    this.lngDef,
    this.fechaRevRrhh,
    this.observacionRrhh = '',
    this.estadoRrhh = EstadoRrhh.desconocido,
  });

  static const vacio = FichaEstadoBloqueoEntity(
    codUsuario: 0,
    esPropia: false,
    tieneAdvertencia: false,
    bloqueado: false,
    fechaLimite: null,
    segundosRestantes: 0,
    mensaje: '',
  );
}

class FichaCompletitudEntity {
  final FichaEstadoBloqueoEntity estado;
  final List<FichaAlertaEntity> alertas;

  const FichaCompletitudEntity({required this.estado, required this.alertas});

  static const vacia = FichaCompletitudEntity(
    estado: FichaEstadoBloqueoEntity.vacio,
    alertas: [],
  );

  /// Alertas de una sección, en el orden que las manda el servidor.
  List<FichaAlertaEntity> de(String seccion) =>
      alertas.where((a) => a.seccion == seccion).toList();

  FichaAlertaEntity? codigo(String codigo) {
    for (final a in alertas) {
      if (a.codigo == codigo) return a;
    }
    return null;
  }
}

/// Estado de seguimiento de RRHH de una ficha (f_fichaEstadoRrhh). Lo decide
/// SQL; el orden de prioridad es el del enum.
enum EstadoRrhh {
  bloqueado('BLOQUEADO', 'Bloqueado'),
  observado('OBSERVADO', 'Observado'),
  conAlertas('CON_ALERTAS', 'Con alertas'),
  pendienteRev('PENDIENTE_REV', 'Pendiente rev.'),
  revisado('REVISADO', 'Revisado'),

  /// El servidor no mandó el estado (backend o script anterior a P13).
  desconocido('', '');

  const EstadoRrhh(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static EstadoRrhh desde(String? codigo) {
    final c = (codigo ?? '').trim().toUpperCase();
    for (final e in values) {
      if (e != desconocido && e.codigo == c) return e;
    }
    return desconocido;
  }
}

/// Una fila del tablero de seguimiento de RRHH (p_list_FichaCompletitud 'R').
class FichaResumenRrhhEntity {
  final int codEmpleado;
  final int cantBloqueantes;
  final int cantAvisos;

  /// Códigos de f_fichaAlertas separados por ", ".
  final String codigosAlertas;
  final bool tieneAdvertencia;
  final bool bloqueado;
  final DateTime? fechaLimite;
  final DateTime? fechaConfDomicilio;
  final DateTime? fechaConfReferencias;
  final DateTime? fechaRevRrhh;
  final String observacionRrhh;
  final EstadoRrhh estadoRrhh;

  const FichaResumenRrhhEntity({
    required this.codEmpleado,
    required this.cantBloqueantes,
    required this.cantAvisos,
    required this.codigosAlertas,
    required this.tieneAdvertencia,
    required this.bloqueado,
    required this.fechaLimite,
    required this.fechaConfDomicilio,
    required this.fechaConfReferencias,
    required this.fechaRevRrhh,
    required this.observacionRrhh,
    required this.estadoRrhh,
  });
}
