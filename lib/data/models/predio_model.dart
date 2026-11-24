import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';

/// `Predio` del backend. `toJson` es el cuerpo de `registrar-predio`: el
/// usuario sale del token y [nombreSucursal] es de solo lectura.
class PredioModel {
  final BigInt? idPredio;
  final BigInt codSucursal;
  final String nombre;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;
  final String nombreSucursal;

  const PredioModel({
    this.idPredio,
    required this.codSucursal,
    required this.nombre,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
    this.nombreSucursal = '',
  });

  factory PredioModel.fromJson(Map<String, dynamic> j) => PredioModel(
    idPredio: hexBigInt(j['idPredio']),
    codSucursal: hexBigInt(j['codSucursal']) ?? BigInt.zero,
    nombre: hexTexto(j['nombre']),
    estado: hexIntN(j['estado']) ?? 1,
    audUsuario: hexBigInt(j['audUsuario']),
    audFecha: hexTextoN(j['audFecha']),
    nombreSucursal: hexTexto(j['nombreSucursal']),
  );

  Map<String, dynamic> toJson() => {
    'idPredio': idPredio?.toInt(),
    'codSucursal': codSucursal.toInt(),
    'nombre': nombre,
    'estado': estado,
  };

  PredioEntity toEntity() => PredioEntity(
    idPredio: idPredio,
    codSucursal: codSucursal,
    nombre: nombre,
    estado: estado,
    audUsuario: audUsuario,
    audFecha: audFecha,
    nombreSucursal: nombreSucursal,
  );

  factory PredioModel.fromEntity(PredioEntity e) => PredioModel(
    idPredio: e.idPredio,
    codSucursal: e.codSucursal,
    nombre: e.nombre,
    estado: e.estado,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
    nombreSucursal: e.nombreSucursal,
  );
}
