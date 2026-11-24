import 'package:bosque_flutter/domain/entities/alerta_descanso_entity.dart';

class AlertaDescansoModel {
  final int fila;
  final int codEmpleado;
  final String nombreCompleto;
  final String empresa;
  final String inicioDescanso;
  final int diasDescanso;
  final String tiempoTranscurrido;
  final String estado;
  final String estadoAlerta;
  final String nivelAlerta;

  const AlertaDescansoModel({
    this.fila = 0,
    this.codEmpleado = 0,
    required this.nombreCompleto,
    required this.empresa,
    required this.inicioDescanso,
    this.diasDescanso = 0,
    required this.tiempoTranscurrido,
    required this.estado,
    this.estadoAlerta = 'EN_DESCANSO',
    this.nivelAlerta = 'INFO',
  });

  factory AlertaDescansoModel.fromJson(Map<String, dynamic> json) =>
      AlertaDescansoModel(
        fila: json['fila'] is int
            ? json['fila']
            : int.tryParse(json['fila']?.toString() ?? '') ?? 0,
        codEmpleado: json['codEmpleado'] is int
            ? json['codEmpleado']
            : int.tryParse(json['codEmpleado']?.toString() ?? '') ?? 0,
        nombreCompleto: json['nombreCompleto']?.toString() ?? '',
        empresa: json['empresa']?.toString() ?? 'SIN EMPRESA',
        inicioDescanso: json['inicioDescanso']?.toString() ?? '',
        diasDescanso: json['diasDescanso'] is int
            ? json['diasDescanso']
            : int.tryParse(json['diasDescanso']?.toString() ?? '') ?? 0,
        tiempoTranscurrido: json['tiempoTranscurrido']?.toString() ?? '',
        estado: json['estado']?.toString() ?? '',
        estadoAlerta: json['estadoAlerta']?.toString() ?? 'EN_DESCANSO',
        nivelAlerta: json['nivelAlerta']?.toString() ?? 'INFO',
      );

  AlertaDescansoEntity toEntity() => AlertaDescansoEntity(
        fila: fila,
        codEmpleado: codEmpleado,
        nombreCompleto: nombreCompleto,
        empresa: empresa,
        inicioDescanso: inicioDescanso,
        diasDescanso: diasDescanso,
        tiempoTranscurrido: tiempoTranscurrido,
        estado: estado,
        estadoAlerta: estadoAlerta,
        nivelAlerta: nivelAlerta,
      );
}
