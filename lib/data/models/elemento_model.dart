import 'package:bosque_flutter/data/models/hex_json.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';

/// `Elemento` del backend. `toJson` es el cuerpo de `registrar-elemento`.
class ElementoModel {
  final BigInt? idElemento;
  final String nombre;
  final int estado;
  final BigInt? audUsuario;
  final String? audFecha;

  const ElementoModel({
    this.idElemento,
    required this.nombre,
    this.estado = 1,
    this.audUsuario,
    this.audFecha,
  });

  factory ElementoModel.fromJson(Map<String, dynamic> j) => ElementoModel(
    idElemento: hexBigInt(j['idElemento']),
    nombre: hexTexto(j['nombre']),
    estado: hexIntN(j['estado']) ?? 1,
    audUsuario: hexBigInt(j['audUsuario']),
    audFecha: hexTextoN(j['audFecha']),
  );

  Map<String, dynamic> toJson() => {
    'idElemento': idElemento?.toInt(),
    'nombre': nombre,
    'estado': estado,
  };

  ElementoEntity toEntity() => ElementoEntity(
    idElemento: idElemento,
    nombre: nombre,
    estado: estado,
    audUsuario: audUsuario,
    audFecha: audFecha,
  );

  factory ElementoModel.fromEntity(ElementoEntity e) => ElementoModel(
    idElemento: e.idElemento,
    nombre: e.nombre,
    estado: e.estado,
    audUsuario: e.audUsuario,
    audFecha: e.audFecha,
  );
}
