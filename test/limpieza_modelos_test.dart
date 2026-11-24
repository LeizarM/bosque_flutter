import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/data/models/det_limpieza_model.dart';
import 'package:bosque_flutter/data/models/elemento_model.dart';
import 'package:bosque_flutter/data/models/limpieza_model.dart';
import 'package:bosque_flutter/data/models/predio_elemento_model.dart';
import 'package:bosque_flutter/data/models/predio_model.dart';
import 'package:bosque_flutter/data/models/revision_mensual_model.dart';

/// JSON del contrato (MODELO_DATOS.md §5) a entidad y de vuelta al cuerpo de
/// escritura: ids BigInt, fechas como texto y nada de auditoría ni de solo lectura.
void main() {
  test(
    'Predio: lee los atributos y el cuerpo de registrar no lleva auditoría',
    () {
      final m = PredioModel.fromJson({
        'idPredio': 4,
        'codSucursal': 3,
        'nombre': 'Predio Central',
        'estado': 1,
        'audUsuario': 12,
        'audFecha': '2026-11-23 08:00:00',
        'nombreSucursal': 'La Paz',
      });
      final e = m.toEntity();
      expect(e.idPredio, BigInt.from(4));
      expect(e.codSucursal, BigInt.from(3));
      expect(e.nombreSucursal, 'La Paz');
      expect(e.audUsuario, BigInt.from(12));
      expect(PredioModel.fromEntity(e).toJson(), {
        'idPredio': 4,
        'codSucursal': 3,
        'nombre': 'Predio Central',
        'estado': 1,
      });
    },
  );

  test('Predio nuevo: idPredio null viaja como null (el servidor inserta)', () {
    final json = PredioModel(codSucursal: BigInt.one, nombre: 'Nuevo').toJson();
    expect(json['idPredio'], isNull);
  });

  test('Elemento', () {
    final e =
        ElementoModel.fromJson({
          'idElemento': 2,
          'nombre': 'Gradas',
          'estado': 0,
        }).toEntity();
    expect(e.idElemento, BigInt.two);
    expect(e.activo, isFalse);
    expect(ElementoModel.fromEntity(e).toJson().keys, [
      'idElemento',
      'nombre',
      'estado',
    ]);
  });

  test(
    'PredioElemento: fechaFin nula y nombres de solo lectura fuera del cuerpo',
    () {
      final e =
          PredioElementoModel.fromJson({
            'idPredioElemento': 8,
            'idPredio': 4,
            'idElemento': 2,
            'fechaInicio': '2026-01-01',
            'fechaFin': null,
            'estado': 1,
            'nombrePredio': 'Predio Central',
            'nombreElemento': 'Gradas',
          }).toEntity();
      expect(e.fechaInicio, '2026-01-01');
      expect(e.fechaFin, isNull);
      expect(e.nombreElemento, 'Gradas');
      final json = PredioElementoModel.fromEntity(e).toJson();
      expect(json['fechaFin'], isNull);
      expect(json.containsKey('nombrePredio'), isFalse);
      expect(json['idPredioElemento'], 8);
    },
  );

  test('Limpieza y DetLimpieza', () {
    final l =
        LimpiezaModel.fromJson({
          'idLimpieza': 40,
          'idPredio': 4,
          'fecha': '2026-10-05',
          'obs': null,
          'nombrePredio': 'Predio Central',
          'elementosLimpiados': 3,
        }).toEntity();
    expect(l.fecha, '2026-10-05');
    expect(l.elementosLimpiados, 3);
    expect(l.obs, isNull);

    final d =
        DetLimpiezaModel.fromJson({
          'idDetLimpieza': 1,
          'idLimpieza': 40,
          'idElemento': 2,
          'limpiado': true,
          'codEmpleado': 77,
          'idBitTarea': 900,
          'fechaMarcado': '2026-10-05 07:40:00',
          'nombreElemento': 'Gradas',
        }).toEntity();
    expect(d.limpiado, isTrue);
    expect(d.codEmpleado, BigInt.from(77));
    expect(d.idBitTarea, BigInt.from(900));
    // Sin `limpiado` (elemento nunca marcado) es false, no un error.
    expect(
      DetLimpiezaModel.fromJson({'idElemento': 2}).toEntity().limpiado,
      isFalse,
    );
  });

  test('RevisionMensual: porcentaje y cuerpo de registrar-revision', () {
    final e =
        RevisionMensualModel.fromJson({
          'idPredio': 4,
          'anio': 2026,
          'mes': 10,
          'esperados': 26,
          'cumplidos': 13,
          'estado': 0,
          'nombrePredio': 'Predio Central',
          'codSucursal': 3,
          'nombreSucursal': 'La Paz',
        }).toEntity();
    expect(e.idRevision, isNull);
    expect(e.porcentaje, 50);
    expect(e.codSucursal, BigInt.from(3));
    expect(
      RevisionMensualModel(
        idRevision: BigInt.from(5),
        idPredio: BigInt.from(4),
        anio: 2026,
        mes: 10,
        estado: 2,
        obs: 'Faltó',
        esperados: 26,
      ).toJson(),
      {
        'idRevision': 5,
        'idPredio': 4,
        'anio': 2026,
        'mes': 10,
        'estado': 2,
        'obs': 'Faltó',
      },
    );
  });

  test('porcentaje sin esperados es 0 y no divide por cero', () {
    final e =
        RevisionMensualModel.fromJson({
          'idPredio': 1,
          'anio': 2026,
          'mes': 1,
        }).toEntity();
    expect(e.porcentaje, 0);
  });
}
