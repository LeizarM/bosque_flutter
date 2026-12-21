import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/grupo_familia_sap_model.dart';
import 'package:bosque_flutter/data/repositories/precios_impl.dart';
import 'package:bosque_flutter/domain/entities/grupo_fam_tipo_rango_gram_entity.dart';
import 'package:bosque_flutter/domain/entities/rango_gramaje_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/domain/entities/grupo_familia_sap_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/screens/precios/parametros_precios_screen.dart';

/// Tarjeta «Costo por tipo» de Parametros de precios: la bandera costoPorTipo
/// de tpr_grupoFamiliaSap, de la red al widget.

GrupoFamiliaSapEntity _grupo(
  int id,
  String nombre, {
  bool costoPorTipo = false,
}) =>
    GrupoFamiliaSapModel.fromJson({
      'idGrpFamiliaSap': id,
      'grpFam': nombre,
      'alias': nombre.toUpperCase(),
      'codGrpFamSap': '$id',
      'codGrpFamSapEpp': '$id',
      'codGrpFamSapProdPap': '$id',
      'costoPorTipo': costoPorTipo,
    }).toEntity();

/// Doble del repositorio: guarda los grupos y los cambia al registrar, como la
/// base. Lo que no se declara cae en noSuchMethod.
class _RepoFalso implements PreciosRepository {
  var grupos = [
    _grupo(8, 'Couche', costoPorTipo: true),
    _grupo(10, 'Papel Bond Blanco', costoPorTipo: true),
    _grupo(11, 'Adhesivos'),
  ];
  final registrados = <GrupoFamiliaSapEntity>[];

  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  @override
  Future<List<GrupoFamiliaSapEntity>> obtenerGruposFamiliaSap() async => grupos;

  // Las otras tarjetas de la pantalla piden listas: vacias bastan.
  @override
  Future<List<GrupoFamTipoRangoGramEntity>> obtenerParametrosGramaje() async =>
      const [];
  @override
  Future<List<TipoProductoEntity>> obtenerTipos({BigInt? idTipo}) async =>
      const [];
  @override
  Future<List<RangoGramajeEntity>> obtenerRangosGramaje() async => const [];

  @override
  Future<BigInt> registrarGrupoFamiliaSap(GrupoFamiliaSapEntity g) async {
    registrados.add(g);
    grupos = [
      for (final x in grupos) x.idGrpFamiliaSap == g.idGrpFamiliaSap ? g : x,
    ];
    return g.idGrpFamiliaSap;
  }
}

/// Red simulada que guarda el cuerpo de cada pedido.
class _Red implements HttpClientAdapter {
  _Red(this.cuerpoRespuesta);

