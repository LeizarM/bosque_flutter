import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/utils/alcance_familias.dart';
import 'package:bosque_flutter/core/utils/formato_gramaje.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';

// Datos con la forma de la base de PRUEBA. El tipo de un articulo es el de su
// familia.

ArticuloPrecioEntity _art(String cod, int familia, double gramaje) =>
    ArticuloPrecioEntity(
      codArticulo: cod,
      codigoFamilia: familia,
      datoArt: '',
      datoArtExt: '',
      stock: 0,
      utm: 0,
      unidadMedida: '',
      gramajeSap: gramaje,
      audUsuario: BigInt.zero,
      audFecha: null,
    );

const _couche = 'Couche';
const _bond = 'Papel Bond Blanco';

FamiliaAlcance _fam(
  int codigo,
  String grupo, {
  String tipo = 'MEDIANO',
  String proveedor = 'SUZANO',
}) => FamiliaAlcance(
  codigo: codigo,
  grupo: grupo,
  tipo: tipo,
  proveedor: proveedor,
);

/// [dentro] articulos en el gramaje [g] y [fuera] en [gFuera], todos de [familia].
Map<int, List<ArticuloPrecioEntity>> _articulos(
  Map<int, (int dentro, int fuera)> cantidades, {
  required double g,
  required double gFuera,
}) => {
  for (final e in cantidades.entries)
    e.key: [
      for (var i = 0; i < e.value.$1; i++) _art('${e.key}-d$i', e.key, g),
      for (var i = 0; i < e.value.$2; i++) _art('${e.key}-f$i', e.key, gFuera),
    ],
};

