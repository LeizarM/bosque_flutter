import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';

/// `RevisionMensual` del backend. `toJson` es el cuerpo de
/// `registrar-revision`: esperados y cumplidos los recalcula el servidor.
class RevisionMensualModel {
  final BigInt? idRevision;
  final BigInt idPredio;
  final int anio;
  final int mes;
  final BigInt? idBitTarea;
  final BigInt? codEmpleadoRevisor;
  final int esperados;
  final int cumplidos;
  final int estado;
  final String? obs;
  final String? fechaRevisado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final BigInt? codSucursal;
  final String nombreSucursal;

  const RevisionMensualModel({
    this.idRevision,
    required this.idPredio,
    required this.anio,
    required this.mes,
    this.idBitTarea,
    this.codEmpleadoRevisor,
    this.esperados = 0,
    this.cumplidos = 0,
    this.estado = 0,
    this.obs,
    this.fechaRevisado,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.codSucursal,
    this.nombreSucursal = '',
  });

  factory RevisionMensualModel.fromJson(Map<String, dynamic> j) =>
      RevisionMensualModel(
        idRevision: hexBigInt(j['idRevision']),
        idPredio: hexBigInt(j['idPredio']) ?? BigInt.zero,
        anio: hexInt(j['anio']),
        mes: hexInt(j['mes']),
        idBitTarea: hexBigInt(j['idBitTarea']),
        codEmpleadoRevisor: hexBigInt(j['codEmpleadoRevisor']),
        esperados: hexInt(j['esperados']),
        cumplidos: hexInt(j['cumplidos']),
        estado: hexInt(j['estado']),
        obs: hexTextoN(j['obs']),
        fechaRevisado: hexTextoN(j['fechaRevisado']),
        audUsuario: hexBigInt(j['audUsuario']),
        audFecha: hexTextoN(j['audFecha']),
        nombrePredio: hexTexto(j['nombrePredio']),
        codSucursal: hexBigInt(j['codSucursal']),
        nombreSucursal: hexTexto(j['nombreSucursal']),
      );

  Map<String, dynamic> toJson() => {
    'idRevision': idRevision?.toInt(),
    'idPredio': idPredio.toInt(),
    'anio': anio,
    'mes': mes,
    'estado': estado,
    'obs': obs,
    // La ocurrencia mensual del revisor: el servidor cierra la tarea con ella.
    if (idBitTarea != null) 'idBitTarea': idBitTarea!.toInt(),
  };

  RevisionMensualEntity toEntity() => RevisionMensualEntity(
    idRevision: idRevision,
    idPredio: idPredio,
    anio: anio,
    mes: mes,
    idBitTarea: idBitTarea,
    codEmpleadoRevisor: codEmpleadoRevisor,
    esperados: esperados,
    cumplidos: cumplidos,
    estado: estado,
    obs: obs,
    fechaRevisado: fechaRevisado,
    audUsuario: audUsuario,
    audFecha: audFecha,
    nombrePredio: nombrePredio,
    codSucursal: codSucursal,
    nombreSucursal: nombreSucursal,
  );

  factory RevisionMensualModel.fromEntity(RevisionMensualEntity e) =>
      RevisionMensualModel(
        idRevision: e.idRevision,
        idPredio: e.idPredio,
        anio: e.anio,
        mes: e.mes,
        idBitTarea: e.idBitTarea,
        codEmpleadoRevisor: e.codEmpleadoRevisor,
        esperados: e.esperados,
        cumplidos: e.cumplidos,
        estado: e.estado,
        obs: e.obs,
        fechaRevisado: e.fechaRevisado,
        audUsuario: e.audUsuario,
        audFecha: e.audFecha,
        nombrePredio: e.nombrePredio,
        codSucursal: e.codSucursal,
        nombreSucursal: e.nombreSucursal,
      );
}
