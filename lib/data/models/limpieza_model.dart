import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/limpieza_entity.dart';

/// `Limpieza` del backend: solo se lee (la escritura va por `marcar-elemento`).
/// `toJson` deja fuera lo de solo lectura y la auditoría.
class LimpiezaModel {
  final BigInt? idLimpieza;
  final BigInt idPredio;
  final String fecha;
  final String? obs;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombrePredio;
  final int elementosLimpiados;

  const LimpiezaModel({
    this.idLimpieza,
    required this.idPredio,
    required this.fecha,
    this.obs,
    this.audUsuario,
    this.audFecha,
    this.nombrePredio = '',
    this.elementosLimpiados = 0,
  });

  factory LimpiezaModel.fromJson(Map<String, dynamic> j) => LimpiezaModel(
    idLimpieza: hexBigInt(j['idLimpieza']),
    idPredio: hexBigInt(j['idPredio']) ?? BigInt.zero,
    fecha: hexTexto(j['fecha']),
    obs: hexTextoN(j['obs']),
    audUsuario: hexBigInt(j['audUsuario']),
    audFecha: hexTextoN(j['audFecha']),
    nombrePredio: hexTexto(j['nombrePredio']),
    elementosLimpiados: hexInt(j['elementosLimpiados']),
  );

  Map<String, dynamic> toJson() => {
    'idLimpieza': idLimpieza?.toInt(),
    'idPredio': idPredio.toInt(),
    'fecha': fecha,
    'obs': obs,
  };

  LimpiezaEntity toEntity() => LimpiezaEntity(
    idLimpieza: idLimpieza,
    idPredio: idPredio,
    fecha: fecha,
    obs: obs,
    audUsuario: audUsuario,
    audFecha: audFecha,
    nombrePredio: nombrePredio,
    elementosLimpiados: elementosLimpiados,
  );

  factory LimpiezaModel.fromEntity(LimpiezaEntity e) => LimpiezaModel(
    idLimpieza: e.idLimpieza,
    idPredio: e.idPredio,
    fecha: e.fecha,
    obs: e.obs,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
    nombrePredio: e.nombrePredio,
    elementosLimpiados: e.elementosLimpiados,
  );
}
