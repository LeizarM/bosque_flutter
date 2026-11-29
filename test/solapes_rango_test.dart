import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/utils/solapes_rango.dart';

RangoTipo _r(
  String tipo,
  double min,
  double max, {
  int grupo = 26,
  String nombre = 'Adhesivo Brillo',
}) => RangoTipo(
  idGrpFamiliaSap: grupo,
  grupo: nombre,
  idTipo: tipo.hashCode & 0xFFFF,
  tipo: tipo,
  min: min,
  max: max,
);

void main() {
  group('rangosSePisan', () {
    test('rangos separados no se pisan', () {
      expect(
        rangosSePisan(_r('LIVIANO', 35, 65), _r('MEDIANO', 66, 240)),
        isFalse,
      );
    });

    test('rangos que comparten valores se pisan', () {
      expect(
        rangosSePisan(_r('LIVIANO', 35, 65), _r('MEDIANO', 50, 240)),
        isTrue,
      );
    });

    test('tocarse en un extremo cuenta (inclusivo)', () {
      expect(
        rangosSePisan(_r('LIVIANO', 35, 65), _r('MEDIANO', 65, 240)),
        isTrue,
      );
      expect(
        rangosSePisan(_r('MEDIANO', 65, 240), _r('LIVIANO', 35, 65)),
        isTrue,
      );
    });

    test('un rango dentro de otro se pisa', () {
      expect(
        rangosSePisan(_r('LIVIANO', 0, 500), _r('MEDIANO', 50, 240)),
        isTrue,
      );
    });

    test('rangos identicos no cuentan: es todos los gramajes a proposito', () {
      expect(
        rangosSePisan(_r('LIVIANO', 0, 999), _r('MEDIANO', 0, 999)),
        isFalse,
      );
    });

    test('mismo min pero distinto max si se pisa', () {
      expect(
        rangosSePisan(_r('LIVIANO', 0, 100), _r('MEDIANO', 0, 999)),
        isTrue,
      );
    });

    test('OTROS no cuenta, en mayusculas o no', () {
      expect(
        rangosSePisan(_r('OTROS', 0, 500), _r('MEDIANO', 50, 240)),
        isFalse,
      );
      expect(
        rangosSePisan(_r('MEDIANO', 50, 240), _r('otros ', 0, 500)),
        isFalse,
      );
    });

    test('compara en centesimas: 65,01 no pisa a 65,00', () {
      expect(
        rangosSePisan(_r('LIVIANO', 35, 65), _r('MEDIANO', 65.01, 240)),
        isFalse,
      );
    });
  });

  group('contarSolapes', () {
    test('cuenta cada par', () {
      final filas = [
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 50, 240),
        _r('PESADO', 200, 350),
      ];
      // L-M y M-P se pisan; L-P no.
      expect(contarSolapes(filas), 2);
    });

    test('sin filas o con una sola no hay pares', () {
      expect(contarSolapes(const []), 0);
      expect(contarSolapes([_r('LIVIANO', 1, 2)]), 0);
    });
  });

  group('sugerirCorreccion', () {
    test('sube el min del alto a bajo.max + 0,01 y no toca el max', () {
      final s = sugerirCorreccion([
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 50, 240),
        _r('PESADO', 250, 350),
      ]);
      expect(s, hasLength(1));
      expect(s.single.fila.tipo, 'MEDIANO');
      expect(s.single.minNuevo, 65.01);
      expect(s.single.nuevo.max, 240);
    });

    test('no importa el orden en que lleguen las filas', () {
      final s = sugerirCorreccion([
        _r('PESADO', 250, 350),
        _r('MEDIANO', 50, 240),
        _r('LIVIANO', 35, 65),
      ]);
      expect(s.single.minNuevo, 65.01);
    });

    test('tocarse en el extremo: 65 con 65 pasa a 65,01', () {
      final s = sugerirCorreccion([
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 65, 240),
      ]);
      expect(s.single.minNuevo, 65.01);
    });

    test('encadena dos pares usando siempre el max original', () {
      final s = sugerirCorreccion([
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 50, 240),
        _r('PESADO', 200, 350),
      ]);
      expect(s.map((x) => (x.fila.tipo, x.minNuevo)), [
        ('MEDIANO', 65.01),
        ('PESADO', 240.01),
      ]);
    });

    test('redondea a 2 decimales', () {
      final s = sugerirCorreccion([
        _r('LIVIANO', 10, 64.99),
        _r('MEDIANO', 50, 240),
      ]);
      expect(s.single.minNuevo, 65.0);
    });

    test('sin sugerencia cuando el alto.max < bajo.max + 0,01', () {
      // El mediano termina en 65: subirle el min a 65,01 lo dejaria al reves.
      expect(
        sugerirCorreccion([_r('LIVIANO', 35, 65), _r('MEDIANO', 50, 65)]),
        isEmpty,
      );
      // El mediano esta entero dentro del liviano.
      expect(
        sugerirCorreccion([_r('LIVIANO', 35, 100), _r('MEDIANO', 50, 70)]),
        isEmpty,
      );
    });

    test('alto.max justo igual a bajo.max + 0,01 si alcanza', () {
      final s = sugerirCorreccion([
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 50, 65.01),
      ]);
      expect(s.single.minNuevo, 65.01);
    });

    test('un tipo desconocido no genera sugerencia y OTROS tampoco', () {
      expect(
        sugerirCorreccion([_r('LIVIANO', 35, 65), _r('EXTRA PESADO', 50, 240)]),
        isEmpty,
      );
      expect(
        sugerirCorreccion([_r('LIVIANO', 35, 65), _r('OTROS', 50, 240)]),
        isEmpty,
      );
    });

    test('los nombres se comparan en mayusculas y sin espacios sobrantes', () {
      final s = sugerirCorreccion([
        _r('Liviano ', 35, 65),
        _r('mediano', 50, 240),
      ]);
      expect(s.single.minNuevo, 65.01);
    });

    test('rangos identicos no generan sugerencia', () {
      expect(
        sugerirCorreccion([_r('LIVIANO', 0, 999), _r('MEDIANO', 0, 999)]),
        isEmpty,
      );
    });
  });

  group('detectarGruposARevisar', () {
    test('marca solo los grupos con un par que se pisa', () {
      final grupos = detectarGruposARevisar([
        // Se pisa.
        _r('LIVIANO', 35, 65),
        _r('MEDIANO', 50, 240),
        _r('PESADO', 250, 350),
        // Sin solape.
        _r('LIVIANO', 35, 65, grupo: 8, nombre: 'Couche'),
        _r('MEDIANO', 66, 240, grupo: 8, nombre: 'Couche'),
        // Rangos identicos: todos los gramajes.
        _r('LIVIANO', 0, 999, grupo: 12, nombre: 'Kraft'),
        _r('MEDIANO', 0, 999, grupo: 12, nombre: 'Kraft'),
        // OTROS pisando a todos: no cuenta.
        _r('LIVIANO', 35, 65, grupo: 13, nombre: 'Termico'),
        _r('OTROS', 0, 999, grupo: 13, nombre: 'Termico'),
        // Un solo tipo.
        _r('PESADO', 1, 2, grupo: 14, nombre: 'Solo'),
      ]);

      expect(grupos.map((g) => g.grupo), ['Adhesivo Brillo']);
      final g = grupos.single;
      expect(g.idGrpFamiliaSap, 26);
      expect(g.solapes, 1);
      expect(g.tieneSugerencia, isTrue);
      expect(g.sugerencias.single.minNuevo, 65.01);
      expect(g.solapesConSugerencias, 0);
    });

    test('grupo sin sugerencia queda para corregir a mano', () {
      final g =
          detectarGruposARevisar([
            _r('LIVIANO', 40, 100, grupo: 10, nombre: 'Bond'),
            _r('MEDIANO', 50, 70, grupo: 10, nombre: 'Bond'),
          ]).single;
      expect(g.tieneSugerencia, isFalse);
      expect(g.solapesConSugerencias, 1);
    });

    test('ordena los grupos en orden natural y las filas por tipo', () {
      final grupos = detectarGruposARevisar([
        for (final (id, n) in [
          (2, 'Grupo 10'),
          (1, 'Grupo 2'),
          (3, 'Grupo 1'),
        ]) ...[
          _r('PESADO', 50, 300, grupo: id, nombre: n),
          _r('OTROS', 0, 5, grupo: id, nombre: n),
          _r('LIVIANO', 10, 60, grupo: id, nombre: n),
        ],
      ]);
      expect(grupos.map((g) => g.grupo), ['Grupo 1', 'Grupo 2', 'Grupo 10']);
      expect(grupos.first.filas.map((f) => f.tipo), [
        'LIVIANO',
        'PESADO',
        'OTROS',
      ]);
    });

    test('sin filas no hay nada que revisar', () {
      expect(detectarGruposARevisar(const []), isEmpty);
    });
  });
}
