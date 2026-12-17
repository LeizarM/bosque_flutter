class IncrementoParametrosEntity {
  final double smnActual;
  final int gestionActual;

  const IncrementoParametrosEntity({
    required this.smnActual,
    required this.gestionActual,
  });

  factory IncrementoParametrosEntity.fromJson(Map<String, dynamic> json) {
    return IncrementoParametrosEntity(
      smnActual: _toDouble(json['smnActual']),
      gestionActual: _toInt(json['gestionActual'], DateTime.now().year),
    );
  }
}

class SimulacionHaberEntity {
  final int fila;
  final int codEmpleado;
  final String ciNumero;
  final String apellidos;
  final String nombres;
  final String nombreCompleto;
  final String cargo;
  final int codEmpresa;
  final String empresa;
  final int codSeguro;
  final String caja;
  final DateTime? fechaIngreso;
  final double haberBasicoActual;
  final double haberBasicoNuevo;
  final double diferencia;
  final double porcentajeAplicado;

  /// Ya recibió un incremento aplicado en la gestión (se acumularía).
  final bool yaIncrementado;

  /// % acumulado que ya recibió en la gestión.
  final double pctIncrementoPrevio;
  final bool seleccionado;

  const SimulacionHaberEntity({
    required this.fila,
    required this.codEmpleado,
    required this.ciNumero,
    required this.apellidos,
    required this.nombres,
    required this.nombreCompleto,
    required this.cargo,
    required this.codEmpresa,
    required this.empresa,
    required this.codSeguro,
    required this.caja,
    this.fechaIngreso,
    required this.haberBasicoActual,
    required this.haberBasicoNuevo,
    required this.diferencia,
    required this.porcentajeAplicado,
    this.yaIncrementado = false,
    this.pctIncrementoPrevio = 0,
    this.seleccionado = true,
  });

  SimulacionHaberEntity copyWith({
    double? haberBasicoNuevo,
    double? diferencia,
    double? porcentajeAplicado,
    bool? seleccionado,
  }) {
    final nuevo = haberBasicoNuevo ?? this.haberBasicoNuevo;
    final dif =
        diferencia ??
        double.parse((nuevo - haberBasicoActual).toStringAsFixed(2));
    final pct =
        porcentajeAplicado ??
        (haberBasicoActual > 0
            ? double.parse(
              (((nuevo - haberBasicoActual) / haberBasicoActual) * 100.0)
                  .toStringAsFixed(2),
            )
            : 0.0);
    return SimulacionHaberEntity(
      fila: fila,
      codEmpleado: codEmpleado,
      ciNumero: ciNumero,
      apellidos: apellidos,
      nombres: nombres,
      nombreCompleto: nombreCompleto,
      cargo: cargo,
      codEmpresa: codEmpresa,
      empresa: empresa,
      codSeguro: codSeguro,
      caja: caja,
      fechaIngreso: fechaIngreso,
      haberBasicoActual: haberBasicoActual,
      haberBasicoNuevo: nuevo,
      diferencia: dif,
      porcentajeAplicado: pct,
      yaIncrementado: yaIncrementado,
      pctIncrementoPrevio: pctIncrementoPrevio,
      seleccionado: seleccionado ?? this.seleccionado,
    );
  }

  factory SimulacionHaberEntity.fromJson(Map<String, dynamic> json) {
    return SimulacionHaberEntity(
      fila: _toInt(json['fila']),
      codEmpleado: _toInt(json['codEmpleado']),
      ciNumero: (json['ciNumero'] ?? '').toString(),
      apellidos: (json['apellidos'] ?? '').toString(),
      nombres: (json['nombres'] ?? '').toString(),
      nombreCompleto: (json['nombreCompleto'] ?? '').toString(),
      cargo: (json['cargo'] ?? '').toString(),
      codEmpresa: _toInt(json['codEmpresa']),
      empresa: (json['empresa'] ?? '').toString(),
      codSeguro: _toInt(json['codSeguro']),
      caja: (json['caja'] ?? '').toString(),
      fechaIngreso: _toDate(json['fechaIngreso']),
      haberBasicoActual: _toDouble(json['haberBasicoActual']),
      haberBasicoNuevo: _toDouble(json['haberBasicoNuevo']),
      diferencia: _toDouble(json['diferencia']),
      porcentajeAplicado: _toDouble(json['porcentajeAplicado']),
      yaIncrementado: _toInt(json['yaIncrementado']) == 1,
      pctIncrementoPrevio: _toDouble(json['pctIncrementoPrevio']),
      // Quien ya recibió incremento en la gestión queda sin marcar: evita duplicarlo
      seleccionado: _toInt(json['yaIncrementado']) != 1,
    );
  }
}

