import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';

class AguinaldoDetalleModel {
  int codAguinaldo;
  int codEmpleado;
  String ciNumero;
  String apellidos;
  String nombres;
  String nombreCompleto;
  String nacionalidad;
  DateTime? fechaNacimiento;
  String sexo;
  String cargo;
  DateTime? fechaIngreso;
  DateTime? fechaSalida;
  bool esActivo;
  int diasTrabajados;
  double haberBasico;
  double bAntiguedad;
  double bonoAntiguedad;
  double bProduccion;
  double bonoProduccion;
  double totalGanado;
  double total;
  double aguinaldo;
  double liquido;
  double descuento;
  String? motivoDescuento;
  double liquidoPagable;
  double saldoPrestamo;

  String? estadoAguinaldo;
  int? gestion;
  String? tipo;

  double totalHaberBasico;
  double totalBonoAntiguedad;
  double totalBonoProduccion;
  double sumTotalGanado;
  double totalAguinaldo;
  double totalDescuento;
  double totalLiquido;
  double totalLiquidoPagable;

  int fila;
  int totalRegistros;
  int totalPaginas;

  bool tieneError;
  String? mensajeError;

  int? audUsuario;
  DateTime? audFecha;

  AguinaldoDetalleModel({
    required this.codAguinaldo,
    required this.codEmpleado,
    required this.ciNumero,
    required this.apellidos,
    required this.nombres,
    required this.nombreCompleto,
    required this.nacionalidad,
    this.fechaNacimiento,
    required this.sexo,
    required this.cargo,
    this.fechaIngreso,
    this.fechaSalida,
    this.esActivo = true,
    required this.diasTrabajados,
    required this.haberBasico,
    required this.bAntiguedad,
    required this.bonoAntiguedad,
    required this.bProduccion,
    required this.bonoProduccion,
    required this.totalGanado,
    required this.total,
    required this.aguinaldo,
    required this.liquido,
    this.descuento = 0.0,
    this.motivoDescuento,
    double? liquidoPagable,
    this.saldoPrestamo = 0.0,
    this.estadoAguinaldo,
    this.gestion,
    this.tipo,
    required this.totalHaberBasico,
    required this.totalBonoAntiguedad,
    required this.totalBonoProduccion,
    required this.sumTotalGanado,
    required this.totalAguinaldo,
    this.totalDescuento = 0.0,
    required this.totalLiquido,
    double? totalLiquidoPagable,
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
    this.tieneError = false,
    this.mensajeError,
    this.audUsuario,
    this.audFecha,
  })  : liquidoPagable = liquidoPagable ?? (aguinaldo - descuento),
        totalLiquidoPagable =
            totalLiquidoPagable ?? (totalAguinaldo - totalDescuento);

