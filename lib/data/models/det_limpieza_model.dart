import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';

/// `DetLimpieza` del backend: solo se lee. `toJson` deja fuera lo que pone el
/// servidor (empleado, tarea, fecha de marca, auditoría) y lo de solo lectura.
class DetLimpiezaModel {
  final BigInt? idDetLimpieza;
  final BigInt? idLimpieza;
  final BigInt idElemento;
  final bool limpiado;
  final BigInt? codEmpleado;
  final BigInt? idBitTarea;
  final String? fechaMarcado;
  final String? obs;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombreElemento;

  const DetLimpiezaModel({
    this.idDetLimpieza,
    this.idLimpieza,
    required this.idElemento,
    this.limpiado = false,
    this.codEmpleado,
    this.idBitTarea,
    this.fechaMarcado,
    this.obs,
    this.audUsuario,
    this.audFecha,
    this.nombreElemento = '',
  });

  factory DetLimpiezaModel.fromJson(Map<String, dynamic> j) => DetLimpiezaModel(
    idDetLimpieza: hexBigInt(j['idDetLimpieza']),
    idLimpieza: hexBigInt(j['idLimpieza']),
    idElemento: hexBigInt(j['idElemento']) ?? BigInt.zero,
    limpiado: hexBool(j['limpiado']),
    codEmpleado: hexBigInt(j['codEmpleado']),
    idBitTarea: hexBigInt(j['idBitTarea']),
    fechaMarcado: hexTextoN(j['fechaMarcado']),
    obs: hexTextoN(j['obs']),
    audUsuario: hexBigInt(j['audUsuario']),
    audFecha: hexTextoN(j['audFecha']),
    nombreElemento: hexTexto(j['nombreElemento']),
  );

  Map<String, dynamic> toJson() => {
    'idDetLimpieza': idDetLimpieza?.toInt(),
    'idLimpieza': idLimpieza?.toInt(),
    'idElemento': idElemento.toInt(),
    'limpiado': limpiado,
    'obs': obs,
  };

  DetLimpiezaEntity toEntity() => DetLimpiezaEntity(
    idDetLimpieza: idDetLimpieza,
    idLimpieza: idLimpieza,
    idElemento: idElemento,
    limpiado: limpiado,
    codEmpleado: codEmpleado,
    idBitTarea: idBitTarea,
    fechaMarcado: fechaMarcado,
    obs: obs,
    audUsuario: audUsuario,
    audFecha: audFecha,
    nombreElemento: nombreElemento,
  );

  factory DetLimpiezaModel.fromEntity(DetLimpiezaEntity e) => DetLimpiezaModel(
    idDetLimpieza: e.idDetLimpieza,
    idLimpieza: e.idLimpieza,
    idElemento: e.idElemento,
    limpiado: e.limpiado,
    codEmpleado: e.codEmpleado,
    idBitTarea: e.idBitTarea,
    fechaMarcado: e.fechaMarcado,
    obs: e.obs,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
    nombreElemento: e.nombreElemento,
  );
}