class HistorialIncrementoEntity {
  final int codIncremento;
  final int gestion;
  final double porcentaje;
  final double smnAnterior;
  final double smnNuevo;
  final bool actualizarSmn;
  final int cantidadEmpleados;
  final double totalHaberAnterior;
  final double totalHaberNuevo;
  final double totalDiferencia;
  final String observacion;
  final String estado;
  final int audUsuarioI;
  final DateTime? audFechaI;

  const HistorialIncrementoEntity({
    required this.codIncremento,
    required this.gestion,
    required this.porcentaje,
    required this.smnAnterior,
    required this.smnNuevo,
    required this.actualizarSmn,
    required this.cantidadEmpleados,
    required this.totalHaberAnterior,
    required this.totalHaberNuevo,
    required this.totalDiferencia,
    required this.observacion,
    required this.estado,
    required this.audUsuarioI,
    this.audFechaI,
  });

  factory HistorialIncrementoEntity.fromJson(Map<String, dynamic> json) {
    return HistorialIncrementoEntity(
      codIncremento: _toInt(json['codIncremento']),
      gestion: _toInt(json['gestion']),
      porcentaje: _toDouble(json['porcentaje']),
      smnAnterior: _toDouble(json['smnAnterior']),
      smnNuevo: _toDouble(json['smnNuevo']),
      actualizarSmn:
          json['actualizarSmn'] == true || json['actualizarSmn'] == 1,
      cantidadEmpleados: _toInt(json['cantidadEmpleados']),
      totalHaberAnterior: _toDouble(json['totalHaberAnterior']),
      totalHaberNuevo: _toDouble(json['totalHaberNuevo']),
      totalDiferencia: _toDouble(json['totalDiferencia']),
      observacion: (json['observacion'] ?? '').toString(),
      estado: (json['estado'] ?? '').toString(),
      audUsuarioI: _toInt(json['audUsuarioI']),
      audFechaI: _toDate(json['audFechaI']),
    );
  }
}

class HistorialIncrementoDetalleEntity {
  final int codIncrementoDet;
  final int codIncremento;
  final int codEmpleado;
  final String ciNumero;
  final String nombreCompleto;
  final String cargo;
  final String empresa;
  final String caja;
  final double haberBasicoAnterior;
  final double haberBasicoNuevo;
  final double diferencia;
  final double porcentajeAplicado;

  const HistorialIncrementoDetalleEntity({
    required this.codIncrementoDet,
    required this.codIncremento,
    required this.codEmpleado,
    required this.ciNumero,
    required this.nombreCompleto,
    required this.cargo,
    required this.empresa,
    required this.caja,
    required this.haberBasicoAnterior,
    required this.haberBasicoNuevo,
    required this.diferencia,
    required this.porcentajeAplicado,
  });

  factory HistorialIncrementoDetalleEntity.fromJson(Map<String, dynamic> json) {
    return HistorialIncrementoDetalleEntity(
      codIncrementoDet: _toInt(json['codIncrementoDet']),
      codIncremento: _toInt(json['codIncremento']),
      codEmpleado: _toInt(json['codEmpleado']),
      ciNumero: (json['ciNumero'] ?? '').toString(),
      nombreCompleto: (json['nombreCompleto'] ?? '').toString(),
      cargo: (json['cargo'] ?? '').toString(),
      empresa: (json['empresa'] ?? '').toString(),
      caja: (json['caja'] ?? '').toString(),
      haberBasicoAnterior: _toDouble(json['haberBasicoAnterior']),
      haberBasicoNuevo: _toDouble(json['haberBasicoNuevo']),
      diferencia: _toDouble(json['diferencia']),
      porcentajeAplicado: _toDouble(json['porcentajeAplicado']),
    );
  }
}

class PlanillaRetroactivoEntity {
  final int fila;
  final int totalRegistros;
  final int totalPaginas;
  final int codPlanillaRetro;
  final int gestion;
  final int codEmpresa;
  final String empresa;
  final int codSeguro;
  final String caja;
  final double porcentaje;
  final double smnAnterior;
  final double smnNuevo;
  final String estado;
  final DateTime? fechaEjecucion;
  final int? codRetroactivoLote;
  final int totalEmpleados;
  final double totalHaberRetro;
  final double totalBonoRetro;
  final double sumTotalGanado;
  final double totalAFP;
  final double totalLiquido;

  const PlanillaRetroactivoEntity({
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
    required this.codPlanillaRetro,
    required this.gestion,
    required this.codEmpresa,
    required this.empresa,
    required this.codSeguro,
    required this.caja,
    required this.porcentaje,
    required this.smnAnterior,
    required this.smnNuevo,
    required this.estado,
    this.fechaEjecucion,
    this.codRetroactivoLote,
    required this.totalEmpleados,
    required this.totalHaberRetro,
    required this.totalBonoRetro,
    required this.sumTotalGanado,
    required this.totalAFP,
    required this.totalLiquido,
  });

