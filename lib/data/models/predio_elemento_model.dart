import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';

/// `PredioElemento` del backend. `toJson` es el cuerpo de
/// `registrar-predio-elemento`; los nombres son de solo lectura.
class PredioElementoModel {
  final BigInt? idPredioElemento;
  final BigInt idPredio;
  final BigInt idElemento;
  final String fechaInicio;
  final String? fechaFin;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final String nombreElemento;

  const PredioElementoModel({
    this.idPredioElemento,
    required this.idPredio,
    required this.idElemento,
    required this.fechaInicio,
    this.fechaFin,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.nombreElemento = '',
  });

  factory PredioElementoModel.fromJson(Map<String, dynamic> j) =>
      PredioElementoModel(
        idPredioElemento: hexBigInt(j['idPredioElemento']),
        idPredio: hexBigInt(j['idPredio']) ?? BigInt.zero,
        idElemento: hexBigInt(j['idElemento']) ?? BigInt.zero,
        fechaInicio: hexTexto(j['fechaInicio']),
        fechaFin: hexTextoN(j['fechaFin']),
        estado: hexIntN(j['estado']) ?? 1,
        audUsuario: hexBigInt(j['audUsuario']),
        audFecha: hexTextoN(j['audFecha']),
        nombrePredio: hexTexto(j['nombrePredio']),
        nombreElemento: hexTexto(j['nombreElemento']),
      );

  Map<String, dynamic> toJson() => {
    'idPredioElemento': idPredioElemento?.toInt(),
    'idPredio': idPredio.toInt(),
    'idElemento': idElemento.toInt(),
    'fechaInicio': fechaInicio,
    'fechaFin': fechaFin,
    'estado': estado,
  };

  PredioElementoEntity toEntity() => PredioElementoEntity(
    idPredioElemento: idPredioElemento,
    idPredio: idPredio,
    idElemento: idElemento,
    fechaInicio: fechaInicio,
    fechaFin: fechaFin,
    estado: estado,
    audUsuario: audUsuario,
    audFecha: audFecha,
    nombrePredio: nombrePredio,
    nombreElemento: nombreElemento,
  );

  factory PredioElementoModel.fromEntity(PredioElementoEntity e) =>
      PredioElementoModel(
        idPredioElemento: e.idPredioElemento,
        idPredio: e.idPredio,
        idElemento: e.idElemento,
        fechaInicio: e.fechaInicio,
        fechaFin: e.fechaFin,
        estado: e.estado,
        audUsuario: e.audUsuario,
        audFecha: e.audFecha,
        nombrePredio: e.nombrePredio,
        nombreElemento: e.nombreElemento,
      );
}
