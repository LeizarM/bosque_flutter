import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';

class AguinaldoResponse {
  final int error;
  final String errormsg;
  final int idGenerado;

  AguinaldoResponse({
    required this.error,
    required this.errormsg,
    required this.idGenerado,
  });

  factory AguinaldoResponse.fromJson(Map<String, dynamic> json) {
    return AguinaldoResponse(
      error: json['error'] ?? json['status'] ?? 99,
      errormsg: json['errormsg'] ?? json['message'] ?? 'Error desconocido',
      idGenerado: json['idGenerado'] ?? json['data'] ?? 0,
    );
  }
}

class AguinaldoModel {
  int codAguinaldo;
  int gestion;
  String tipo;
  DateTime? fechaEjecucion;
  String estado;
  int codEmpresa;
  String empresa;
  int codSeguro;
  String caja;
  int totalEmpleados;
  double totalLiquido;
  double totalAguinaldo;
  double totalGanado;
  int fila;
  int totalRegistros;
  int totalPaginas;

  AguinaldoModel({
    required this.codAguinaldo,
    required this.gestion,
    required this.tipo,
    this.fechaEjecucion,
    required this.estado,
    required this.codEmpresa,
    required this.empresa,
    required this.codSeguro,
    required this.caja,
    required this.totalEmpleados,
    required this.totalLiquido,
    required this.totalAguinaldo,
    required this.totalGanado,
    required this.fila,
    required this.totalRegistros,
    required this.totalPaginas,
  });

  factory AguinaldoModel.fromJson(Map<String, dynamic> json) {
    return AguinaldoModel(
      codAguinaldo: json['codAguinaldo'] ?? 0,
      gestion: json['gestion'] ?? 0,
      tipo: json['tipo'] ?? '',
      fechaEjecucion: json['fechaEjecucion'] != null
          ? DateTime.parse(json['fechaEjecucion'])
          : null,
      estado: json['estado'] ?? '',
      codEmpresa: json['codEmpresa'] ?? 0,
      empresa: json['empresa'] ?? '',
      codSeguro: json['codSeguro'] ?? 0,
      caja: json['caja'] ?? '',
      totalEmpleados: json['totalEmpleados'] ?? 0,
      totalLiquido: (json['totalLiquido'] ?? 0).toDouble(),
      totalAguinaldo: (json['totalAguinaldo'] ?? 0).toDouble(),
      totalGanado: (json['totalGanado'] ?? 0).toDouble(),
      fila: json['fila'] ?? 0,
      totalRegistros: json['totalRegistros'] ?? 0,
      totalPaginas: json['totalPaginas'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'codAguinaldo': codAguinaldo,
      'gestion': gestion,
      'tipo': tipo,
      'fechaEjecucion': fechaEjecucion?.toIso8601String(),
      'estado': estado,
      'codEmpresa': codEmpresa,
      'empresa': empresa,
      'codSeguro': codSeguro,
      'caja': caja,
      'totalEmpleados': totalEmpleados,
      'totalLiquido': totalLiquido,
      'totalAguinaldo': totalAguinaldo,
      'totalGanado': totalGanado,
      'fila': fila,
      'totalRegistros': totalRegistros,
      'totalPaginas': totalPaginas,
    };
  }

  AguinaldoEntity toEntity() => AguinaldoEntity(
        codAguinaldo: codAguinaldo,
        gestion: gestion,
        tipo: tipo,
        fechaEjecucion: fechaEjecucion,
        estado: estado,
        codEmpresa: codEmpresa,
        empresa: empresa,
        codSeguro: codSeguro,
        caja: caja,
        totalEmpleados: totalEmpleados,
        totalLiquido: totalLiquido,
        totalAguinaldo: totalAguinaldo,
        totalGanado: totalGanado,
        fila: fila,
        totalRegistros: totalRegistros,
        totalPaginas: totalPaginas,
      );
}
