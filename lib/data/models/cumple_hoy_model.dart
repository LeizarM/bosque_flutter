import 'package:bosque_flutter/domain/entities/cumple_hoy_entity.dart';

/// JSON de /fichaTrabajador/cumplesHoy (CumpleHoyDto).
class CumpleHoyModel {
  static int _int(dynamic v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0);

  static CumpleHoyEntity fromJson(Map<String, dynamic> j) => CumpleHoyEntity(
    codEmpleado: _int(j['codEmpleado']),
    nombreCompleto: '${j['nombreCompleto'] ?? ''}',
    sucursal: '${j['sucursal'] ?? ''}',
    edad: _int(j['edad']),
    mensaje: '${j['mensaje'] ?? ''}',
  );
}
