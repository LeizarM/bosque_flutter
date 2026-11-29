import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/utils/afectados_gramaje.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';

ArticuloPrecioEntity _a(String cod, int familia, double gramaje) =>
    ArticuloPrecioEntity(
      codArticulo: cod,
      codigoFamilia: familia,
      datoArt: 'ART $cod',
      datoArtExt: '',
      stock: 1,
      utm: 0,
      unidadMedida: '',
      gramajeSap: gramaje,
      audUsuario: BigInt.zero,
      audFecha: null,
    );

FamiliaBasica _f(int codigo, [String proveedor = 'P', double costo = 900]) =>
    (codigo: codigo, proveedor: proveedor, costoTM: costo);

void main() {
  group('familiasAfectadas', () {
    test('solo entran las familias con articulos de ese gramaje', () {
      final r = familiasAfectadas(
        familias: [_f(8001), _f(8002), _f(8300)],
        articulosPorFamilia: {
          8001: [_a('B', 8001, 90), _a('A', 8001, 90), _a('C', 8001, 60)],
          8002: [_a('D', 8002, 90)],
          8300: [_a('E', 8300, 115)],
        },
        gramaje: 90,
      );

      expect(r.map((f) => f.codigo), [8001, 8002]);
      expect(r.first.deEsteGramaje.map((a) => a.codArticulo), ['A', 'B']);
    });

    test('cuenta los articulos de la familia con otros gramajes', () {
      final r = familiasAfectadas(
        familias: [_f(8001)],
        articulosPorFamilia: {
          8001: [_a('A', 8001, 90), _a('B', 8001, 60), _a('C', 8001, 60)],
        },
        gramaje: 90,
      );

      expect(r.single.total, 3);
      expect(r.single.deEsteGramaje, hasLength(1));
      expect(r.single.otros, 2);
    });

    test('compara a centesimas y no cuenta los articulos sin gramaje', () {
      final r = familiasAfectadas(
        familias: [_f(1)],
        articulosPorFamilia: {
          1: [_a('A', 1, 48.8), _a('B', 1, 48.80000001), _a('C', 1, 0)],
        },
        gramaje: 48.8,
      );

      expect(r.single.deEsteGramaje.map((a) => a.codArticulo), ['A', 'B']);
    });

    test('una familia sin articulos cargados no entra', () {
      final r = familiasAfectadas(
        familias: [_f(1)],
        articulosPorFamilia: const {},
        gramaje: 90,
      );

      expect(r, isEmpty);
    });

    test('salen ordenadas por codigo de familia', () {
      final r = familiasAfectadas(
        familias: [_f(8005), _f(8001)],
        articulosPorFamilia: {
          8005: [_a('A', 8005, 90)],
          8001: [_a('B', 8001, 90)],
        },
        gramaje: 90,
      );

      expect(r.map((f) => f.codigo), [8001, 8005]);
    });
  });
}