  factory AguinaldoDetalleModel.fromJson(Map<String, dynamic> json) {
    final double vAguinaldo = (json['aguinaldo'] ?? json['liquido'] ?? 0).toDouble();
    final double vDescuento = (json['descuento'] ?? 0).toDouble();
    final double vTotAguinaldo = (json['totalAguinaldo'] ?? 0).toDouble();
    final double vTotDescuento = (json['totalDescuento'] ?? 0).toDouble();

    return AguinaldoDetalleModel(
      codAguinaldo: json['codAguinaldo'] ?? 0,
      codEmpleado: json['codEmpleado'] ?? 0,
      ciNumero: json['ciNumero'] ?? '',
      apellidos: json['apellidos'] ?? '',
      nombres: json['nombres'] ?? '',
      nombreCompleto: json['nombreCompleto'] ??
          '${json['apellidos'] ?? ''} ${json['nombres'] ?? ''}'.trim(),
      nacionalidad: json['nacionalidad'] ?? '',
      fechaNacimiento: json['fechaNacimiento'] != null
          ? DateTime.tryParse(json['fechaNacimiento'])
          : null,
      sexo: json['sexo'] ?? '',
      cargo: json['cargo'] ?? '',
      fechaIngreso: json['fechaIngreso'] != null
          ? DateTime.tryParse(json['fechaIngreso'])
          : null,
      fechaSalida: json['fechaSalida'] != null
          ? DateTime.tryParse(json['fechaSalida'].toString())
          : null,
      esActivo: json['esActivo'] == null
          ? true
          : (json['esActivo'] == true ||
              json['esActivo'] == 1 ||
              json['esActivo'] == '1'),
      diasTrabajados: (json['diasTrabajados'] ?? 0) is int
          ? json['diasTrabajados']
          : (json['diasTrabajados'] as num?)?.toInt() ?? 0,
      haberBasico: (json['haberBasico'] ?? 0).toDouble(),
      bAntiguedad:
          (json['bAntiguedad'] ?? json['bonoAntiguedad'] ?? 0).toDouble(),
      bonoAntiguedad:
          (json['bonoAntiguedad'] ?? json['bAntiguedad'] ?? 0).toDouble(),
      bProduccion:
          (json['bProduccion'] ?? json['bonoProduccion'] ?? 0).toDouble(),
      bonoProduccion:
          (json['bonoProduccion'] ?? json['bProduccion'] ?? 0).toDouble(),
      totalGanado: (json['totalGanado'] ?? json['total'] ?? 0).toDouble(),
      total: (json['total'] ?? json['totalGanado'] ?? 0).toDouble(),
      aguinaldo: vAguinaldo,
      liquido: (json['liquido'] ?? json['aguinaldo'] ?? 0).toDouble(),
      descuento: vDescuento,
      motivoDescuento: json['motivoDescuento'],
      liquidoPagable: (json['liquidoPagable'] ?? (vAguinaldo - vDescuento)).toDouble(),
      saldoPrestamo: (json['saldoPrestamo'] ?? json['saldo'] ?? 0).toDouble(),
      estadoAguinaldo: json['estadoAguinaldo'],
      gestion: json['gestion'],
      tipo: json['tipo'],
      totalHaberBasico: (json['totalHaberBasico'] ?? 0).toDouble(),
      totalBonoAntiguedad: (json['totalBonoAntiguedad'] ?? 0).toDouble(),
      totalBonoProduccion: (json['totalBonoProduccion'] ?? 0).toDouble(),
      sumTotalGanado: (json['sumTotalGanado'] ?? 0).toDouble(),
      totalAguinaldo: vTotAguinaldo,
      totalDescuento: vTotDescuento,
      totalLiquido: (json['totalLiquido'] ?? 0).toDouble(),
      totalLiquidoPagable: (json['totalLiquidoPagable'] ?? (vTotAguinaldo - vTotDescuento)).toDouble(),
      fila: json['fila'] ?? 0,
      totalRegistros: json['totalRegistros'] ?? 0,
      totalPaginas: json['totalPaginas'] ?? 0,
      tieneError: json['tieneError'] == true || json['tieneError'] == 1,
      mensajeError: json['mensajeError'],
      audUsuario: json['audUsuario'],
      audFecha: json['audFecha'] != null
          ? DateTime.tryParse(json['audFecha'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codAguinaldo': codAguinaldo,
      'codEmpleado': codEmpleado,
      'ciNumero': ciNumero,
      'apellidos': apellidos,
      'nombres': nombres,
      'nombreCompleto': nombreCompleto,
      'nacionalidad': nacionalidad,
      'fechaNacimiento': fechaNacimiento?.toIso8601String(),
      'sexo': sexo,
      'cargo': cargo,
      'fechaIngreso': fechaIngreso?.toIso8601String(),
      'fechaSalida': fechaSalida?.toIso8601String(),
      'esActivo': esActivo,
      'diasTrabajados': diasTrabajados,
      'haberBasico': haberBasico,
      'bAntiguedad': bAntiguedad,
      'bonoAntiguedad': bonoAntiguedad,
      'bProduccion': bProduccion,
      'bonoProduccion': bonoProduccion,
      'totalGanado': totalGanado,
      'total': total,
      'aguinaldo': aguinaldo,
      'liquido': liquido,
      'descuento': descuento,
      'motivoDescuento': motivoDescuento,
      'liquidoPagable': liquidoPagable,
      'saldoPrestamo': saldoPrestamo,
      'estadoAguinaldo': estadoAguinaldo,
      'gestion': gestion,
      'tipo': tipo,
      'totalHaberBasico': totalHaberBasico,
      'totalBonoAntiguedad': totalBonoAntiguedad,
      'totalBonoProduccion': totalBonoProduccion,
      'sumTotalGanado': sumTotalGanado,
      'totalAguinaldo': totalAguinaldo,
      'totalDescuento': totalDescuento,
      'totalLiquido': totalLiquido,
      'totalLiquidoPagable': totalLiquidoPagable,
      'fila': fila,
      'totalRegistros': totalRegistros,
      'totalPaginas': totalPaginas,
      'tieneError': tieneError,
      'mensajeError': mensajeError,
      'audUsuario': audUsuario,
      'audFecha': audFecha?.toIso8601String(),
    };
  }

  AguinaldoDetalleEntity toEntity() => AguinaldoDetalleEntity(
        codAguinaldo: codAguinaldo,
        codEmpleado: codEmpleado,
        ciNumero: ciNumero,
        apellidos: apellidos,
        nombres: nombres,
        nombreCompleto: nombreCompleto,
        nacionalidad: nacionalidad,
        fechaNacimiento: fechaNacimiento,
        sexo: sexo,
        cargo: cargo,
        fechaIngreso: fechaIngreso,
        fechaSalida: fechaSalida,
        esActivo: esActivo,
        diasTrabajados: diasTrabajados,
        haberBasico: haberBasico,
        bAntiguedad: bAntiguedad,
        bonoAntiguedad: bonoAntiguedad,
        bProduccion: bProduccion,
        bonoProduccion: bonoProduccion,
        totalGanado: totalGanado,
        total: total,
        aguinaldo: aguinaldo,
        liquido: liquido,
        descuento: descuento,
        motivoDescuento: motivoDescuento,
        liquidoPagable: liquidoPagable,
        saldoPrestamo: saldoPrestamo,
        estadoAguinaldo: estadoAguinaldo,
        gestion: gestion,
        tipo: tipo,
        totalHaberBasico: totalHaberBasico,
        totalBonoAntiguedad: totalBonoAntiguedad,
        totalBonoProduccion: totalBonoProduccion,
        sumTotalGanado: sumTotalGanado,
        totalAguinaldo: totalAguinaldo,
        totalDescuento: totalDescuento,
        totalLiquido: totalLiquido,
        totalLiquidoPagable: totalLiquidoPagable,
        fila: fila,
        totalRegistros: totalRegistros,
        totalPaginas: totalPaginas,
        tieneError: tieneError,
        mensajeError: mensajeError,
        audUsuario: audUsuario,
        audFecha: audFecha,
      );
}
