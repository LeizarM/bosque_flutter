import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/escenario_tipo_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/utils/pdf_escenario_tipo.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/costo_articulo_model.dart';
import 'package:bosque_flutter/data/models/escenario_tipo_model.dart';
import 'package:bosque_flutter/domain/entities/costo_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/screens/precios/escenario_tipo_screen.dart';

/// Escenario de tipos (Ventas): la pantalla a 360 / 800 / 1400 px con un
/// repositorio falso, el cambio de un gramaje, la foto de costos de SAP y los
/// modelos de las dos tablas (tpr_escenarioTipo, tpr_costoArticulo).
///
/// Capturas (no son pruebas): CAPTURA=1
///   flutter test test/precios_escenario_test.dart --plain-name "Captura"

const _tipos = {
  1: 'LIVIANO',
  2: 'MEDIANO',
  3: 'PESADO',
  4: 'OTROS',
  5: 'MEDIANO A',
  6: 'MEDIANO B',
};

/// (grupo, nombre del grupo, gramaje, tipo real, articulos, toneladas, costo
/// por tonelada)
const _gramajes = <(int, String, double, int, int, double, double?)>[
  (8, 'Couche', 57, 1, 12, 30.5, 820.4),
  (8, 'Couche', 90, 1, 20, 45.2, 830.1),
  (8, 'Couche', 115, 5, 25, 60.0, 860.0),
  (8, 'Couche', 170, 6, 8, 12.0, null),
  (10, 'Papel Bond Blanco', 70, 1, 30, 80.0, 700.0),
  (10, 'Papel Bond Blanco', 150, 5, 10, 20.0, 725.5),
];

class _RepoFalso implements PreciosRepository {
  /// Lo que paso, en orden: «poner:Prueba 1:8:115.0:1», «gramajes:», etc.
  final llamadas = <String>[];

  /// nombre -> {'grupo|gramaje' -> idTipo del escenario}
  final cambios = <String, Map<String, int>>{
    'Prueba 1': {'8|115.0': 1},
  };

  CorteCostosEntity? corte = CorteCostosEntity(
    fechaCorte: DateTime.now().subtract(const Duration(days: 2)),
    articulos: 1123,
    filas: 2890,
    empresas: 3,
  );

  /// Si no es null, `/poner` responde 400 con este mensaje.
  String? errorAlPoner;

  /// Si no es null, `/actualizar-costos` espera a que se complete.
  Completer<void>? esperaActualizar;

  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  Map<String, int> _de(String nombre) => cambios[nombre] ?? const {};

  @override
  Future<List<TipoProductoEntity>> obtenerTipos({BigInt? idTipo}) async => [
    for (final e in _tipos.entries)
      TipoProductoEntity(
        idTipo: BigInt.from(e.key),
        tipo: e.value,
        estado: e.key <= 4 ? 1 : 0,
        audUsuario: BigInt.zero,
      ),
  ];

  @override
  Future<List<EscenarioResumenEntity>> obtenerEscenariosTipo() async => [
    for (final e in cambios.entries)
      if (e.value.isNotEmpty)
        EscenarioResumenEntity(
          nombre: e.key,
          cambios: e.value.length,
          ultimoCambio: DateTime(2026, 11, 30, 10),
        ),
  ];

  @override
  Future<List<EscenarioGramajeEntity>> obtenerGramajesEscenario(
    String nombre,
  ) async {
    llamadas.add('gramajes:$nombre');
    final c = _de(nombre);
    return [
      for (final g in _gramajes)
        EscenarioGramajeEntity(
          idGrpFamiliaSap: BigInt.from(g.$1),
          grpFam: g.$2,
          gramaje: g.$3,
          idTipoReal: BigInt.from(g.$4),
          tipoReal: _tipos[g.$4]!,
          idTipoEscenario: BigInt.from(c['${g.$1}|${g.$3}'] ?? g.$4),
          tipoEscenario: _tipos[c['${g.$1}|${g.$3}'] ?? g.$4]!,
          articulos: g.$5,
          toneladas: g.$6,
          dolares: g.$7 == null ? 0 : g.$6 * g.$7!,
          costoTon: g.$7,
        ),
    ];
  }

  @override
  Future<List<EscenarioResultadoEntity>> obtenerResultadoEscenario(
    String nombre,
  ) async {
    llamadas.add('resultado:$nombre');
    // El costo del escenario sube 12,50 por cada cambio del escenario.
    final n = _de(nombre).length;
    EscenarioResultadoEntity fila(
      int grupo,
      String grp,
      int tipo,
      double? costo,
    ) => EscenarioResultadoEntity(
      idGrpFamiliaSap: BigInt.from(grupo),
      grpFam: grp,
      idTipo: BigInt.from(tipo),
      tipo: _tipos[tipo]!,
      articulosReal: 40,
      articulosEscenario: 40 + n,
      toneladasReal: 100,
      toneladasEscenario: 100.0 + n * 10,
      costoReal: costo,
      costoEscenario: costo == null ? null : costo + 12.5 * n,
    );
    return [
      fila(8, 'Couche', 1, 825.0),
      fila(8, 'Couche', 5, 860.0),
      fila(8, 'Couche', 6, null),
      fila(10, 'Papel Bond Blanco', 1, 700.0),
      fila(10, 'Papel Bond Blanco', 5, 725.5),
    ];
  }

  @override
  Future<List<EscenarioArticuloEntity>> obtenerArticulosEscenario({
    required String nombre,
    bool soloConDisponible = false,
  }) async {
    llamadas.add('articulos:$nombre');
    final n = _de(nombre).length;
    return [
      for (var i = 0; i < 45; i++)
        EscenarioArticuloEntity(
          codigoFamilia: 8300 + i % 3,
          grpFam: i % 2 == 0 ? 'Couche' : 'Papel Bond Blanco',
          tipoReal: i % 3 == 0 ? 'LIVIANO' : 'MEDIANO A',
          tipoEscenario: i % 3 == 0 || n == 0 ? 'LIVIANO' : 'MEDIANO A',
          costoTM: 900.0 + i,
          costoPromedioReal: 820.0 + i,
          costoPromedioEscenario: 820.0 + i + 12.5 * n,
          codArticulo: 'ART-${i + 1}',
          datoArt: 'Papel Couche brillante ${100 + i} g bobina ${i + 1}',
          utm: 1.25,
          disponible: i % 4 == 0 ? 0 : 3.5 * i,
          disponiblePorTonelada: i % 4 == 0 ? null : 1.1 * i,
          precios: [
            for (var p = 0; p < 12; p++)
              i % 5 == 0 && p > 9 ? null : 1400.0 + p * 10,
          ],
        ),
    ];
  }

  @override
  Future<List<EscenarioArticuloGramajeEntity>>
  obtenerArticulosGramajeEscenario({
    required String nombre,
    required BigInt idGrpFamiliaSap,
    required double gramaje,
  }) async {
    llamadas.add('articulos-gramaje:$nombre:$idGrpFamiliaSap:$gramaje');
    // El 57 g no tiene articulos (el backend responde 204).
    if (gramaje == 57) return const [];
    final c = _de(nombre);
    final tipoEsc = _tipos[c['$idGrpFamiliaSap|$gramaje'] ?? 1]!;
    // Sin ordenar a proposito: la pantalla los ordena en forma natural.
    return [
      for (final (cod, fam) in const [
        ('ART-10', 8305),
        ('ART-2', 8305),
        ('ART-1', null),
        ('ART-33', 8306),
        ('ART-4', null),
      ])
        EscenarioArticuloGramajeEntity(
          codArticulo: cod,
          datoArt: 'Papel Couche brillante $gramaje g $cod',
          codigoFamilia: fam,
          grpFam: 'Couche',
          tipoReal: 'LIVIANO',
          tipoEscenario: tipoEsc,
          disponible: fam == null ? 12.5 : 3.0,
          toneladas: 4.25,
        ),
    ];
  }

  // El cruce de cambios por familia no es de esta prueba.
  @override
  Future<List<CruceEscenarioEntity>> obtenerCruceEscenario(
    String nombre,
  ) async {
    llamadas.add('cruce:$nombre');
    return const [];
  }

  @override
  Future<BigInt> ponerGramajeEscenario({
    required String nombre,
    required BigInt idGrpFamiliaSap,
    required double gramaje,
    required BigInt idTipo,
  }) async {
    llamadas.add('poner:$nombre:$idGrpFamiliaSap:$gramaje:$idTipo');
    if (errorAlPoner != null) throw Exception(errorAlPoner);
    (cambios[nombre] ??= {})['$idGrpFamiliaSap|$gramaje'] = idTipo.toInt();
    return BigInt.one;
  }

  @override
  Future<BigInt> volverGramajeEscenario({
    required String nombre,
    required BigInt idGrpFamiliaSap,
    required double gramaje,
  }) async {
    llamadas.add('volver:$nombre:$idGrpFamiliaSap:$gramaje');
    cambios[nombre]?.remove('$idGrpFamiliaSap|$gramaje');
    return BigInt.one;
  }

  @override
  Future<BigInt> borrarEscenario(String nombre) async {
    llamadas.add('borrar:$nombre');
    cambios.remove(nombre);
    return BigInt.one;
  }

  @override
  Future<BigInt> actualizarCostosSap() async {
    llamadas.add('actualizar-costos');
    await esperaActualizar?.future;
    corte = CorteCostosEntity(
      fechaCorte: DateTime.now(),
      articulos: 1200,
      filas: 3000,
      empresas: 3,
    );
    return BigInt.one;
  }

  @override
  Future<CorteCostosEntity?> obtenerCorteCostos() async => corte;
}

void _sinErrores(WidgetTester tester, String donde) {
  final e = tester.takeException();
  if (e != null) {
    // ignore: avoid_print
    print(
      '===== EXCEPCION en $donde =====\n${e is FlutterError ? e.toStringDeep() : e}',
    );
  }
  expect(e, isNull, reason: donde);
}

