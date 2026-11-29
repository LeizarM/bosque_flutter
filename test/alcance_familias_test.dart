import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/utils/alcance_familias.dart';
import 'package:bosque_flutter/data/models/gramaje_tipo_model.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

// Datos con la forma de la base de PRUEBA (Couche y Papel Bond Blanco son los
// unicos grupos con filas en tpr_gramajeTipo).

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

GramajeTipoEntity _fila(int grupo, String nombre, double g, String tipo) =>
    GramajeTipoEntity(
      idGramajeTipo: BigInt.from(grupo * 1000 + g.round()),
      idGrpFamiliaSap: BigInt.from(grupo),
      grpFam: nombre,
      gramaje: g,
      idTipo: BigInt.one,
      tipo: tipo,
      idTipoBase: BigInt.one,
      tipoBase: tipo,
      movido: false,
      movible: false,
      candado: true,
      motivo: '',
      estado: 1,
      articulos: 0,
      familias: 0,
      audUsuario: BigInt.zero,
    );

const _couche = 'Couche';
const _bond = 'Papel Bond Blanco';

final _tablaGramajes = [
  for (final g in [57.0, 60.0, 88.0, 90.0]) _fila(8, _couche, g, 'LIVIANO'),
  for (final g in [113.0, 115.0, 128.0, 130.0, 148.0, 150.0, 157.0])
    _fila(8, _couche, g, 'MEDIANO A'),
  for (final g in [170.0, 200.0, 210.0]) _fila(8, _couche, g, 'MEDIANO B'),
  for (final g in [250.0, 300.0, 350.0]) _fila(8, _couche, g, 'PESADO'),
  for (final g in [70.0, 75.0]) _fila(10, _bond, g, 'LIVIANO'),
  for (final g in [90.0, 120.0]) _fila(10, _bond, g, 'MEDIANO'),
  for (final g in [150.0, 180.0]) _fila(10, _bond, g, 'PESADO'),
];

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
    gramajesTipo: _tablaGramajes,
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
        gramajesTipo: _tablaGramajes,
        filtro: const FiltroAlcance(gramajeDesde: 115, gramajeHasta: 150),
      );
      expect(e.articulos, 2);
      expect(e.parciales[1], (dentro: 2, total: 3));
    });
  });

  group('Papel Bond Blanco + PESADO', () {
    // 7 familias con 39 articulos de 150 g (PESADO); dos de ellas tienen ademas
    // dos de 70 g (LIVIANO). El tipo de la familia es MEDIANO: no debe contar.
    final pesados = {
      101: (6, 2),
      102: (6, 2),
      103: (6, 0),
      104: (6, 0),
      105: (5, 0),
      106: (5, 0),
      107: (5, 0),
      108: (0, 4), // solo 70 g: fuera
    };
    final familias = [for (final c in pesados.keys) _fam(c, _bond)];
    final articulos = {
      ..._articulos(pesados, g: 150, gFuera: 70),
      109: <ArticuloPrecioEntity>[], // sin articulos en un grupo con filas
    };
    final todas = [...familias, _fam(109, _bond)];

    ResultadoAlcance bondPesado(List<FamiliaAlcance> fs, [String? tipo]) =>
        aplicarAlcance(
          familias: fs,
          articulosPorFamilia: articulos,
          gramajesTipo: _tablaGramajes,
          filtro: FiltroAlcance(grupo: _bond, tipo: tipo ?? 'PESADO'),
        );

    test('7 familias y 39 articulos, con el tipo del gramaje', () {
      final r = bondPesado(todas);
      expect(r.familias, [101, 102, 103, 104, 105, 106, 107]);
      expect(r.articulos, 39);
      expect(r.parciales.keys, [101, 102]);
    });

    test('el tipo se compara sin importar mayusculas', () {
      expect(bondPesado(todas, 'pesado').familias.length, 7);
    });

    test('un grupo sin filas usa el tipo de la familia', () {
      final adhesivo = _fam(900, 'Adhesivos', tipo: 'Pesado');
      final r = aplicarAlcance(
        familias: [...todas, adhesivo],
        articulosPorFamilia: {
          ...articulos,
          900: [_art('x', 900, 31), _art('y', 900, 400)],
        },
        gramajesTipo: _tablaGramajes,
        filtro: const FiltroAlcance(tipo: 'PESADO'),
      );
      expect(r.familias, [101, 102, 103, 104, 105, 106, 107, 900]);
      expect(r.articulos, 41);
      expect(r.parciales.containsKey(900), isFalse);
    });

    test('un gramaje sin fila no tiene tipo: no entra en ningun tipo', () {
      final r = aplicarAlcance(
        familias: [_fam(1, _couche, tipo: 'PESADO')],
        articulosPorFamilia: {
          1: [_art('a', 1, 99), _art('b', 1, 300)],
        },
        gramajesTipo: _tablaGramajes,
        filtro: const FiltroAlcance(tipo: 'PESADO'),
      );
      expect(r.articulos, 1);
      expect(r.parciales[1], (dentro: 1, total: 2));
    });
  });

  group('Couche + MEDIANO A', () {
    test('toma el tipo del gramaje y no el de la familia', () {
      final r = aplicarAlcance(
        familias: [_fam(1, _couche, tipo: 'LIVIANO')],
        articulosPorFamilia: {
          1: [_art('a', 1, 113), _art('b', 1, 90), _art('c', 1, 157)],
        },
        gramajesTipo: _tablaGramajes,
        filtro: const FiltroAlcance(tipo: 'MEDIANO A'),
      );
      expect(r.articulos, 2);
      expect(r.parciales[1], (dentro: 2, total: 3));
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
        gramajesTipo: const [],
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
      gramajesTipo: const [],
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
          gramajesTipo: const [],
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
    test('une los tipos de las filas y los de los grupos sin filas', () {
      final tipos = tiposDisponibles(
        familias: [
          _fam(1, _couche, tipo: 'OTROS'), // grupo con filas: no cuenta
          _fam(2, 'Adhesivos', tipo: 'Mediano'),
          _fam(3, 'Adhesivos', tipo: 'MEDIANO'),
        ],
        gramajesTipo: _tablaGramajes,
      );
      expect(tipos, ['LIVIANO', 'MEDIANO', 'MEDIANO A', 'MEDIANO B', 'PESADO']);
    });

    test('con grupo solo ofrece los de ese grupo', () {
      final tipos = tiposDisponibles(
        familias: const [],
        gramajesTipo: _tablaGramajes,
        grupo: _bond,
      );
      expect(tipos, ['LIVIANO', 'MEDIANO', 'PESADO']);
    });
  });

  group('FiltroAlcance', () {
    test('activo y filtraArticulos', () {
      expect(const FiltroAlcance().activo, isFalse);
      expect(const FiltroAlcance(grupo: 'x').filtraArticulos, isFalse);
      expect(const FiltroAlcance(tipo: 'x').filtraArticulos, isTrue);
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

  group('Modelos de gramaje por tipo', () {
    test('GramajeTipoModel lee bit como bool, 0/1 o cadena', () {
      final m = GramajeTipoModel.fromJson({
        'idGramajeTipo': 7,
        'idGrpFamiliaSap': '8',
        'grpFam': 'Couche',
        'gramaje': 90,
        'idTipo': 1,
        'tipo': 'LIVIANO',
        'idTipoBase': 1,
        'tipoBase': 'LIVIANO',
        'movido': 0,
        'movible': true,
        'candado': 'true',
        'motivo': null,
        'estado': 1,
        'articulos': 14,
        'familias': 3,
        'audUsuario': 5,
        'audFecha': '2026-11-25T10:00:00',
      });
      final e = m.toEntity();
      expect(e.idGramajeTipo, BigInt.from(7));
      expect(e.idGrpFamiliaSap, BigInt.from(8));
      expect(e.movido, isFalse);
      expect(e.movible, isTrue);
      expect(e.candado, isTrue);
      expect(e.motivo, '');
      expect(e.articulos, 14);
      expect(e.audFecha, DateTime(2026, 11, 25, 10));
      expect(GramajeTipoModel.fromEntity(e).toJson()['idTipo'], 1);
    });

    test('CandadoListaModel conserva el costo nulo y el ok', () {
      final sin =
          CandadoListaModel.fromJson({
            'vpp': 1,
            'nombrePrecio': 'Lista 1',
            'precioMasBajo': 900.5,
            'costoTon': null,
            'costoConIvaIt': null,
            'holgura': null,
            'ok': true,
            'familias': 4,
          }).toEntity();
      expect(sin.sinCosto, isTrue);
      expect(sin.ok, isTrue);

      final falla =
          CandadoListaModel.fromJson({
            'vpp': 2,
            'nombrePrecio': 'Lista 2',
            'precioMasBajo': 900,
            'costoTon': 800,
            'costoConIvaIt': 928,
            'holgura': -28,
            'ok': 0,
            'familias': 2,
          }).toEntity();
      expect(falla.ok, isFalse);
      expect(falla.holgura, -28);
    });

    test('GramajeSinTipoModel y el texto del gramaje', () {
      final e =
          GramajeSinTipoModel.fromJson({
            'idGrpFamiliaSap': 8,
            'grpFam': 'Couche',
            'gramaje': 57.25,
            'articulos': 2,
            'familias': 1,
          }).toEntity();
      expect(e.gramajeLegible, '57,25');
      expect(gramajeATexto(90), '90');
      expect(gramajeATexto(90.5), '90,5');
    });
  });
}