  factory PlanillaRetroactivoEntity.fromJson(Map<String, dynamic> json) {
    return PlanillaRetroactivoEntity(
      fila: _toInt(json['fila']),
      totalRegistros: _toInt(json['totalRegistros']),
      totalPaginas: _toInt(json['totalPaginas'], 1),
      codPlanillaRetro: _toInt(json['codPlanillaRetro']),
      gestion: _toInt(json['gestion']),
      codEmpresa: _toInt(json['codEmpresa']),
      empresa: (json['empresa'] ?? '').toString(),
      codSeguro: _toInt(json['codSeguro']),
      caja: (json['caja'] ?? '').toString(),
      porcentaje: _toDouble(json['porcentaje']),
      smnAnterior: _toDouble(json['smnAnterior']),
      smnNuevo: _toDouble(json['smnNuevo']),
      estado: (json['estado'] ?? 'NO EJECUTADO').toString(),
      fechaEjecucion: _toDate(json['fechaEjecucion']),
      codRetroactivoLote:
          json['codRetroactivoLote'] != null
              ? _toInt(json['codRetroactivoLote'])
              : null,
      totalEmpleados: _toInt(json['totalEmpleados']),
      totalHaberRetro: _toDouble(json['totalHaberRetro']),
      totalBonoRetro: _toDouble(json['totalBonoRetro']),
      sumTotalGanado: _toDouble(json['sumTotalGanado']),
      totalAFP: _toDouble(json['totalAFP']),
      totalLiquido: _toDouble(json['totalLiquido']),
    );
  }
}

class PlanillaRetroactivoDetalleEntity {
  final int fila;
  final int totalRegistros;
  final int totalPaginas;
  final int codPlanillaRetroDet;
  final int codPlanillaRetro;
  final int gestion;
  final String estadoPlanilla;
  final double porcentaje;
  final double smnAnterior;
  final double smnNuevo;
  final int codEmpresa;
  final String empresa;
  final int codSeguro;
  final String caja;
  final int codEmpleado;
  final String ciNumero;
  final String apellidos;
  final String nombres;
  final String nombreCompleto;
  final String cargo;
  final DateTime? fechaIngreso;
  final DateTime? fechaSalida;
  final double haberBasicoAnterior;
  final double bonoAntiguedadAnterior;
  final double hbEnero;
  final double baEnero;
  final double hbFebrero;
  final double baFebrero;
  final double hbMarzo;
  final double baMarzo;
  final double hbAbril;
  final double baAbril;
  final double totalGanado;
  final double afp;
  final double rcIva;
  final double otrosDescuentos;
  final double totalDescuentos;
  final double liquido;

  /// RRHH editó la fila a mano: se conserva al recalcular la planilla.
  final bool ajusteManual;

  // Sumatorias globales (OVER)
  final double sumHaberBasicoAnterior;
  final double sumBonoAntiguedadAnterior;
  final double sumHbEnero;
  final double sumBaEnero;
  final double sumHbFebrero;
  final double sumBaFebrero;
  final double sumHbMarzo;
  final double sumBaMarzo;
  final double sumHbAbril;
  final double sumBaAbril;
  final double sumTotalGanado;
  final double sumAFP;
  final double sumOtrosDescuentos;
  final double sumTotalDescuentos;
  final double sumLiquido;

  const PlanillaRetroactivoDetalleEntity({
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
    required this.codPlanillaRetroDet,
    required this.codPlanillaRetro,
    required this.gestion,
    required this.estadoPlanilla,
    required this.porcentaje,
    required this.smnAnterior,
    required this.smnNuevo,
    required this.codEmpresa,
    required this.empresa,
    required this.codSeguro,
    required this.caja,
    required this.codEmpleado,
    required this.ciNumero,
    required this.apellidos,
    required this.nombres,
    required this.nombreCompleto,
    required this.cargo,
    this.fechaIngreso,
    this.fechaSalida,
    required this.haberBasicoAnterior,
    required this.bonoAntiguedadAnterior,
    required this.hbEnero,
    required this.baEnero,
    required this.hbFebrero,
    required this.baFebrero,
    required this.hbMarzo,
    required this.baMarzo,
    required this.hbAbril,
    required this.baAbril,
    required this.totalGanado,
    required this.afp,
    required this.rcIva,
    required this.otrosDescuentos,
    required this.totalDescuentos,
    required this.liquido,
    this.ajusteManual = false,
    required this.sumHaberBasicoAnterior,
    required this.sumBonoAntiguedadAnterior,
    required this.sumHbEnero,
    required this.sumBaEnero,
    required this.sumHbFebrero,
    required this.sumBaFebrero,
    required this.sumHbMarzo,
    required this.sumBaMarzo,
    required this.sumHbAbril,
    required this.sumBaAbril,
    required this.sumTotalGanado,
    required this.sumAFP,
    required this.sumOtrosDescuentos,
    required this.sumTotalDescuentos,
    required this.sumLiquido,
  });

