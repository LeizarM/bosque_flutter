import 'package:bosque_flutter/domain/entities/historial_prestamo_entity.dart';

class HistorialPrestamoModel {
  final int idSolicitud;
  final String fechaSolicitud;
  final String solicitante;
  final String cargo;
  final String coche;
  final String motivo;
  final String estado;
  final String fechaEntrega;
  final String fechaDevolucion;
  final double kilometrajeEntrega;
  final double kilometrajeRecepcion;
  final String entregadoPor;
  final String registradoPor;
  final String sucursal;

  const HistorialPrestamoModel({
    required this.idSolicitud,
    required this.fechaSolicitud,
    required this.solicitante,
    required this.cargo,
    required this.coche,
    required this.motivo,
    required this.estado,
    required this.fechaEntrega,
    required this.fechaDevolucion,
    required this.kilometrajeEntrega,
    required this.kilometrajeRecepcion,
    required this.entregadoPor,
    required this.registradoPor,
    this.sucursal = '',
  });

  factory HistorialPrestamoModel.fromJson(Map<String, dynamic> json) =>
      HistorialPrestamoModel(
        idSolicitud: json['idSolicitud'] ?? 0,
        fechaSolicitud: json['fechaSolicitud'] ?? '',
        solicitante: json['solicitante'] ?? '',
        cargo: json['cargo'] ?? '',
        coche: json['coche'] ?? '',
        motivo: json['motivo'] ?? '',
        estado: json['estado'] ?? '',
        fechaEntrega: json['fechaEntrega'] ?? '',
        fechaDevolucion: json['fechaDevolucion'] ?? '',
        kilometrajeEntrega: (json['kilometrajeEntrega'] ?? 0).toDouble(),
        kilometrajeRecepcion: (json['kilometrajeRecepcion'] ?? 0).toDouble(),
        entregadoPor: json['entregadoPor'] ?? '',
        registradoPor: json['registradoPor'] ?? '',
        sucursal: json['sucursal'] ?? '',
      );

  Map<String, dynamic> toJson() => {
    'idSolicitud': idSolicitud,
    'fechaSolicitud': fechaSolicitud,
    'solicitante': solicitante,
    'cargo': cargo,
    'coche': coche,
    'motivo': motivo,
    'estado': estado,
    'fechaEntrega': fechaEntrega,
    'fechaDevolucion': fechaDevolucion,
    'kilometrajeEntrega': kilometrajeEntrega,
    'kilometrajeRecepcion': kilometrajeRecepcion,
    'entregadoPor': entregadoPor,
    'registradoPor': registradoPor,
    'sucursal': sucursal,
  };

  HistorialPrestamoEntity toEntity() => HistorialPrestamoEntity(
    idSolicitud: idSolicitud,
    fechaSolicitud: fechaSolicitud,
    solicitante: solicitante,
    cargo: cargo,
    coche: coche,
    motivo: motivo,
    estado: estado,
    fechaEntrega: fechaEntrega,
    fechaDevolucion: fechaDevolucion,
    kilometrajeEntrega: kilometrajeEntrega,
    kilometrajeRecepcion: kilometrajeRecepcion,
    entregadoPor: entregadoPor,
    registradoPor: registradoPor,
    sucursal: sucursal,
  );

  factory HistorialPrestamoModel.fromEntity(HistorialPrestamoEntity e) =>
      HistorialPrestamoModel(
        idSolicitud: e.idSolicitud,
        fechaSolicitud: e.fechaSolicitud,
        solicitante: e.solicitante,
        cargo: e.cargo,
        coche: e.coche,
        motivo: e.motivo,
        estado: e.estado,
        fechaEntrega: e.fechaEntrega,
        fechaDevolucion: e.fechaDevolucion,
        kilometrajeEntrega: e.kilometrajeEntrega,
        kilometrajeRecepcion: e.kilometrajeRecepcion,
        entregadoPor: e.entregadoPor,
        registradoPor: e.registradoPor,
        sucursal: e.sucursal,
      );
}
