import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';

/// JSON de /fichaTrabajador/completitud: data = { estado: {...}, alertas: [...] }.
class FichaCompletitudModel {
  static int _int(dynamic v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0);

  static bool _bool(dynamic v) => v == true || _int(v) == 1;

  static double? _double(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('${v ?? ''}');

  /// Jackson manda java.util.Date como milisegundos (número); se acepta
  /// también texto ISO por si cambia la configuración del backend.
  static DateTime? _fecha(dynamic v) {
    if (v == null) return null;
    if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
    return DateTime.tryParse('$v'.replaceFirst(' ', 'T'));
  }

  static FichaResumenRrhhEntity resumenRrhhFromJson(Map<String, dynamic> j) =>
      FichaResumenRrhhEntity(
        codEmpleado: _int(j['codEmpleado']),
        cantBloqueantes: _int(j['cantBloqueantes']),
        cantAvisos: _int(j['cantAvisos']),
        codigosAlertas: '${j['codigosAlertas'] ?? ''}',
        tieneAdvertencia: _bool(j['tieneAdvertencia']),
        bloqueado: _bool(j['bloqueado']),
        fechaLimite: _fecha(j['fechaLimite']),
        fechaConfDomicilio: _fecha(j['fechaConfDomicilio']),
        fechaConfReferencias: _fecha(j['fechaConfReferencias']),
        fechaRevRrhh: _fecha(j['fechaRevRrhh']),
        observacionRrhh: '${j['observacionRrhh'] ?? ''}',
        estadoRrhh: EstadoRrhh.desde('${j['estadoRrhh'] ?? ''}'),
      );

  static FichaAlertaEntity alertaFromJson(Map<String, dynamic> j) =>
      FichaAlertaEntity(
        orden: _int(j['orden']),
        codigo: '${j['codigo'] ?? ''}',
        seccion: '${j['seccion'] ?? ''}',
        mensaje: '${j['mensaje'] ?? ''}',
        nivel: '${j['nivel'] ?? 'aviso'}',
        bloqueante: _bool(j['bloqueante']),
      );

  static FichaEstadoBloqueoEntity estadoFromJson(Map<String, dynamic> j) =>
      FichaEstadoBloqueoEntity(
        codUsuario: _int(j['codUsuario']),
        esPropia: _bool(j['esPropia']),
        tieneAdvertencia: _bool(j['tieneAdvertencia']),
        bloqueado: _bool(j['bloqueado']),
        fechaLimite: _fecha(j['fechaLimite']),
        segundosRestantes: _int(j['segundosRestantes']),
        mensaje: '${j['mensaje'] ?? ''}',
        latDef: _double(j['latDef']),
        lngDef: _double(j['lngDef']),
        fechaRevRrhh: _fecha(j['fechaRevRrhh']),
        observacionRrhh: '${j['observacionRrhh'] ?? ''}',
        estadoRrhh: EstadoRrhh.desde('${j['estadoRrhh'] ?? ''}'),
      );

  static FichaCompletitudEntity fromJson(Map<String, dynamic> data) {
    final estado = data['estado'];
    final alertas = data['alertas'];
    return FichaCompletitudEntity(
      estado:
          estado is Map
              ? estadoFromJson(Map<String, dynamic>.from(estado))
              : FichaEstadoBloqueoEntity.vacio,
      alertas:
          alertas is List
              ? alertas
                  .whereType<Map>()
                  .map((a) => alertaFromJson(Map<String, dynamic>.from(a)))
                  .toList()
              : const [],
    );
  }
}