void main() {
  // Couche: 11 familias con articulos entre 115 y 150 g, 8 de ellas parciales
  // (dentro, total): 20/33, 1/4, 8/9, 10/15, 10/14, 16/20, 5/5, 4/7, 3/3, 5/5, 6/11.
  final couche = {
    8300: (20, 13),
    8301: (1, 3),
    8302: (8, 1),
    8303: (10, 5),
    8304: (10, 4),
    8305: (16, 4),
    8306: (5, 0),
    8307: (4, 3),
    8308: (3, 0),
    8309: (5, 0),
    8599: (6, 5),
    8310: (0, 12), // solo 90 g: queda fuera del rango
  };
  final familiasCouche = [for (final c in couche.keys) _fam(c, _couche)];
  final articulosCouche = _articulos(couche, g: 128, gFuera: 90);

  ResultadoAlcance couchePor(FiltroAlcance f) => aplicarAlcance(
    familias: familiasCouche,
    articulosPorFamilia: articulosCouche,
    filtro: f,
  );

  group('Couche entre 115 y 150 g', () {
    final r = couchePor(
      const FiltroAlcance(gramajeDesde: 115, gramajeHasta: 150),
    );

    test('11 familias, 88 articulos y 8 parciales', () {
      expect(r.familias.length, 11);
      expect(r.articulos, 88);
      expect(r.cantidadParciales, 8);
      expect(r.familias, isNot(contains(8310)));
    });

    test('cada parcial dice cuantos de sus articulos entran', () {
      expect(r.parciales[8300], (dentro: 20, total: 33));
      expect(r.parciales[8301], (dentro: 1, total: 4));
      expect(r.parciales[8599], (dentro: 6, total: 11));
      expect(r.parciales.containsKey(8306), isFalse);
    });

    test('solo familias completas deja las 3 que entran enteras', () {
      final c = couchePor(
        const FiltroAlcance(
          gramajeDesde: 115,
          gramajeHasta: 150,
          soloCompletas: true,
        ),
      );
      expect(c.familias, [8306, 8308, 8309]);
      expect(c.articulos, 13);
      expect(c.cantidadParciales, 0);
    });

    test('los extremos del rango entran', () {
      final e = aplicarAlcance(
        familias: [_fam(1, _couche)],
        articulosPorFamilia: {
          1: [_art('a', 1, 115), _art('b', 1, 150), _art('c', 1, 150.01)],
        },
        filtro: const FiltroAlcance(gramajeDesde: 115, gramajeHasta: 150),
      );
      expect(e.articulos, 2);
      expect(e.parciales[1], (dentro: 2, total: 3));
    });
  });

  group('Papel Bond Blanco + PESADO', () {
    // 7 familias PESADO con 39 articulos de 150 g; dos de ellas tienen ademas
    // dos de 70 g. La 108 es MEDIANO y solo tiene 70 g.
    final pesados = {
      101: (6, 2),
      102: (6, 2),
      103: (6, 0),
      104: (6, 0),
      105: (5, 0),
      106: (5, 0),
      107: (5, 0),
      108: (0, 4),
    };
    final familias = [
      for (final c in pesados.keys)
        _fam(c, _bond, tipo: c == 108 ? 'MEDIANO' : 'PESADO'),
    ];
    final articulos = {
      ..._articulos(pesados, g: 150, gFuera: 70),
      109: <ArticuloPrecioEntity>[], // sin articulos
    };
    final todas = [...familias, _fam(109, _bond, tipo: 'PESADO')];

    ResultadoAlcance bondPesado([String tipo = 'PESADO', double? g]) =>
        aplicarAlcance(
          familias: todas,
          articulosPorFamilia: articulos,
          filtro: FiltroAlcance(
            grupo: _bond,
            tipo: tipo,
            gramajeDesde: g,
            gramajeHasta: g,
          ),
        );

    test('el tipo decide por la familia: sin parciales', () {
      final r = bondPesado();
      // La 109 no tiene articulos y es PESADO: entra.
      expect(r.familias, [101, 102, 103, 104, 105, 106, 107, 109]);
      expect(r.articulos, 43);
      expect(r.cantidadParciales, 0);
    });

    test('el tipo se compara sin importar mayusculas', () {
      expect(bondPesado('pesado').familias.length, 8);
    });

    test('tipo y gramaje juntos: las de 70 g quedan parciales', () {
      final r = bondPesado('PESADO', 150);
      expect(r.familias, [101, 102, 103, 104, 105, 106, 107]);
      expect(r.articulos, 39);
      expect(r.parciales.keys, [101, 102]);
      expect(r.parciales[101], (dentro: 6, total: 8));
    });

    test('el gramaje de un articulo no cambia su tipo', () {
      final r = aplicarAlcance(
        familias: [_fam(1, _couche, tipo: 'LIVIANO')],
        articulosPorFamilia: {
          1: [_art('a', 1, 113), _art('b', 1, 90), _art('c', 1, 157)],
        },
        filtro: const FiltroAlcance(tipo: 'MEDIANO A'),
      );
      expect(r.familias, isEmpty);
    });
  });

  group('Gramaje exacto', () {
    test('mismo valor en desde y hasta', () {
      final r = couchePor(
        const FiltroAlcance(gramajeDesde: 90, gramajeHasta: 90),
      );
      // Solo los de 90 g: 13+3+1+5+4+4+0+3+0+0+5 en las familias con fuera,
      // mas los 12 de 8310.
      expect(r.articulos, 13 + 3 + 1 + 5 + 4 + 4 + 3 + 5 + 12);
      expect(r.familias, contains(8310));
    });

    test('un articulo sin gramaje no entra en un filtro por gramaje', () {
      final r = aplicarAlcance(
        familias: [_fam(1, 'Otros')],
        articulosPorFamilia: {
          1: [_art('a', 1, 0)],
        },
        filtro: const FiltroAlcance(gramajeDesde: 0, gramajeHasta: 500),
      );
      expect(r.familias, isEmpty);
    });
  });

  group('Proveedor', () {
    final familias = [
      _fam(1, _couche, proveedor: 'SUZANO'),
      _fam(2, _couche, proveedor: 'SUZANO 2'),
      _fam(3, _couche, proveedor: 'Asia Pulp'),
    ];
    ResultadoAlcance por(Set<String> p) => aplicarAlcance(
      familias: familias,
      articulosPorFamilia: const {},
      filtro: FiltroAlcance(proveedores: p),
    );

    test('SUZANO y SUZANO 2 son dos proveedores', () {
      expect(por({'SUZANO'}).familias, [1]);
      expect(por({'suzano 2'}).familias, [2]);
    });

    test('seleccion multiple', () {
      expect(por({'SUZANO', 'Asia Pulp'}).familias, [1, 3]);
    });
  });

  group('Sin filtros y familias sin articulos', () {
    test('sin filtros entran todas, enteras', () {
      final r = couchePor(const FiltroAlcance());
      expect(r.familias.length, couche.length);
      expect(r.articulos, couche.values.fold(0, (s, c) => s + c.$1 + c.$2));
      expect(r.cantidadParciales, 0);
    });

    test(
      'una familia sin articulos entra salvo que un filtro la contradiga',
      () {
        final fs = [_fam(1, 'Otros', tipo: 'MEDIANO')];
        ResultadoAlcance por(FiltroAlcance f) => aplicarAlcance(
          familias: fs,
          articulosPorFamilia: const {},
          filtro: f,
        );
        expect(por(const FiltroAlcance()).familias, [1]);
        expect(por(const FiltroAlcance(tipo: 'mediano')).familias, [1]);
        expect(por(const FiltroAlcance(tipo: 'PESADO')).familias, isEmpty);
        expect(por(const FiltroAlcance(gramajeDesde: 50)).familias, isEmpty);
      },
    );
  });

  group('Opciones del filtro de tipo', () {
    final familias = [
      _fam(1, _couche, tipo: 'PESADO'),
      _fam(2, 'Adhesivos', tipo: 'Mediano'),
      _fam(3, 'Adhesivos', tipo: 'MEDIANO'),
      _fam(4, _bond, tipo: 'LIVIANO'),
      _fam(5, _bond, tipo: ' '),
    ];

    test('los tipos de las familias, sin repetidos y ordenados', () {
      expect(tiposDisponibles(familias: familias), [
        'LIVIANO',
        'Mediano',
        'PESADO',
      ]);
    });

    test('con grupo solo ofrece los de ese grupo', () {
      expect(tiposDisponibles(familias: familias, grupo: _bond), ['LIVIANO']);
    });
  });

  group('FiltroAlcance', () {
    test('activo y filtraArticulos', () {
      expect(const FiltroAlcance().activo, isFalse);
      expect(const FiltroAlcance(grupo: 'x').filtraArticulos, isFalse);
      expect(const FiltroAlcance(tipo: 'x').filtraArticulos, isFalse);
      expect(const FiltroAlcance(gramajeHasta: 5).filtraArticulos, isTrue);
    });

    test('igualdad por valor, incluidos los proveedores', () {
      expect(
        const FiltroAlcance(proveedores: {'A', 'B'}),
        const FiltroAlcance(proveedores: {'B', 'A'}),
      );
      expect(
        const FiltroAlcance(proveedores: {'A'}) ==
            const FiltroAlcance(proveedores: {'B'}),
        isFalse,
      );
    });

    test('copyWith limpia con su bandera', () {
      final f = const FiltroAlcance(grupo: 'g', tipo: 't', gramajeDesde: 1);
      expect(f.copyWith(limpiarGrupo: true).grupo, isNull);
      expect(f.copyWith(limpiarTipo: true).tipo, isNull);
      expect(f.copyWith(limpiarGramajeDesde: true).gramajeDesde, isNull);
      expect(f.copyWith(soloCompletas: true).grupo, 'g');
    });
  });

  group('Texto del gramaje', () {
    test('sin ceros de relleno y con coma decimal', () {
      expect(gramajeATexto(90), '90');
      expect(gramajeATexto(90.5), '90,5');
      expect(gramajeATexto(57.25), '57,25');
    });
  });
}