/// Deja pasar los futuros y las animaciones cortas sin esperar a las que no
/// terminan (el esqueleto y la barra de progreso se repiten para siempre).
Future<void> _esperar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _tocar(WidgetTester tester, Finder f) async {
  final visibles = f.hitTestable();
  if (visibles.evaluate().isNotEmpty) {
    f = visibles.first;
  } else {
    await tester.ensureVisible(f.first);
    f = f.first;
  }
  await tester.pump();
  await tester.tap(f, warnIfMissed: false);
  await _esperar(tester);
}

Widget _app(
  _RepoFalso repo, {
  bool oscuro = false,
  Future<void> Function(DatosPdfEscenario)? entrega,
}) => ProviderScope(
  overrides: [
    preciosRepositoryProvider.overrideWithValue(repo),
    if (entrega != null) entregaPdfEscenarioProvider.overrideWithValue(entrega),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme(isDarkMode: oscuro).getTheme(),
    builder:
        (context, child) => ResponsiveBreakpoints.builder(
          child: child!,
          breakpoints: ResponsiveUtilsBosque.breakpoints,
        ),
    home: const EscenarioTipoScreen(),
  ),
);

Future<void> _montar(
  WidgetTester tester,
  _RepoFalso repo,
  double ancho, {
  double alto = 900,
  bool oscuro = false,
  GlobalKey? clave,
  Future<void> Function(DatosPdfEscenario)? entrega,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final app = _app(repo, oscuro: oscuro, entrega: entrega);
  await tester.pumpWidget(
    clave == null ? app : RepaintBoundary(key: clave, child: app),
  );
  await _esperar(tester);
}

/// Elige un escenario en el selector de la cabecera (el primer
/// `DropdownButton<String>` de la pantalla).
Future<void> _elegirEscenario(WidgetTester tester, String texto) async {
  await _tocar(tester, find.byType(DropdownButton<String>).first);
  await _tocar(tester, find.textContaining(texto).last);
}

Finder _selectorGramaje(int grupo, double gramaje) =>
    find.byKey(ValueKey('tipo-$grupo-$gramaje'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final cargador = FontLoader('Roboto');
    for (final a in ['Regular', 'Italic', 'Medium', 'Bold', 'BoldItalic']) {
      final f = File('assets/fonts/Roboto-$a.ttf');
      if (f.existsSync()) {
        cargador.addFont(
          Future.value(ByteData.sublistView(f.readAsBytesSync())),
        );
      }
    }
    await cargador.load();
    final iconos = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    if (iconos.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(
        Future.value(ByteData.sublistView(iconos.readAsBytesSync())),
      )).load();
    }
  });

  group('Se dibuja sin desbordes ni excepciones', () {
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('a ${ancho.toInt()} px', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, repo, ancho);
        _sinErrores(tester, 'primer dibujo a $ancho');

        // Los tres bloques y la cabecera.
        expect(find.text('Escenario de tipos'), findsOneWidget);
        expect(find.text('Gramajes'), findsOneWidget);
        expect(find.text('Costo promedio por tipo'), findsOneWidget);
        expect(find.text('Reporte de artículos'), findsOneWidget);
        expect(find.textContaining('Costos de SAP al'), findsOneWidget);
        expect(find.textContaining('1,123 artículos'), findsOneWidget);
        expect(find.text('Actualizar costos de SAP'), findsOneWidget);
        // Los rotulos del reporte (en la tabla o en las tarjetas).
        for (final t in [
          'Costo Promedio SAP',
          'Costo Escenario',
          'Disponible (3 empresas)',
        ]) {
          expect(find.text(t), findsWidgets, reason: t);
        }
        expect(find.text('Prom. real'), findsNothing);
        expect(find.text('Prom. escenario'), findsNothing);
        // Sin escenario: lo real y los controles apagados.
        expect(find.textContaining('Está viendo lo real'), findsOneWidget);

        // Con el escenario que tiene un cambio: aparece lo cambiado.
        await _elegirEscenario(tester, 'Prueba 1');
        _sinErrores(tester, 'escenario elegido a $ancho');
        expect(find.text('Cambiado'), findsWidgets);
        expect(find.textContaining('Está viendo lo real'), findsNothing);
        // El 115 g de Couche pasa de MEDIANO A a LIVIANO.
        expect(find.textContaining('+12.50'), findsWidgets);

        // Cualquier gramaje se puede mover: no hay nota de "cambio real no disponible".
        expect(find.textContaining('no se puede pedir'), findsNothing);

        // El reporte: pagina y filtro sin desbordes.
        await tester.ensureVisible(find.byTooltip('Siguiente'));
        await _tocar(tester, find.byTooltip('Siguiente'));
        _sinErrores(tester, 'pagina 2 a $ancho');
        expect(find.textContaining('de 45'), findsOneWidget);

        if (ancho >= 1000) {
          await _tocar(tester, find.text('Ver precios por lista'));
          _sinErrores(tester, 'precios por lista a $ancho');
          expect(find.text('Precio 12'), findsOneWidget);
        } else {
          await _tocar(tester, find.text('Precios por lista').first);
          _sinErrores(tester, 'precios en la tarjeta a $ancho');
          expect(find.text('Lista 12'), findsWidgets);
        }

        // Texto grande del sistema: tampoco desborda.
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('en oscuro a 800 px', (tester) async {
      await _montar(tester, _RepoFalso(), 800, oscuro: true);
      await _elegirEscenario(tester, 'Prueba 1');
      _sinErrores(tester, 'oscuro');
    });
  });

  group('Cambiar un gramaje', () {
    for (final ancho in [360.0, 1400.0]) {
      testWidgets('llama a /poner y refresca el resultado a ${ancho.toInt()}', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, repo, ancho);
        await _elegirEscenario(tester, 'Prueba 1');
        repo.llamadas.clear();
        // Con el cambio que ya tiene el escenario, la diferencia es +12.50.
        expect(find.textContaining('+12.50'), findsWidgets);
        expect(find.textContaining('+25.00'), findsNothing);

        // El 90 g de Couche (LIVIANO) pasa a MEDIANO B.
        await _tocar(tester, _selectorGramaje(8, 90));
        await _tocar(tester, find.text('MEDIANO B').last);
        _sinErrores(tester, 'despues de cambiar a $ancho');

        expect(repo.llamadas, contains('poner:Prueba 1:8:90.0:6'));
        // Releyo gramajes, resultado y reporte.
        expect(repo.llamadas, contains('gramajes:Prueba 1'));
        expect(repo.llamadas, contains('resultado:Prueba 1'));
        expect(repo.llamadas, contains('articulos:Prueba 1'));
        // Y "A quien afecta": sin esto quedaba con el cruce de antes del cambio.
        expect(repo.llamadas, contains('cruce:Prueba 1'));
        // Dos cambios: la diferencia del resultado sube a +25.00.
        expect(find.textContaining('+25.00'), findsWidgets);
        expect(find.text('Cambiado'), findsNWidgets(2));
      });
    }

    testWidgets('volver deshace el cambio', (tester) async {
      final repo = _RepoFalso();
      await _montar(tester, repo, 1400);
      await _elegirEscenario(tester, 'Prueba 1');
      expect(find.text('Cambiado'), findsOneWidget);

      await _tocar(tester, find.byTooltip('Volver a MEDIANO A (real)'));
      _sinErrores(tester, 'volver');
      expect(repo.llamadas, contains('volver:Prueba 1:8:115.0'));
      expect(find.text('Cambiado'), findsNothing);
    });

    testWidgets('un escenario nuevo se crea escribiendo el nombre', (
      tester,
    ) async {
      final repo = _RepoFalso();
      await _montar(tester, repo, 1400);

      await _tocar(tester, find.text('Nuevo escenario'));
      // Un nombre repetido se rechaza dentro del dialogo.
      await tester.enterText(find.byType(TextField).last, 'prueba 1');
      await _tocar(tester, find.text('Crear'));
      expect(
        find.text('Ya tiene un escenario con ese nombre.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).last, 'Mi prueba');
      await _tocar(tester, find.text('Crear'));
      _sinErrores(tester, 'nuevo escenario');

      // Queda elegido y todavia no esta en el servidor.
      expect(find.textContaining('Mi prueba'), findsWidgets);
      expect(repo.llamadas, contains('gramajes:Mi prueba'));

      await _tocar(tester, _selectorGramaje(8, 90));
      await _tocar(tester, find.text('MEDIANO A').last);
      expect(repo.llamadas, contains('poner:Mi prueba:8:90.0:5'));
      expect(repo.cambios['Mi prueba'], isNotEmpty);
    });
  });

  group('Sin cambios (real)', () {
    testWidgets(
      'volver a lo real apaga los controles y relee con nombre vacio',
      (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, repo, 1400);
        await _elegirEscenario(tester, 'Prueba 1');
        expect(find.text('Cambiado'), findsOneWidget);
        repo.llamadas.clear();

        await _elegirEscenario(tester, 'Sin cambios (real)');
        _sinErrores(tester, 'paso a sin cambios');

        expect(repo.llamadas, contains('gramajes:'));
        expect(repo.llamadas, contains('resultado:'));
        expect(repo.llamadas, contains('articulos:'));
        expect(find.text('Cambiado'), findsNothing);
        expect(find.textContaining('Está viendo lo real'), findsOneWidget);
        // Los selectores de tipo no se pueden abrir: no hay a donde escribir.
        final selector = tester.widget<DropdownButton<BigInt>>(
          _selectorGramaje(8, 90),
        );
        expect(selector.onChanged, isNull);
        // Borrar no se ofrece sobre lo real.
        expect(
          tester
              .widget<OutlinedButton>(
                find.ancestor(
                  of: find.text('Borrar escenario'),
                  matching: find.byWidgetPredicate((w) => w is OutlinedButton),
                ),
              )
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets('borrar pide confirmacion y vuelve a lo real', (tester) async {
      final repo = _RepoFalso();
      await _montar(tester, repo, 1400);
      await _elegirEscenario(tester, 'Prueba 1');

      await _tocar(tester, find.text('Borrar escenario'));
      expect(find.text('¿Borrar el escenario?'), findsOneWidget);
      await _tocar(tester, find.text('Cancelar'));
      expect(repo.llamadas.any((l) => l.startsWith('borrar')), isFalse);

      await _tocar(tester, find.text('Borrar escenario'));
      await _tocar(tester, find.text('Borrar'));
      _sinErrores(tester, 'borrar');
      expect(repo.llamadas, contains('borrar:Prueba 1'));
      expect(find.textContaining('Está viendo lo real'), findsOneWidget);
      // El aviso de borrado se va solo.
      await tester.pump(const Duration(seconds: 8));
    });
  });

  group('Foto de costos de SAP', () {
    testWidgets('mas de 7 dias: aviso de color', (tester) async {
      final repo =
          _RepoFalso()
            ..corte = CorteCostosEntity(
              fechaCorte: DateTime.now().subtract(const Duration(days: 12)),
              articulos: 900,
              filas: 2000,
              empresas: 3,
            );
      await _montar(tester, repo, 800);
      _sinErrores(tester, 'foto vieja');
      expect(find.textContaining('La foto tiene 12 días'), findsOneWidget);
      expect(find.textContaining('desactualizados'), findsOneWidget);
    });

    testWidgets('reciente: sin aviso de antiguedad', (tester) async {
      await _montar(tester, _RepoFalso(), 800);
      expect(find.textContaining('La foto tiene'), findsNothing);
      expect(find.textContaining('Costos de SAP al'), findsOneWidget);
    });

    testWidgets('nunca se cargo: lo dice y ofrece actualizar', (tester) async {
      final repo =
          _RepoFalso()
            ..corte = const CorteCostosEntity(
              fechaCorte: null,
              articulos: 0,
              filas: 0,
              empresas: 0,
            );
      await _montar(tester, repo, 360);
      _sinErrores(tester, 'foto vacia');
      expect(find.text('Los costos de SAP nunca se cargaron'), findsOneWidget);
      expect(find.text('Actualizar costos de SAP'), findsOneWidget);
    });

    testWidgets('actualizar pide confirmacion y no bloquea la pantalla', (
      tester,
    ) async {
      final repo = _RepoFalso()..esperaActualizar = Completer<void>();
      await _montar(tester, repo, 1400);

      await _tocar(tester, find.text('Actualizar costos de SAP'));
      expect(find.textContaining('Tarda varios minutos'), findsOneWidget);
      // Cancelar no llama a nada.
      await _tocar(tester, find.text('Cancelar'));
      expect(repo.llamadas, isNot(contains('actualizar-costos')));

      await _tocar(tester, find.text('Actualizar costos de SAP'));
      await _tocar(tester, find.text('Actualizar'));
      expect(repo.llamadas, contains('actualizar-costos'));
      // Mientras tarda: progreso a la vista y el resto sigue usable.
      expect(find.text('Actualizando…'), findsOneWidget);
      expect(
        find.textContaining('Puede tardar varios minutos'),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsWidgets);
      await _elegirEscenario(tester, 'Prueba 1');
      expect(find.text('Cambiado'), findsOneWidget);

      repo.esperaActualizar!.complete();
      await _esperar(tester);
      _sinErrores(tester, 'actualizar costos');
      expect(find.text('Actualizar costos de SAP'), findsOneWidget);
      expect(find.textContaining('1,200 artículos'), findsOneWidget);
      // El aviso de exito se va solo.
      await tester.pump(const Duration(seconds: 8));
    });
  });

  group('Errores', () {
    testWidgets('un 400 del servidor se queda visible', (tester) async {
      const mensaje =
          'El costo real del gramaje 90 supera el precio de la lista mas baja.';
      final repo = _RepoFalso()..errorAlPoner = mensaje;
      await _montar(tester, repo, 800);
      await _elegirEscenario(tester, 'Prueba 1');

      await _tocar(tester, _selectorGramaje(8, 90));
      await _tocar(tester, find.text('MEDIANO B').last);
      _sinErrores(tester, 'error 400');
      expect(
        find.textContaining('supera el precio de la lista mas baja'),
        findsOneWidget,
      );

      // No es un snackbar: sigue ahi pasado un buen rato.
      await tester.pump(const Duration(seconds: 30));
      expect(
        find.textContaining('supera el precio de la lista mas baja'),
        findsOneWidget,
      );
      // Y no cambio nada.
      expect(find.text('Cambiado'), findsOneWidget);

      await _tocar(tester, find.byTooltip('Descartar el aviso'));
      expect(find.textContaining('supera el precio'), findsNothing);
    });

    testWidgets('si falla una lectura muestra el mensaje y reintenta', (
      tester,
    ) async {
      final repo = _RepoFalsoQueFalla();
      await _montar(tester, repo, 800);
      expect(find.textContaining('El servidor no responde'), findsWidgets);
      expect(find.text('Reintentar'), findsWidgets);

      repo.falla = false;
      await _tocar(tester, find.text('Reintentar').first);
      _sinErrores(tester, 'reintento');
      expect(find.textContaining('El servidor no responde'), findsNothing);
    });
  });

  group('Reporte de articulos', () {
    testWidgets('el buscador y "solo con disponible" filtran', (tester) async {
      final repo = _RepoFalso();
      await _montar(tester, repo, 1400);
      expect(find.text('1-20 de 45'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Buscar por código, artículo, familia o tipo',
        ),
        'ART-7',
      );
      await _esperar(tester);
      // ART-7 (y nada mas: ART-70+ no existen).
      Finder enTabla(String t) =>
          find.descendant(of: find.byType(Table), matching: find.text(t));
      expect(enTabla('ART-7'), findsOneWidget);
      expect(enTabla('ART-8'), findsNothing);

      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Buscar por código, artículo, familia o tipo',
        ),
        '',
      );
      await _esperar(tester);
      await _tocar(tester, find.text('Solo con disponible'));
      // 45 articulos, 12 sin disponible (indices 0,4,8,...,44).
      expect(find.text('1-20 de 33'), findsOneWidget);
      _sinErrores(tester, 'filtros');
    });
  });

  group('Modelos de las dos tablas', () {
    test('tpr_escenarioTipo: JSON -> model -> entity -> model -> JSON', () {
      final modelo = EscenarioTipoModel.fromJson({
        'idEscenarioTipo': 7,
        'idUsuario': '12',
        'nombre': 'Prueba 1',
        'idGrpFamiliaSap': 8,
        'gramaje': '115,5',
        'idTipo': 5,
        'audUsuario': 12,
        'audFecha': '2026-11-30T10:00:00',
      });
      final entidad = modelo.toEntity();
      expect(entidad.idEscenarioTipo, BigInt.from(7));
      expect(entidad.idUsuario, BigInt.from(12));
      expect(entidad.gramaje, 115.5);
      expect(entidad.audFecha, DateTime(2026, 11, 30, 10));

      final json = EscenarioTipoModel.fromEntity(entidad).toJson();
      expect(json['idEscenarioTipo'], 7);
      expect(json['idGrpFamiliaSap'], 8);
      expect(json['idTipo'], 5);
      expect(json['gramaje'], 115.5);
      expect(json['nombre'], 'Prueba 1');
    });

    test('tpr_costoArticulo: JSON -> model -> entity -> model -> JSON', () {
      final modelo = CostoArticuloModel.fromJson({
        'empresa': 'IMPEXPAP',
        'codArticulo': 'ART-1',
        'idGrpFamiliaSap': 8,
        'gramaje': null,
        'toneladas': 2.5,
        'dolares': 2000,
        'disponible': '4',
        'fechaCorte': '2026-11-28T14:30:00',
        'audUsuario': 3,
      });
      final entidad = modelo.toEntity();
      expect(entidad.gramaje, isNull);
      expect(entidad.costoTon, 800);
      expect(entidad.disponible, 4);

      final json = CostoArticuloModel.fromEntity(entidad).toJson();
      expect(json['empresa'], 'IMPEXPAP');
      expect(json['idGrpFamiliaSap'], 8);
      expect(json['gramaje'], isNull);
      expect(json['fechaCorte'], '2026-11-28T14:30:00.000');
    });

    test('el reporte lee precio1..precio12 con nulos', () {
      final a =
          EscenarioArticuloModel.fromJson({
            'codigoFamilia': 8305,
            'grpFam': 'Couche',
            'tipoReal': 'MEDIANO A',
            'tipoEscenario': 'LIVIANO',
            'codArticulo': 'X',
            'datoArt': 'Algo',
            'precio1': 10,
            'precio12': '12,5',
          }).toEntity();
      expect(a.precios.length, 12);
      expect(a.precios.first, 10);
      expect(a.precios[5], isNull);
      expect(a.precios.last, 12.5);
      expect(a.cambiaDeTipo, isTrue);
      expect(a.diferencia, isNull);
    });

    test('un resultado sin diferencia la calcula; sin costo queda en null', () {
      final con =
          EscenarioResultadoModel.fromJson({
            'idGrpFamiliaSap': 8,
            'idTipo': 1,
            'costoReal': 100,
            'costoEscenario': 110,
          }).toEntity();
      expect(con.diferencia, 10);
      expect(con.diferenciaPct, 10);
      final sin =
          EscenarioResultadoModel.fromJson({
            'idGrpFamiliaSap': 8,
            'idTipo': 1,
          }).toEntity();
      expect(sin.costoReal, isNull);
      expect(sin.diferencia, isNull);
    });

    test('la foto: nunca cargada y vieja', () {
      final ahora = DateTime(2026, 12, 1);
      expect(CorteCostosModel.fromJson({}).toEntity().nuncaCargado, isTrue);
      final vieja =
          CorteCostosModel.fromJson({
            'fechaCorte': '2026-11-20T08:00:00',
            'articulos': 10,
          }).toEntity();
      expect(vieja.estaVieja(ahora), isTrue);
      expect(vieja.diasDesde(ahora), 10);
      expect(
        CorteCostosModel.fromJson({
          'fechaCorte': '2026-11-28T08:00:00',
        }).toEntity().estaVieja(ahora),
        isFalse,
      );
    });
  });

  /// Abre la lista de articulos del gramaje de 90 g de Couche segun el ancho:
  /// la cifra tocable en la tabla (1400) o "Ver articulos" en las tarjetas.
  Future<void> abrirArticulos(
    WidgetTester tester,
    double ancho,
    double gramaje,
  ) async {
    final g = gramaje == gramaje.roundToDouble() ? gramaje.toInt() : gramaje;
    if (ancho >= 1000) {
      await _tocar(tester, find.byTooltip('Ver los artículos de $g g'));
    } else {
      await _tocar(
        tester,
        find.descendant(
          of: find.byKey(ValueKey('gramaje-8-$gramaje')),
          matching: find.text('Ver artículos'),
        ),
      );
    }
  }

  group('Articulos de un gramaje', () {
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('se ven a ${ancho.toInt()} px, con y sin familia', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, repo, ancho);
        await abrirArticulos(tester, ancho, 90);
        _sinErrores(tester, 'dialogo a $ancho');

        expect(repo.llamadas, contains('articulos-gramaje::8:90.0'));
        expect(find.text('Couche 90 g - 5 artículos'), findsOneWidget);
        // En telefono es una hoja inferior; en lo demas, un dialogo.
        expect(
          find.byType(BottomSheet),
          ancho < 600 ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(Dialog),
          ancho < 600 ? findsNothing : findsOneWidget,
        );
        // Dos articulos son de SAP y no tienen familia en Bosque.
        expect(find.text('Sin familia en Bosque'), findsNWidgets(2));
        expect(find.textContaining('8305'), findsWidgets);
        // Orden natural: ART-2 va antes que ART-10.
        // Solo lo de adentro del dialogo o la hoja: la pantalla de atras
        // tambien tiene articulos ART-n.
        final dentro =
            ancho < 600 ? find.byType(BottomSheet) : find.byType(Dialog);
        Finder cod(String c) => find.descendant(
          of: dentro,
          matching: find.byWidgetPredicate(
            (w) => w is Text && RegExp('$c(\\D|\$)').hasMatch(w.data ?? ''),
          ),
        );
        final unoY = tester.getTopLeft(cod('ART-1').first).dy;
        final dosY = tester.getTopLeft(cod('ART-2').first).dy;
        final diezY = tester.getTopLeft(cod('ART-10').first).dy;
        expect(unoY < dosY, isTrue, reason: 'ART-1 antes que ART-2');
        expect(dosY < diezY, isTrue, reason: 'ART-2 antes que ART-10');

        // El buscador.
        await tester.enterText(
          find
              .widgetWithText(
                TextField,
                'Buscar por código, artículo, familia o tipo',
              )
              .last,
          '8306',
        );
        await _esperar(tester);
        expect(
          find.descendant(of: dentro, matching: find.textContaining('ART-33')),
          findsWidgets,
        );
        expect(
          find.descendant(of: dentro, matching: find.textContaining('ART-10')),
          findsNothing,
        );
        expect(find.text('Sin familia en Bosque'), findsNothing);
        await tester.enterText(
          find
              .widgetWithText(
                TextField,
                'Buscar por código, artículo, familia o tipo',
              )
              .last,
          'sin familia',
        );
        await _esperar(tester);
        expect(find.text('Sin familia en Bosque'), findsNWidgets(2));
        _sinErrores(tester, 'buscador del dialogo a $ancho');

        await _tocar(tester, find.byTooltip('Cerrar'));
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
      });

      testWidgets(
        'un gramaje sin articulos (204) lo dice a ${ancho.toInt()} px',
        (tester) async {
          await _montar(tester, _RepoFalso(), ancho);
          await abrirArticulos(tester, ancho, 57);
          _sinErrores(tester, 'dialogo vacio a $ancho');
          expect(find.text('Couche 57 g - 0 artículos'), findsOneWidget);
          expect(find.text('Este gramaje no tiene artículos'), findsOneWidget);
        },
      );
    }

    testWidgets('en un escenario muestra el tipo del escenario', (
      tester,
    ) async {
      final repo = _RepoFalso();
      await _montar(tester, repo, 1400);
      await _elegirEscenario(tester, 'Prueba 1');
      await abrirArticulos(tester, 1400, 115);
      _sinErrores(tester, 'dialogo con escenario');
      expect(repo.llamadas, contains('articulos-gramaje:Prueba 1:8:115.0'));
      // El 115 g pasa de MEDIANO A a LIVIANO en "Prueba 1": se destaca.
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Tipo escenario'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Exportar PDF', () {
    Future<List<DatosPdfEscenario>> montarConCaptura(
      WidgetTester tester,
      double ancho,
    ) async {
      final recibidos = <DatosPdfEscenario>[];
      await _montar(
        tester,
        _RepoFalso(),
        ancho,
        entrega: (d) async => recibidos.add(d),
      );
      return recibidos;
    }

    Future<void> exportar(WidgetTester tester, double ancho) => _tocar(
      tester,
      ancho >= 600 ? find.text('Exportar PDF') : find.byTooltip('Exportar PDF'),
    );

    for (final ancho in [360.0, 1400.0]) {
      testWidgets('manda solo articulos con disponible a ${ancho.toInt()} px', (
        tester,
      ) async {
        final recibidos = await montarConCaptura(tester, ancho);
        // El interruptor "Solo con disponible" esta apagado: igual se filtra.
        await exportar(tester, ancho);
        _sinErrores(tester, 'exportar a $ancho');

        expect(recibidos, hasLength(1));
        final d = recibidos.single;
        // 45 articulos, 12 sin disponible.
        expect(d.filas, hasLength(33));
        expect(d.filas.every((a) => (a.disponible ?? 0) > 0), isTrue);
        expect(d.nombreEscenario, 'Sin cambios (real)');
        expect(d.fechaCorte, isNotNull);
        expect(d.grupo, '');
        expect(d.tieneCambios, isFalse);
      });
    }

    testWidgets('respeta el grupo y el buscador activos', (tester) async {
      final recibidos = await montarConCaptura(tester, 1400);
      await _elegirEscenario(tester, 'Prueba 1');

      // Grupo: el segundo DropdownButton<String> de la pantalla.
      await _tocar(tester, find.byType(DropdownButton<String>).at(1));
      await _tocar(tester, find.text('Couche').last);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Buscar por código, artículo, familia o tipo',
        ),
        'ART-1',
      );
      await _esperar(tester);
      await exportar(tester, 1400);
      _sinErrores(tester, 'exportar con filtros');

      final d = recibidos.single;
      expect(d.grupo, 'Couche');
      expect(d.busqueda, 'ART-1');
      expect(d.nombreEscenario, 'Prueba 1');
      expect(d.filas, isNotEmpty);
      expect(d.filas.every((a) => a.grpFam == 'Couche'), isTrue);
      expect(d.filas.every((a) => a.codArticulo.contains('ART-1')), isTrue);
      expect(d.filas.every((a) => (a.disponible ?? 0) > 0), isTrue);
      // El escenario tiene el cambio del 115 g de Couche.
      expect(d.cambios.single.texto, 'Couche 115 g: MEDIANO A pasa a LIVIANO');
      // Con un grupo elegido, el costo por tipo es solo de ese grupo.
      expect(d.resultado.every((r) => r.grpFam == 'Couche'), isTrue);
    });

    testWidgets('sin filas con disponible avisa y no genera nada', (
      tester,
    ) async {
      final recibidos = await montarConCaptura(tester, 1400);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Buscar por código, artículo, familia o tipo',
        ),
        'zzz-no-existe',
      );
      await _esperar(tester);
      await exportar(tester, 1400);
      _sinErrores(tester, 'exportar sin filas');

      expect(recibidos, isEmpty);
      expect(
        find.textContaining('No hay artículos con disponible para exportar'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
    });
  });

  group('El PDF', () {
    EscenarioArticuloEntity art(
      String cod, {
      String real = 'MEDIANO A',
      String esc = 'MEDIANO A',
      double? prReal = 100,
      double? prEsc = 100,
      double? disp = 5,
      List<double?>? precios,
      String grp = 'Couche',
      int fam = 8305,
    }) => EscenarioArticuloEntity(
      codigoFamilia: fam,
      grpFam: grp,
      tipoReal: real,
      tipoEscenario: esc,
      costoTM: 900,
      costoPromedioReal: prReal,
      costoPromedioEscenario: prEsc,
      codArticulo: cod,
      datoArt: 'Papel → brillante € $cod',
      utm: 1,
      disponible: disp,
      disponiblePorTonelada: 1,
      precios: precios ?? List.filled(12, null),
    );

    EscenarioGramajeEntity gram({
      bool cambiado = false,
      String grp = 'Couche',
      double gramaje = 115,
      String real = 'MEDIANO A',
      String esc = 'LIVIANO',
      double toneladas = 1,
    }) => EscenarioGramajeEntity(
      idGrpFamiliaSap: BigInt.from(8),
      grpFam: grp,
      gramaje: gramaje,
      idTipoReal: BigInt.from(real.hashCode),
      tipoReal: real,
      idTipoEscenario: BigInt.from(cambiado ? esc.hashCode : real.hashCode),
      tipoEscenario: cambiado ? esc : real,
      articulos: 3,
      toneladas: toneladas,
      dolares: 1,
      costoTon: 1,
    );

    final resultado = [
      EscenarioResultadoEntity(
        idGrpFamiliaSap: BigInt.from(8),
        grpFam: 'Couche',
        idTipo: BigInt.from(1),
        tipo: 'LIVIANO',
        articulosReal: 3,
        articulosEscenario: 4,
        toneladasReal: 10,
        toneladasEscenario: 12,
        costoReal: 800,
        costoEscenario: 812.5,
      ),
    ];

    final articulos = [
      art('A-1', real: 'MEDIANO A', esc: 'LIVIANO', prEsc: 112.5),
      art('A-2', prEsc: 100), // sin cambio
      art('A-3', prEsc: 90), // el tipo igual pero la diferencia no es cero
      art('A-4', disp: 0), // sin disponible: no se imprime
      art('A-5', disp: null), // sin disponible: no se imprime
    ];

    DatosPdfEscenario datos({
      bool cambios = true,
      String grupo = '',
      String busqueda = '',
    }) => armarDatosPdfEscenario(
      nombre: cambios ? 'Prueba 1' : '',
      articulos: articulos,
      gramajes: [gram(cambiado: cambios)],
      resultado: resultado,
      fechaCorte: DateTime(2026, 11, 28, 14, 30),
      grupo: grupo,
      busqueda: busqueda,
      generado: DateTime(2026, 12, 1, 9, 5),
    );

    // El pdf escribe cada palabra como [(palabra)]TJ: se juntan para buscar
    // frases. Sin comprimir el texto queda legible dentro de los bytes.
    String textoDelPdf(List<int> bytes) => RegExp(r'\[\((.*?)\)\]TJ')
        .allMatches(String.fromCharCodes(bytes))
        .map((m) => m.group(1)!.replaceAll(r'\(', '(').replaceAll(r'\)', ')'))
        .join(' ');

    test('decide que se imprime: solo disponible, filtros y marcas', () {
      final d = datos();
      expect(d.filas.map((a) => a.codArticulo), ['A-1', 'A-2', 'A-3']);
      expect(d.conCambio, 2); // A-1 (tipo) y A-3 (diferencia)
      expect(filaConCambio(d.filas[1]), isFalse);
      expect(d.nombreEscenario, 'Prueba 1');
      expect(d.tieneCambios, isTrue);

      expect(datos(busqueda: 'a-2').filas.map((a) => a.codArticulo), ['A-2']);
      expect(datos(grupo: 'Otro').filas, isEmpty);
      expect(datos(cambios: false).nombreEscenario, 'Sin cambios (real)');
      expect(datos(cambios: false).tieneCambios, isFalse);
    });

    test('genera un PDF; con cambios lo dice arriba y los lista', () async {
      final bytes = await generarPdfEscenario(datos(), comprimir: false);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final texto = textoDelPdf(bytes);
      expect(texto, contains('ESTE ESCENARIO CAMBIA 1 GRAMAJE'));
      expect(texto, contains('2 ARTÍCULOS CON DISPONIBLE'));
      expect(
        texto,
        contains('Couche 115 g: MEDIANO A pasa a LIVIANO - 1 artículo'),
      );
      expect(texto, contains('Prueba 1'));
      expect(texto, contains('Costos de SAP al 28/11/2026 14:30'));
      expect(texto, contains('Generado: 01/12/2026 09:05'));
      expect(texto, contains('CAMBIA'));
      expect(texto, isNot(contains('SIN CAMBIOS: el escenario')));
      // Ningun glifo fuera de Latin-1 llega a la fuente: las flechas y el euro
      // de los datos se cambian por texto.
      expect(texto, isNot(contains('→')));
    });

    test('sin cambios dice que es igual a lo real', () async {
      // Escenario igual a lo real: ningun gramaje cambiado y articulos iguales.
      final bytes = await generarPdfEscenario(
        armarDatosPdfEscenario(
          nombre: '',
          articulos: [art('A-2')],
          gramajes: [gram()],
          resultado: resultado,
          fechaCorte: DateTime(2026, 11, 28, 14, 30),
        ),
        comprimir: false,
      );
      final texto = textoDelPdf(bytes);
      expect(texto, contains('SIN CAMBIOS: el escenario es igual a lo real'));
      expect(texto, contains('Sin cambios (real)'));
      expect(texto, isNot(contains('ESTE ESCENARIO CAMBIA')));
      expect(texto, isNot(contains('ARTÍCULOS QUE CAMBIAN')));
      expect(texto, isNot(contains('QUÉ CAMBIA')));
    });

    test('comprimido tambien es un PDF y es mas chico', () async {
      final sin = await generarPdfEscenario(datos(), comprimir: false);
      final con = await generarPdfEscenario(datos());
      expect(String.fromCharCodes(con.take(4)), '%PDF');
      expect(con.length, lessThan(sin.length));
    });

    // Los datos del PDF con las listas de precio que se indican.
    DatosPdfEscenario conListas(
      List<int> conValor, {
      int filas = 3,
      double precio = 120,
    }) => armarDatosPdfEscenario(
      nombre: 'Prueba 1',
      articulos: [
        for (var i = 0; i < filas; i++)
          art(
            'L-$i',
            esc: 'LIVIANO',
            prEsc: 112.5,
            precios: [
              for (var l = 1; l <= 12; l++)
                conValor.contains(l) ? precio + l : null,
            ],
          ),
      ],
      gramajes: [gram(cambiado: true)],
      resultado: resultado,
      fechaCorte: DateTime(2026, 11, 28),
    );

    String paginaDe(List<int> bytes) =>
        RegExp(
          r'/MediaBox\[0 0 ([\d.]+) ([\d.]+)\]',
        ).firstMatch(String.fromCharCodes(bytes))!.group(0)!;

    test('solo se imprimen las listas con algun valor', () {
      expect(conListas([1, 3, 7]).listas, [1, 3, 7]);
      expect(conListas([]).listas, isEmpty);
      // Una lista con un solo valor entre las filas igual se imprime.
      final una = armarDatosPdfEscenario(
        nombre: '',
        articulos: [
          art('X-1'),
          art(
            'X-2',
            precios: [for (var l = 1; l <= 12; l++) l == 5 ? 99.0 : null],
          ),
        ],
        gramajes: const [],
        resultado: const [],
        fechaCorte: null,
      );
      expect(una.listas, [5]);
      // Las listas de los articulos sin disponible no cuentan.
      final sinDisp = armarDatosPdfEscenario(
        nombre: '',
        articulos: [
          art(
            'X-3',
            disp: 0,
            precios: [for (var l = 1; l <= 12; l++) l == 2 ? 50.0 : null],
          ),
        ],
        gramajes: const [],
        resultado: const [],
        fechaCorte: null,
      );
      expect(sinDisp.listas, isEmpty);
    });

    test('siempre A3 horizontal, con pocas o muchas listas', () async {
      for (final (listas, a3) in [
        (<int>[1, 3, 7], true),
        (<int>[1, 2, 3, 4], true),
        (<int>[1, 2, 3, 4, 5], true),
        (<int>[for (var l = 1; l <= 12; l++) l], true),
      ]) {
        final d = conListas(listas);
        expect(d.esA3, a3, reason: '${listas.length} listas');
        expect(d.formato.width > d.formato.height, isTrue);
        expect(
          d.formato.width,
          a3 ? PdfPageFormat.a3.height : PdfPageFormat.a4.height,
        );
        final bytes = await generarPdfEscenario(d, comprimir: false);
        expect(String.fromCharCodes(bytes.take(4)), '%PDF');
        // La hoja que se pinta: 841.9 x 595.3 (A4) o 1190.6 x 841.9 (A3).
        expect(paginaDe(bytes), contains(a3 ? '1190.' : '841.'));
      }
    });

    test('el tono del costo: sube, baja, tipo y sin cambio', () {
      expect(tonoDeCosto(12.5, cambiaTipo: true), TonoCosto.sube);
      expect(tonoDeCosto(12.5, cambiaTipo: false), TonoCosto.sube);
      expect(tonoDeCosto(-3, cambiaTipo: true), TonoCosto.baja);
      expect(tonoDeCosto(-3, cambiaTipo: false), TonoCosto.baja);
      // El costo igual (o con ruido de redondeo) depende solo del tipo.
      expect(tonoDeCosto(0, cambiaTipo: true), TonoCosto.tipo);
      expect(tonoDeCosto(0.001, cambiaTipo: true), TonoCosto.tipo);
      expect(tonoDeCosto(null, cambiaTipo: true), TonoCosto.tipo);
      expect(tonoDeCosto(0, cambiaTipo: false), TonoCosto.igual);
      expect(tonoDeCosto(null, cambiaTipo: false), TonoCosto.igual);
      // Y sobre un articulo entero.
      expect(
        tonoDeFila(art('T-1', esc: 'LIVIANO', prEsc: 110)),
        TonoCosto.sube,
      );
      expect(tonoDeFila(art('T-2', prEsc: 90)), TonoCosto.baja);
      expect(tonoDeFila(art('T-3', esc: 'LIVIANO')), TonoCosto.tipo);
      expect(tonoDeFila(art('T-4')), TonoCosto.igual);
      expect(filaConCambio(art('T-4')), isFalse);
      expect(filaConCambio(art('T-3', esc: 'LIVIANO')), isTrue);
    });

    test('un precio por debajo del costo: por el escenario o ya antes', () {
      EscenarioArticuloEntity conCosto(double? real, double? esc) =>
          art('P-1', prReal: real, prEsc: esc);
      // Costo real 80, del escenario 100: el 90 vendia con ganancia y ahora no.
      expect(
        estadoDePrecio(90, conCosto(80, 100)),
        EstadoPrecio.bajoCostoEscenario,
      );
      // Ya estaba por debajo del costo real (95): no es culpa del escenario.
      expect(estadoDePrecio(90, conCosto(95, 100)), EstadoPrecio.bajoCostoReal);
      // Igual al costo o mas: no se marca.
      expect(estadoDePrecio(100, conCosto(80, 100)), EstadoPrecio.normal);
      expect(estadoDePrecio(130, conCosto(80, 100)), EstadoPrecio.normal);
      // Antes perdia, el escenario baja el costo y ya no: no se marca.
      expect(estadoDePrecio(90, conCosto(95, 85)), EstadoPrecio.normal);
      // Sin costo con que comparar (null o cero): no se colorea.
      expect(estadoDePrecio(50, conCosto(80, null)), EstadoPrecio.normal);
      expect(estadoDePrecio(50, conCosto(80, 0)), EstadoPrecio.normal);
      expect(estadoDePrecio(null, conCosto(80, 100)), EstadoPrecio.normal);
      // Costo real nulo o cero: si el precio esta bajo el del escenario, es
      // culpa del escenario (no hay un real contra el cual ya perdiera).
      expect(
        estadoDePrecio(90, conCosto(null, 100)),
        EstadoPrecio.bajoCostoEscenario,
      );
      expect(
        estadoDePrecio(90, conCosto(0, 100)),
        EstadoPrecio.bajoCostoEscenario,
      );
    });

    test('el resumen cuenta lo que suben, bajan y quedan en perdida', () {
      final precios = [for (var l = 1; l <= 12; l++) l <= 3 ? 105.0 : null];
      final d = armarDatosPdfEscenario(
        nombre: 'Prueba 1',
        articulos: [
          // Sube a 112.5 (de 100): las 3 listas de 105 quedan en perdida.
          art('R-1', esc: 'LIVIANO', prEsc: 112.5, precios: precios),
          // Sube, pero un precio ya estaba bajo el costo real.
          art('R-2', prReal: 110, prEsc: 112.5, precios: precios),
          // Baja: sin perdidas nuevas.
          art('R-3', prEsc: 90, precios: precios),
          // Solo cambia el tipo.
          art('R-4', esc: 'LIVIANO', precios: precios),
          // Sin cambio.
          art('R-5', precios: precios),
        ],
        gramajes: [gram(cambiado: true)],
        resultado: const [],
        fechaCorte: null,
      );
      expect(d.suben, 2);
      expect(d.bajan, 1);
      expect(d.cambianSoloTipo, 1);
      expect(d.conCambio, 4);
      expect(d.articulosEnPerdida, 1);
      expect(d.celdasEnPerdida, 3);
      expect(d.celdasBajoCostoReal, 3);
    });

    test('el PDF con listas: resumen, leyenda y encabezados', () async {
      final precios = [for (var l = 1; l <= 12; l++) l <= 3 ? 105.0 : null];
      final d = armarDatosPdfEscenario(
        nombre: 'Prueba 1',
        articulos: [
          art('R-1', esc: 'LIVIANO', prEsc: 112.5, precios: precios),
          art('R-2', prReal: 110, prEsc: 112.5, precios: precios),
          art('R-3', prEsc: 90, precios: precios),
          art('R-4', esc: 'LIVIANO', precios: precios),
        ],
        gramajes: [gram(cambiado: true)],
        resultado: resultado,
        fechaCorte: DateTime(2026, 11, 28),
      );
      final texto = textoDelPdf(await generarPdfEscenario(d, comprimir: false));
      expect(texto, contains('2 suben de costo, 1 bajan, 1 cambian de tipo'));
      expect(
        texto,
        contains(
          'Precios por debajo del costo por el escenario: 1 artículo (3 celdas de lista)',
        ),
      );
      for (final t in [
        'Costo sube',
        'Costo baja',
        'Cambia el tipo, costo igual',
        'Precio por debajo del costo en el escenario',
        'Precio por debajo del costo real',
      ]) {
        expect(texto, contains(t));
      }
      expect(texto, contains('Precio 1'));
      expect(texto, contains('Precio 3'));
      expect(texto, isNot(contains('Precio 4')));
      expect(texto, contains('105.00'));
    });

    test('la leyenda solo trae los colores que se usan', () async {
      final texto = textoDelPdf(
        await generarPdfEscenario(
          armarDatosPdfEscenario(
            nombre: 'Prueba 1',
            articulos: [art('S-1', prEsc: 90)],
            gramajes: [gram(cambiado: true)],
            resultado: const [],
            fechaCorte: null,
          ),
          comprimir: false,
        ),
      );
      expect(texto, contains('Costo baja'));
      expect(texto, isNot(contains('Costo sube')));
      expect(texto, isNot(contains('Cambia el tipo, costo igual')));
      expect(texto, isNot(contains('Precio por debajo del costo')));
    });

    test('los rotulos de las columnas, en el orden pedido', () async {
      final d = armarDatosPdfEscenario(
        nombre: 'Prueba 1',
        articulos: [
          art(
            'H-1',
            esc: 'LIVIANO',
            prEsc: 112.5,
            precios: [for (var l = 1; l <= 12; l++) l == 1 ? 130.0 : null],
          ),
        ],
        gramajes: [gram(cambiado: true)],
        resultado: resultado,
        fechaCorte: null,
      );
      final texto = textoDelPdf(await generarPdfEscenario(d, comprimir: false));
      // El encabezado de la tabla de articulos que cambian, tras su titulo.
      final desde = texto.indexOf('ARTÍCULOS QUE CAMBIAN');
      expect(desde, greaterThan(0));
      final orden = [
        'Familia',
        'Código',
        'Artículo',
        'Disponible (3 empresas)',
        'Disp. / ton',
        'TIPO (antes / después)',
        'Costo promedio SAP',
        'Costo escenario',
        'Diferencia',
        'Precio 1',
        'Costo TM',
      ];
      var antes = desde;
      for (final t in orden) {
        final i = texto.indexOf(t, antes);
        expect(i, greaterThanOrEqualTo(antes), reason: t);
        antes = i;
      }
      // Los rotulos viejos ya no estan.
      expect(texto, isNot(contains('Prom. real')));
      expect(texto, isNot(contains('Cambio ')));
      // El valor por tonelada sale con 2 decimales (el articulo trae 1).
      expect(texto, contains('1.00'));
    });

    test('muchas filas y 12 listas: A3 y paginan sin romperse', () async {
      final muchos = [
        for (var i = 0; i < 400; i++)
          art(
            'B-$i',
            esc: i.isEven ? 'LIVIANO' : 'MEDIANO A',
            prEsc: 100.0 + i % 7,
            precios: [for (var l = 1; l <= 12; l++) 95.0 + l + i % 9],
          ),
      ];
      final d = armarDatosPdfEscenario(
        nombre: 'Prueba 1',
        articulos: muchos,
        gramajes: [gram(cambiado: true)],
        resultado: resultado,
        fechaCorte: null,
      );
      expect(d.filas, hasLength(400));
      expect(d.listas, hasLength(12));
      final bytes = await generarPdfEscenario(d, comprimir: false);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(paginaDe(bytes), contains('1190.'));
      final texto = textoDelPdf(bytes);
      final paginas =
          RegExp(
            r'/Type/Page[^s]',
          ).allMatches(String.fromCharCodes(bytes)).length;
      expect(paginas, greaterThan(3));
      expect(texto, contains('Costos de SAP: nunca se cargaron'));
      expect(texto, contains('Precio 12'));
      // Las dos secciones, con la cuenta de cada una.
      expect(d.conCambio + d.sinCambio, 400);
      expect(d.sinCambio, greaterThan(0));
      expect(texto, contains('ARTÍCULOS QUE CAMBIAN (${d.conCambio})'));
      expect(texto, contains('ARTÍCULOS SIN CAMBIO (${d.sinCambio})'));
      // Cada fila se imprime una sola vez: el codigo B-123 sale en su columna
      // y dentro del nombre del articulo, y nada mas.
      expect(RegExp(r'(^| )B-123( |$)').allMatches(texto), hasLength(2));
      // Los encabezados se repiten: hay mas de uno por seccion.
      expect(RegExp('Disp\\. / ton').allMatches(texto).length, greaterThan(2));
    });

    // Dos gramajes cambiados de Couche: el de 90 g pasa de LIVIANO a PESADO
    // (sube el costo) y el de 115 g de MEDIANO A a LIVIANO (lo baja). Mas tres
    // articulos con disponible que no cambian y uno cambiado sin disponible.
    EscenarioArticuloEntity c(
      String cod,
      int fam, {
      required String real,
      required String esc,
      required double prEsc,
      double? disp = 5,
      String grp = 'Couche',
    }) => art(
      cod,
      real: real,
      esc: esc,
      prReal: 100,
      prEsc: prEsc,
      disp: disp,
      grp: grp,
      fam: fam,
    );

    EscenarioResultadoEntity res(
      String tipo,
      double real,
      double esc, {
      String grp = 'Couche',
    }) => EscenarioResultadoEntity(
      idGrpFamiliaSap: BigInt.from(8),
      grpFam: grp,
      idTipo: BigInt.from(tipo.hashCode),
      tipo: tipo,
      articulosReal: 3,
      articulosEscenario: 3,
      toneladasReal: 10,
      toneladasEscenario: 10,
      costoReal: real,
      costoEscenario: esc,
    );

    final cambian = [
      c('C-10', 8310, real: 'LIVIANO', esc: 'PESADO', prEsc: 120),
      c('D-2', 8305, real: 'MEDIANO A', esc: 'LIVIANO', prEsc: 90),
      c('C-2', 8310, real: 'LIVIANO', esc: 'PESADO', prEsc: 120),
      c('D-1', 8305, real: 'MEDIANO A', esc: 'LIVIANO', prEsc: 90),
      c('C-3', 8302, real: 'LIVIANO', esc: 'PESADO', prEsc: 120),
      c(
        'X-0',
        8302,
        real: 'LIVIANO',
        esc: 'PESADO',
        prEsc: 120,
        disp: 0,
      ), // sin disponible: no cuenta
    ];
    final iguales = [
      art(
        'P-10',
        real: 'PESADO',
        esc: 'PESADO',
        grp: 'Papel Bond Blanco',
        fam: 8400,
      ),
      art('S-1', real: 'PESADO', esc: 'PESADO'),
      art(
        'P-2',
        real: 'PESADO',
        esc: 'PESADO',
        grp: 'Papel Bond Blanco',
        fam: 8399,
      ),
    ];
    final gramajesDos = [
      gram(
        cambiado: true,
        gramaje: 115,
        real: 'MEDIANO A',
        esc: 'LIVIANO',
        toneladas: 1.25,
      ),
      gram(
        cambiado: true,
        gramaje: 90,
        real: 'LIVIANO',
        esc: 'PESADO',
        toneladas: 4.5,
      ),
      gram(gramaje: 150), // sin cambio: no sale
    ];
    final resultadoDos = [
      res('PESADO', 866.08, 880),
      res('MEDIANO B', 868.41, 868.41),
      res('LIVIANO', 800, 790),
      res('MEDIANO A', 850, 850),
    ];

    DatosPdfEscenario dosGramajes({bool conIguales = true}) =>
        armarDatosPdfEscenario(
          nombre: 'Dos gramajes',
          articulos: [...cambian, if (conIguales) ...iguales],
          gramajes: gramajesDos,
          resultado: resultadoDos,
          fechaCorte: DateTime(2026, 11, 28),
          generado: DateTime(2026, 12, 1, 9, 5),
        );

    int paginasDe(List<int> bytes) =>
        RegExp(
          r'/Type/Page[^s]',
        ).allMatches(String.fromCharCodes(bytes)).length;

    test('el banner cuenta gramajes y articulos que cambian', () async {
      final d = dosGramajes();
      expect(d.cambios, hasLength(2));
      expect(d.conCambio, 5); // X-0 no tiene disponible
      expect(d.sinCambio, 3);
      final texto = textoDelPdf(await generarPdfEscenario(d, comprimir: false));
      expect(texto, contains('ESTE ESCENARIO CAMBIA 2 GRAMAJES'));
      expect(texto, contains('5 ARTÍCULOS CON DISPONIBLE'));
      expect(texto, contains('ARTÍCULOS QUE CAMBIAN (5)'));
      expect(texto, contains('ARTÍCULOS SIN CAMBIO (3)'));
      expect(texto, isNot(contains('SIN CAMBIOS: el escenario')));
      // Una barra por gramaje cambiado, con la cuenta de sus articulos.
      expect(
        texto,
        contains('Couche 90 g: LIVIANO pasa a PESADO - 3 artículos'),
      );
      expect(
        texto,
        contains('Couche 115 g: MEDIANO A pasa a LIVIANO - 2 artículos'),
      );
    });

    test(
      'explica por que cambia el costo de articulos que no cambian de tipo',
      () async {
        final d = dosGramajes();
        final hay = d.filas.any((a) => !a.cambiaDeTipo && filaConCambio(a));
        final texto = textoDelPdf(
          await generarPdfEscenario(d, comprimir: false),
        );
        expect(d.hayCostoSinCambioDeTipo, hay);
        if (hay) {
          expect(
            texto,
            contains('POR QUÉ CAMBIA EL COSTO DE ARTÍCULOS QUE NO'),
          );
          expect(texto, contains('TODOS los gramajes'));
          expect(texto, contains('IGUALES'));
          expect(d.explicacionCostoSinTipo.length, greaterThan(2));
        } else {
          expect(texto, isNot(contains('POR QUÉ CAMBIA EL COSTO')));
          expect(d.explicacionCostoSinTipo, isEmpty);
        }
      },
    );

    test(
      'el recuadro cita los numeros del escenario cuando un tipo cambia de costo',
      () async {
        final d = armarDatosPdfEscenario(
          nombre: 'Costo solo',
          articulos: [
            ...cambian,
            art(
              'L-1',
              real: 'LIVIANO',
              esc: 'LIVIANO',
              prReal: 100,
              prEsc: 90,
              fam: 8302,
            ),
          ],
          gramajes: gramajesDos,
          resultado: resultadoDos,
          fechaCorte: DateTime(2026, 11, 28),
          generado: DateTime(2026, 12, 1, 9, 5),
        );
        expect(d.hayCostoSinCambioDeTipo, isTrue);
        final texto = textoDelPdf(
          await generarPdfEscenario(d, comprimir: false),
        );
        expect(
          texto,
          contains('ATENCIÓN: POR QUÉ CAMBIA EL COSTO DE ARTÍCULOS QUE NO'),
        );
        expect(
          texto,
          contains(
            'Couche 90 g: sale del promedio de LIVIANO y entra al de PESADO.',
          ),
        );
        expect(
          texto,
          contains(
            'Por eso el costo de Couche LIVIANO pasa de 800.00 a 790.00',
          ),
        );
        expect(texto, contains('TODOS los gramajes'));
        expect(texto, contains('IGUALES'));
        // Sin articulos que solo cambien de costo, el recuadro no sale.
        final sin = armarDatosPdfEscenario(
          nombre: 'Sin',
          articulos: [...cambian],
          gramajes: gramajesDos,
          resultado: resultadoDos,
          fechaCorte: null,
          generado: DateTime(2026, 12, 1, 9, 5),
        );
        expect(sin.hayCostoSinCambioDeTipo, isFalse);
        expect(
          textoDelPdf(await generarPdfEscenario(sin, comprimir: false)),
          isNot(contains('POR QUÉ CAMBIA EL COSTO')),
        );
      },
    );

    test('QUE CAMBIA trae una fila por gramaje cambiado, en orden', () async {
      final d = dosGramajes();
      expect(d.queCambia.map((m) => m.gramajesTexto), ['90 g', '115 g']);
      expect(d.queCambia.map((m) => m.articulos), [3, 2]);
      expect(d.queCambia.map((m) => m.familias), [2, 1]);
      expect(d.queCambia.map((m) => m.toneladas), [4.5, 1.25]);
      expect(d.queCambia.map((m) => '${m.tipoReal}>${m.tipoEscenario}'), [
        'LIVIANO>PESADO',
        'MEDIANO A>LIVIANO',
      ]);
      final texto = textoDelPdf(await generarPdfEscenario(d, comprimir: false));
      expect(texto, contains('QUÉ CAMBIA'));
      expect(texto, contains('Tipo actual / Tipo nuevo'));
      // Las dos cajas y la palabra entre ambas.
      expect(texto, contains('LIVIANO pasa a PESADO'));
      expect(texto, contains('4.5'));
    });

    test('un gramaje que no cambia no sale en el resumen', () {
      final d = dosGramajes();
      expect(d.cambios.map((x) => x.gramaje), ['90', '115']);
      expect(d.movimientos.every((m) => !m.gramajes.contains('150')), isTrue);
    });

    test('varios gramajes con el mismo cambio comparten una sola barra', () {
      final d = armarDatosPdfEscenario(
        nombre: 'Prueba',
        articulos: [c('M-1', 8305, real: 'LIVIANO', esc: 'PESADO', prEsc: 120)],
        gramajes: [
          gram(cambiado: true, gramaje: 115, real: 'LIVIANO', esc: 'PESADO'),
          gram(cambiado: true, gramaje: 90, real: 'LIVIANO', esc: 'PESADO'),
        ],
        resultado: const [],
        fechaCorte: null,
      );
      expect(d.cambios, hasLength(2));
      expect(d.movimientos, hasLength(1));
      expect(d.movimientos.single.gramajes, ['90', '115']);
      expect(
        d.movimientos.single.tituloConArticulos,
        'Couche 90 g y 115 g: LIVIANO pasa a PESADO - 1 artículo',
      );
    });

    test(
      'solo los tipos con efecto van en la tabla; el resto, en una linea',
      () async {
        final d = dosGramajes();
        expect(d.efectos.map((r) => r.tipo), ['LIVIANO', 'PESADO']);
        expect(d.sinEfecto.map((r) => r.tipo), ['MEDIANO A', 'MEDIANO B']);
        expect(
          d.textoSinEfecto,
          'Sin cambio: MEDIANO A 850.00, MEDIANO B 868.41',
        );
        final texto = textoDelPdf(
          await generarPdfEscenario(d, comprimir: false),
        );
        expect(
          texto,
          contains('EFECTO EN EL COSTO PROMEDIO (USD por tonelada)'),
        );
        expect(texto, contains('Costo actual SAP'));
        expect(
          texto,
          contains('Sin cambio: MEDIANO A 850.00, MEDIANO B 868.41'),
        );
        // El tipo sin efecto sale solo en esa linea (no tiene fila en la tabla).
        expect(RegExp('MEDIANO B').allMatches(texto), hasLength(1));
        // Diferencia con signo y su porcentaje.
        expect(texto, contains('-10.00'));
        expect(texto, contains('-1.25 %'));
        expect(texto, contains('+13.92'));
        expect(texto, contains('+1.61 %'));
      },
    );

    test('con varios grupos la linea sin efecto nombra el grupo', () {
      final d = armarDatosPdfEscenario(
        nombre: '',
        articulos: const [],
        gramajes: const [],
        resultado: [
          res('PESADO', 866.08, 866.08),
          res('PESADO', 700, 700, grp: 'Papel Bond Blanco'),
        ],
        fechaCorte: null,
      );
      expect(d.efectos, isEmpty);
      expect(
        d.textoSinEfecto,
        'Sin cambio: Couche PESADO 866.08, Papel Bond Blanco PESADO 700.00',
      );
    });

    test('los articulos se separan en dos secciones y van ordenados', () async {
      // Mezclados a proposito: el orden sale del armado, no de la entrada.
      final d = dosGramajes();
      expect(d.filasConCambio.map((a) => a.codArticulo), [
        'C-3', // 90 g: familia 8302
        'C-2', // 90 g: familia 8310, codigo natural (2 antes que 10)
        'C-10',
        'D-1', // 115 g
        'D-2',
      ]);
      expect(d.filasSinCambio.map((a) => a.codArticulo), [
        'S-1', // Couche antes que Papel Bond Blanco
        'P-2', // familia 8399
        'P-10', // familia 8400
      ]);
      final bytes = await generarPdfEscenario(d, comprimir: false);
      final texto = textoDelPdf(bytes);
      final marcas = [
        'ARTÍCULOS QUE CAMBIAN (5)',
        'C-3',
        'C-2',
        'C-10',
        'D-1',
        'D-2',
        'ARTÍCULOS SIN CAMBIO (3)',
        'S-1',
        'P-2',
        'P-10',
      ];
      var antes = -1;
      for (final t in marcas) {
        final i = texto.indexOf(t, antes + 1);
        expect(i, greaterThan(antes), reason: t);
        antes = i;
      }
      // Resumen, cambian y sin cambio: cada seccion en su hoja.
      expect(paginasDe(bytes), 3);
      // Lo que no cambia va sin cajas ni marcas de cambio.
      final sin = texto.substring(texto.indexOf('ARTÍCULOS SIN CAMBIO'));
      expect(sin, isNot(contains('CAMBIA')));
      expect(sin, isNot(contains('pasa a')));
      expect(sin, isNot(contains('antes')));
      // El articulo sin disponible no sale en ninguna.
      expect(texto, isNot(contains('X-0')));
    });

    test('sin articulos sin cambio esa seccion se omite', () async {
      final bytes = await generarPdfEscenario(
        dosGramajes(conIguales: false),
        comprimir: false,
      );
      final texto = textoDelPdf(bytes);
      expect(texto, contains('ARTÍCULOS QUE CAMBIAN (5)'));
      expect(texto, isNot(contains('ARTÍCULOS SIN CAMBIO')));
      expect(paginasDe(bytes), 2);
    });

    test(
      'sin articulos que cambian solo queda la seccion sin cambio',
      () async {
        final d = armarDatosPdfEscenario(
          nombre: '',
          articulos: iguales,
          gramajes: const [],
          resultado: resultadoDos,
          fechaCorte: null,
        );
        expect(d.tieneCambios, isFalse);
        expect(d.efectos.map((r) => r.tipo), ['LIVIANO', 'PESADO']);
        final bytes = await generarPdfEscenario(d, comprimir: false);
        final texto = textoDelPdf(bytes);
        expect(texto, contains('SIN CAMBIOS: el escenario es igual a lo real'));
        expect(texto, isNot(contains('ARTÍCULOS QUE CAMBIAN')));
        expect(texto, contains('ARTÍCULOS SIN CAMBIO (3)'));
        expect(paginasDe(bytes), 2);
      },
    );

    test('el grupo y el buscador activos tambien filtran las secciones', () {
      final d = armarDatosPdfEscenario(
        nombre: 'Dos gramajes',
        articulos: [...cambian, ...iguales],
        gramajes: gramajesDos,
        resultado: resultadoDos,
        fechaCorte: null,
        grupo: 'Papel Bond Blanco',
      );
      expect(d.filasConCambio, isEmpty);
      expect(d.filasSinCambio.map((a) => a.codArticulo), ['P-2', 'P-10']);
      final b = armarDatosPdfEscenario(
        nombre: 'Dos gramajes',
        articulos: [...cambian, ...iguales],
        gramajes: gramajesDos,
        resultado: resultadoDos,
        fechaCorte: null,
        busqueda: 'd-1',
      );
      expect(b.filasConCambio.map((a) => a.codArticulo), ['D-1']);
      expect(b.filasSinCambio, isEmpty);
    });

    test(
      'solo Latin-1: los simbolos de los datos se cambian por texto',
      () async {
        final d = armarDatosPdfEscenario(
          nombre: 'Escenario → ñandú €',
          articulos: [art('U-1', real: 'MEDIANO A', esc: 'LIVIANO', prEsc: 90)],
          gramajes: [gram(cambiado: true)],
          resultado: resultado,
          fechaCorte: null,
        );
        final texto = textoDelPdf(
          await generarPdfEscenario(d, comprimir: false),
        );
        expect(texto.runes.every((r) => r <= 255), isTrue);
        for (final raro in ['→', '€', '↑', '↓', '▲', '▼', '≥', '≤']) {
          expect(texto, isNot(contains(raro)));
        }
        // Las flechas pasan a "a" y lo que no existe en Latin-1 a "?".
        expect(texto, contains('ñandú ?'));
        expect(RegExp(r'Papel\s+a\s+brillante \? U-1').hasMatch(texto), isTrue);
        // El cambio de tipo se escribe con palabras, no con simbolos.
        expect(texto, contains('MEDIANO A pasa a LIVIANO'));
      },
    );

    test('los rotulos no se parten, ni con 12 listas de precio', () async {
      for (final listas in [
        <int>[1, 2, 3],
        <int>[for (var l = 1; l <= 12; l++) l],
      ]) {
        final d = armarDatosPdfEscenario(
          nombre: 'Prueba 1',
          articulos: [
            for (var i = 0; i < 4; i++)
              art(
                'W-$i',
                esc: i.isEven ? 'LIVIANO' : 'MEDIANO A',
                prEsc: 110,
                precios: [
                  for (var l = 1; l <= 12; l++)
                    listas.contains(l) ? 123456.78 : null,
                ],
              ),
          ],
          gramajes: [gram(cambiado: true)],
          resultado: resultado,
          fechaCorte: null,
        );
        final texto = textoDelPdf(
          await generarPdfEscenario(d, comprimir: false),
        );
        // Una palabra partida deja dos pedazos: la palabra entera deja de
        // existir como token.
        for (final w in [
          'Diferencia',
          'Disponible',
          'promedio',
          'escenario',
          'CAMBIA',
          'Familia',
          'Código',
          'Artículo',
          'Toneladas',
          'Familias',
          'Gramaje',
          'Precio',
        ]) {
          expect(
            RegExp('(^| )$w( |\$)').hasMatch(texto),
            isTrue,
            reason: '"$w" con ${listas.length} listas',
          );
        }
        for (final pedazo in ['Diferenci a', 'CAMBI A', 'Disponibl e']) {
          expect(texto, isNot(contains(pedazo)));
        }
      }
    });

    test('el model de un articulo de gramaje sin familia', () {
      final a =
          EscenarioArticuloGramajeModel.fromJson({
            'codArticulo': 'X-1',
            'datoArt': 'Algo',
            'codigoFamilia': null,
            'grpFam': 'Couche',
            'tipoReal': 'LIVIANO',
            'tipoEscenario': 'MEDIANO B',
            'disponible': '2,5',
            'toneladas': 1,
          }).toEntity();
      expect(a.codigoFamilia, isNull);
      expect(a.sinFamilia, isTrue);
      expect(a.cambiaDeTipo, isTrue);
      expect(a.disponible, 2.5);
      final json = EscenarioArticuloGramajeModel.fromEntity(a).toJson();
      expect(json['codigoFamilia'], isNull);
      expect(json['codArticulo'], 'X-1');
      expect(
        EscenarioArticuloGramajeModel.fromJson({
          'codigoFamilia': 8305,
        }).toEntity().codigoFamilia,
        8305,
      );
    });
  });

  // Capturas

  final capturar = Platform.environment['CAPTURA'] != null;
  const salida = 'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas';

  Future<void> tomar(
    WidgetTester tester,
    String nombre,
    double ancho,
    double alto, {
    bool oscuro = false,
  }) async {
    final clave = GlobalKey();
    final repo = _RepoFalso();
    await _montar(
      tester,
      repo,
      ancho,
      alto: alto,
      oscuro: oscuro,
      clave: clave,
    );
    await _elegirEscenario(tester, 'Prueba 1');
    await tester.runAsync(() async {
      final limite =
          clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final imagen = await limite.toImage(pixelRatio: 1);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      File('$salida/$nombre.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    _sinErrores(tester, 'captura $nombre');
  }

  Future<void> tomarDialogo(
    WidgetTester tester,
    String nombre,
    double ancho,
    double alto,
  ) async {
    final clave = GlobalKey();
    await _montar(tester, _RepoFalso(), ancho, alto: alto, clave: clave);
    await _elegirEscenario(tester, 'Prueba 1');
    await abrirArticulos(tester, ancho, 115);
    await tester.runAsync(() async {
      final limite =
          clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final imagen = await limite.toImage(pixelRatio: 1);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      File('$salida/$nombre.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    _sinErrores(tester, 'captura $nombre');
  }

  testWidgets(
    'Captura dialogo 1400',
    skip: !capturar,
    (tester) async =>
        tomarDialogo(tester, 'escenario_tipo_articulos_1400', 1400, 900),
  );
  testWidgets(
    'Captura dialogo 360',
    skip: !capturar,
    (tester) async =>
        tomarDialogo(tester, 'escenario_tipo_articulos_360', 360, 780),
  );

  for (final (ancho, alto) in const [
    (360.0, 3300.0),
    (800.0, 3000.0),
    (1400.0, 2000.0),
  ]) {
    testWidgets(
      'Captura ${ancho.toInt()}',
      skip: !capturar,
      (tester) async =>
          tomar(tester, 'escenario_tipo_${ancho.toInt()}', ancho, alto),
    );
  }
  testWidgets(
    'Captura 1400 oscuro',
    skip: !capturar,
    (tester) async =>
        tomar(tester, 'escenario_tipo_1400_oscuro', 1400, 2000, oscuro: true),
  );
}

/// Un repositorio cuyas lecturas fallan con un mensaje de negocio hasta que
/// [falla] pase a false.
class _RepoFalsoQueFalla extends _RepoFalso {
  bool falla = true;

  @override
  Future<List<EscenarioResultadoEntity>> obtenerResultadoEscenario(
    String nombre,
  ) async {
    if (falla) throw Exception('El servidor no responde. Intente de nuevo.');
    return super.obtenerResultadoEscenario(nombre);
  }
}