  factory PlanillaRetroactivoDetalleEntity.fromJson(Map<String, dynamic> json) {
    return PlanillaRetroactivoDetalleEntity(
      fila: _toInt(json['fila']),
      totalRegistros: _toInt(json['totalRegistros']),
      totalPaginas: _toInt(json['totalPaginas'], 1),
      codPlanillaRetroDet: _toInt(json['codPlanillaRetroDet']),
      codPlanillaRetro: _toInt(json['codPlanillaRetro']),
      gestion: _toInt(json['gestion']),
      estadoPlanilla: (json['estadoPlanilla'] ?? 'NO EJECUTADO').toString(),
      porcentaje: _toDouble(json['porcentaje']),
      smnAnterior: _toDouble(json['smnAnterior']),
      smnNuevo: _toDouble(json['smnNuevo']),
      codEmpresa: _toInt(json['codEmpresa']),
      empresa: (json['empresa'] ?? '').toString(),
      codSeguro: _toInt(json['codSeguro']),
      caja: (json['caja'] ?? '').toString(),
      codEmpleado: _toInt(json['codEmpleado']),
      ciNumero: (json['ciNumero'] ?? '').toString(),
      apellidos: (json['apellidos'] ?? '').toString(),
      nombres: (json['nombres'] ?? '').toString(),
      nombreCompleto: (json['nombreCompleto'] ?? '').toString(),
      cargo: (json['cargo'] ?? '').toString(),
      fechaIngreso: _toDate(json['fechaIngreso']),
      fechaSalida: _toDate(json['fechaSalida']),
      haberBasicoAnterior: _toDouble(json['haberBasicoAnterior']),
      bonoAntiguedadAnterior: _toDouble(json['bonoAntiguedadAnterior']),
      hbEnero: _toDouble(json['hbEnero']),
      baEnero: _toDouble(json['baEnero']),
      hbFebrero: _toDouble(json['hbFebrero']),
      baFebrero: _toDouble(json['baFebrero']),
      hbMarzo: _toDouble(json['hbMarzo']),
      baMarzo: _toDouble(json['baMarzo']),
      hbAbril: _toDouble(json['hbAbril']),
      baAbril: _toDouble(json['baAbril']),
      totalGanado: _toDouble(json['totalGanado']),
      afp: _toDouble(json['afp']),
      rcIva: _toDouble(json['rcIva']),
      otrosDescuentos: _toDouble(json['otrosDescuentos']),
      totalDescuentos: _toDouble(json['totalDescuentos']),
      liquido: _toDouble(json['liquido']),
      ajusteManual: _toInt(json['ajusteManual']) == 1,
      sumHaberBasicoAnterior: _toDouble(json['sumHaberBasicoAnterior']),
      sumBonoAntiguedadAnterior: _toDouble(json['sumBonoAntiguedadAnterior']),
      sumHbEnero: _toDouble(json['sumHbEnero']),
      sumBaEnero: _toDouble(json['sumBaEnero']),
      sumHbFebrero: _toDouble(json['sumHbFebrero']),
      sumBaFebrero: _toDouble(json['sumBaFebrero']),
      sumHbMarzo: _toDouble(json['sumHbMarzo']),
      sumBaMarzo: _toDouble(json['sumBaMarzo']),
      sumHbAbril: _toDouble(json['sumHbAbril']),
      sumBaAbril: _toDouble(json['sumBaAbril']),
      sumTotalGanado: _toDouble(json['sumTotalGanado']),
      sumAFP: _toDouble(json['sumAFP']),
      sumOtrosDescuentos: _toDouble(json['sumOtrosDescuentos']),
      sumTotalDescuentos: _toDouble(json['sumTotalDescuentos']),
      sumLiquido: _toDouble(json['sumLiquido']),
    );
  }
}

class IncrementoSpResponse {
  final String message;
  final int idGenerado;
  final int status;

  const IncrementoSpResponse({
    required this.message,
    required this.idGenerado,
    required this.status,
  });

  factory IncrementoSpResponse.fromJson(Map<String, dynamic> json) {
    return IncrementoSpResponse(
      message:
          (json['message'] ?? 'OPERACION REALIZADA EXITOSAMENTE').toString(),
      idGenerado: _toInt(json['data']),
      status: _toInt(json['status'], 200),
    );
  }
}

double _toDouble(dynamic v, [double def = 0.0]) {
  if (v == null) return def;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? def;
}

int _toInt(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? def;
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  return DateTime.tryParse(v.toString());
}
