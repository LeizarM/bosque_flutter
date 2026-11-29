import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/utils/orden_natural.dart';

List<String> _ord(List<String> l) => ordenadosPor(l, (s) => s);

void main() {
  group('compararNatural', () {
    test('no distingue mayusculas ni minusculas', () {
      expect(compararNatural('abc', 'ABC'), 0);
      expect(compararNatural('Zeta', 'alfa'), greaterThan(0));
      expect(_ord(['beta', 'Alfa', 'CHARLIE']), ['Alfa', 'beta', 'CHARLIE']);
    });

    test('no distingue tildes: a = á y la ñ cuenta como n', () {
      expect(compararNatural('Álvaro', 'alvaro'), 0);
      expect(compararNatural('Ñandu', 'nandu'), 0);
      // Con tilde no se va al final del alfabeto.
      expect(_ord(['Zapato', 'Árbol', 'Bota']), ['Árbol', 'Bota', 'Zapato']);
      expect(_ord(['Ocaso', 'Ñoño', 'Mesa']), ['Mesa', 'Ñoño', 'Ocaso']);
    });

    test('las rachas de digitos se comparan como numero', () {
      expect(compararNatural('Lista 2', 'Lista 10'), lessThan(0));
      expect(compararNatural('50 a 57 g', '100 a 120 g'), lessThan(0));
      expect(_ord(['Lista 10', 'Lista 2', 'Lista 1', 'Lista 12', 'Lista 3']), [
        'Lista 1',
        'Lista 2',
        'Lista 3',
        'Lista 10',
        'Lista 12',
      ]);
      expect(_ord(['100 a 120 g', '50 a 57 g', '57 a 90 g']), [
        '50 a 57 g',
        '57 a 90 g',
        '100 a 120 g',
      ]);
    });

    test('numero dentro del texto y ceros a la izquierda', () {
      expect(
        compararNatural('Sucursal 6 Cochabamba', 'Sucursal 12 Central'),
        lessThan(0),
      );
      expect(compararNatural('Lista 02', 'Lista 10'), lessThan(0));
      // Mismo valor: queda en orden de entrada, no se inventa un desempate.
      expect(compararNatural('Lista 02', 'Lista 2'), 0);
      // Un numero enorme no se desborda.
      expect(
        compararNatural('x 99999999999999999999', 'x 100000000000000000000'),
        lessThan(0),
      );
    });

    test('un prefijo va antes que el texto que lo extiende', () {
      expect(compararNatural('MEDIANO', 'MEDIANO A'), lessThan(0));
      expect(compararNatural('MEDIANO A', 'MEDIANO B'), lessThan(0));
      expect(compararNatural('', 'a'), lessThan(0));
    });

    test('los tipos de papel quedan alfabeticos', () {
      expect(
        _ord([
          'PESADO',
          'MEDIANO B',
          'OTROS',
          'LIVIANO',
          'MEDIANO',
          'MEDIANO A',
        ]),
        ['LIVIANO', 'MEDIANO', 'MEDIANO A', 'MEDIANO B', 'OTROS', 'PESADO'],
      );
    });
  });

  group('ordenadosPor', () {
    test('ordena por la etiqueta y no por el id', () {
      final items = [(3, 'Beta'), (1, 'Gamma'), (2, 'Alfa')];
      expect(ordenadosPor(items, (e) => e.$2).map((e) => e.$1), [2, 3, 1]);
    });

    test('devuelve una copia: no toca la lista de entrada', () {
      final entrada = ['b', 'a'];
      final salida = _ord(entrada);
      expect(entrada, ['b', 'a']);
      expect(salida, ['a', 'b']);
      expect(identical(entrada, salida), isFalse);
    });

    test('es estable ante empates', () {
      // Misma etiqueta salvo mayusculas y tildes: debe respetar el orden de
      // entrada, aunque sean muchos elementos (List.sort por si sola no lo es).
      final items = [
        for (var i = 0; i < 100; i++) (i, i.isEven ? 'Álamo' : 'alamo'),
        (1000, 'Abeto'),
      ];
      final r = ordenadosPor(items, (e) => e.$2);
      expect(r.first.$1, 1000);
      expect(r.skip(1).map((e) => e.$1), [for (var i = 0; i < 100; i++) i]);
    });

    test('acepta cualquier Iterable y una lista vacia', () {
      expect(ordenadosPor(<String>[], (s) => s), isEmpty);
      expect(ordenadosPor({'b', 'a'}, (s) => s), ['a', 'b']);
    });
  });
}
