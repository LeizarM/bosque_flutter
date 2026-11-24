import 'package:bosque_flutter/domain/entities/alerta_antiguedad_entity.dart';

class AlertaAntiguedadModel {
  final int fila;
  final int codEmpleado;
  final String nombreCompleto;
  final String ciNumero;
  final String nombreEmpresa;
  final String nombreCargo;
  final String nombreArea;
  final String fechaIngreso;
  final String fechaLimite5Anios;
  final String antiguedad;
  final int mesesAntiguedad;
  final int diasRestantes;
  final String tiempoRestante;
  final String estadoAlerta;
  final String nivelAlerta;

  const AlertaAntiguedadModel({
    required this.fila,
    required this.codEmpleado,
    required this.nombreCompleto,
    required this.ciNumero,
    required this.nombreEmpresa,
    required this.nombreCargo,
    required this.nombreArea,
    required this.fechaIngreso,
    required this.fechaLimite5Anios,
    required this.antiguedad,
    required this.mesesAntiguedad,
    required this.diasRestantes,
    required this.tiempoRestante,
    required this.estadoAlerta,
    required this.nivelAlerta,
  });

  factory AlertaAntiguedadModel.fromJson(Map<String, dynamic> json) =>
      AlertaAntiguedadModel(
        fila: json['fila'] ?? 0,
        codEmpleado: json['codEmpleado'] ?? 0,
        nombreCompleto: json['nombreCompleto'] ?? '',
        ciNumero: json['ciNumero'] ?? '',
        nombreEmpresa: json['nombreEmpresa'] ?? 'SIN EMPRESA',
        nombreCargo: json['nombreCargo'] ?? 'SIN CARGO',
        nombreArea: json['nombreArea'] ?? 'SIN ÁREA',
        fechaIngreso: json['fechaIngreso'] ?? '',
        fechaLimite5Anios: json['fechaLimite5Anios'] ?? '',
        antiguedad: json['antiguedad'] ?? '',
        mesesAntiguedad: json['mesesAntiguedad'] ?? 0,
        diasRestantes: json['diasRestantes'] ?? 0,
        tiempoRestante: json['tiempoRestante'] ?? '',
        estadoAlerta: json['estadoAlerta'] ?? '',
        nivelAlerta: json['nivelAlerta'] ?? 'ALERTA',
      );

  AlertaAntiguedadEntity toEntity() => AlertaAntiguedadEntity(
    fila: fila,
    codEmpleado: codEmpleado,
    nombreCompleto: nombreCompleto,
    ciNumero: ciNumero,
    nombreEmpresa: nombreEmpresa,
    nombreCargo: nombreCargo,
    nombreArea: nombreArea,
    fechaIngreso: fechaIngreso,
    fechaLimite5Anios: fechaLimite5Anios,
    antiguedad: antiguedad,
    mesesAntiguedad: mesesAntiguedad,
    diasRestantes: diasRestantes,
    tiempoRestante: tiempoRestante,
    estadoAlerta: estadoAlerta,
    nivelAlerta: nivelAlerta,
  );
}