  final Object cuerpoRespuesta;
  final cuerpos = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions opciones,
    Stream<Uint8List>? cuerpo,
    Future<void>? cancelar,
  ) async {
    cuerpos.add(opciones.data);
    return ResponseBody.fromString(
      jsonEncode(cuerpoRespuesta),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _montar(WidgetTester tester, double ancho, _RepoFalso repo) async {
  tester.view.physicalSize = Size(ancho, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [preciosRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        builder:
            (context, child) => ResponsiveBreakpoints.builder(
              child: child!,
              breakpoints: ResponsiveUtilsBosque.breakpoints,
            ),
        home: const Scaffold(body: ParametrosPreciosScreen()),
      ),
    ),
  );
  // pump() y no pumpAndSettle(): hay esqueletos que animan en bucle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

Future<void> _tocar(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pump();
  await tester.tap(f.first, warnIfMissed: false);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

/// Desmonta y deja correr los 5 s del aviso: si no, su temporizador queda pendiente.
void prueba(String nombre, Future<void> Function(WidgetTester) cuerpo) =>
    testWidgets(nombre, (tester) async {
      await cuerpo(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.testLoad(
      fileInput:
          'BASE_URL_DEV=http://127.0.0.1:1\nBASE_URL_PROD=http://127.0.0.1:1',
    );
    // La fuente real: la de reemplazo de flutter test ensancha el texto y marca
    // desbordes que la app no tiene.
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
  });

  group('Repositorio', () {
    test('el modelo lee y escribe costoPorTipo; sin la columna vale false', () {
      final con = GrupoFamiliaSapModel.fromJson({
        'idGrpFamiliaSap': 8,
        'grpFam': 'Couche',
        'costoPorTipo': true,
      });
      expect(con.toEntity().costoPorTipo, isTrue);
      expect(con.toJson()['costoPorTipo'], isTrue);

      final sin = GrupoFamiliaSapModel.fromJson({'idGrpFamiliaSap': 9});
      expect(sin.toEntity().costoPorTipo, isFalse);
      expect(sin.toJson()['costoPorTipo'], isFalse);
    });

    test('registrarGrupoFamiliaSap manda costoPorTipo al backend', () async {
      final red = _Red({'message': 'ok', 'data': 8, 'status': 201});
      final repo = PreciosImpl();
      repo.dio.interceptors.clear();
      repo.dio.httpClientAdapter = red;

      await repo.registrarGrupoFamiliaSap(
        _grupo(8, 'Couche').copyWith(costoPorTipo: true),
      );

      final cuerpo = red.cuerpos.single as Map;
      expect(cuerpo['idGrpFamiliaSap'], 8);
      expect(cuerpo['costoPorTipo'], isTrue);
      expect(cuerpo['codGrpFamSap'], '8', reason: 'la fila viaja completa');
    });

    test('obtenerGruposFamiliaSap lee costoPorTipo de cada fila', () async {
      final red = _Red({
        'message': 'ok',
        'status': 200,
        'data': [
          {'idGrpFamiliaSap': 8, 'grpFam': 'Couche', 'costoPorTipo': true},
          {'idGrpFamiliaSap': 11, 'grpFam': 'Adhesivos', 'costoPorTipo': false},
        ],
      });
      final repo = PreciosImpl();
      repo.dio.interceptors.clear();
      repo.dio.httpClientAdapter = red;

      final grupos = await repo.obtenerGruposFamiliaSap();

      expect(grupos.map((g) => g.costoPorTipo), [true, false]);
    });
  });

  for (final ancho in const <double>[360, 900, 1400]) {
    // A partir de 1240 px las fichas van en una columna de 400 px.
    final chico = Aire.de(ancho >= 1240 ? 400 : ancho).esChico;
    // Con aire chico la accion es un icono con tooltip; si no, un boton con texto.
    Finder agregar() =>
        chico ? find.byTooltip('Agregar grupo') : find.text('Agregar grupo');

    group('Tarjeta Costo por tipo a $ancho px', () {
      prueba('lista solo los grupos con la bandera y no desborda', (
        tester,
      ) async {
        await _montar(tester, ancho, _RepoFalso());
        expect(tester.takeException(), isNull);
        expect(find.text('Costo por tipo'), findsOneWidget);
        expect(find.byKey(const ValueKey('costo-tipo-8')), findsOneWidget);
        expect(find.byKey(const ValueKey('costo-tipo-10')), findsOneWidget);
        expect(find.byKey(const ValueKey('costo-tipo-11')), findsNothing);
      });

      prueba('agregar un grupo escribe la fila completa con la bandera', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);

        await _tocar(tester, agregar());
        await _tocar(
          tester,
          find.byType(DropdownButtonFormField<GrupoFamiliaSapEntity>),
        );
        // El selector ofrece solo el que falta.
        expect(
          find.text('Couche'),
          findsNWidgets(1),
          reason: 'solo en la lista',
        );
        await _tocar(tester, find.text('Adhesivos').last);
        await _tocar(tester, find.text('Agregar').last);

        expect(repo.registrados, hasLength(1));
        expect(repo.registrados.single.idGrpFamiliaSap, BigInt.from(11));
        expect(repo.registrados.single.costoPorTipo, isTrue);
        expect(repo.registrados.single.codGrpFamSap, '11');
        expect(find.byKey(const ValueKey('costo-tipo-11')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      prueba('quitar pide confirmacion y apaga la bandera', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);

        await _tocar(tester, find.byTooltip('Quitar Couche'));
        expect(find.text('¿Quitar Couche?'), findsOneWidget);
        // Cancelar no escribe nada.
        await _tocar(tester, find.text('Cancelar'));
        expect(repo.registrados, isEmpty);

        await _tocar(tester, find.byTooltip('Quitar Couche'));
        await _tocar(tester, find.text('Quitar').last);

        expect(repo.registrados.single.idGrpFamiliaSap, BigInt.from(8));
        expect(repo.registrados.single.costoPorTipo, isFalse);
        expect(find.byKey(const ValueKey('costo-tipo-8')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      prueba('sin grupos marcados avisa y el boton sigue disponible', (
        tester,
      ) async {
        final repo =
            _RepoFalso()
              ..grupos = [_grupo(8, 'Couche'), _grupo(11, 'Adhesivos')];
        await _montar(tester, ancho, repo);

        expect(
          find.textContaining('Ningún grupo calcula el costo por tipo'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });
  }
}
