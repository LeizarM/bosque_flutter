import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/core/utils/solapes_rango.dart';
import 'package:bosque_flutter/data/models/ajuste_rango_model.dart';
import 'package:bosque_flutter/data/models/grupo_familia_sap_model.dart';
import 'package:bosque_flutter/data/models/rango_gramaje_model.dart';
import 'package:bosque_flutter/data/models/tipo_producto_model.dart';
import 'package:bosque_flutter/data/repositories/precios_impl.dart';
import 'package:bosque_flutter/domain/entities/ajuste_rango_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/grupo_fam_tipo_rango_gram_entity.dart';
import 'package:bosque_flutter/domain/entities/grupo_familia_sap_entity.dart';
import 'package:bosque_flutter/domain/entities/rango_gramaje_entity.dart';
import 'package:bosque_flutter/domain/entities/costo_iva_it_entity.dart';
import 'package:bosque_flutter/domain/entities/tc_ancla_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/screens/precios/parametros_precios_screen.dart';

/// Corregir los rangos de gramaje que se pisan: el aviso y la etiqueta "Revisar"
/// de la seccion "Parametros de gramaje", los dialogos "uno por uno" y "en
/// lote" con un repositorio falso, y el repositorio real contra respuestas HTTP
/// simuladas (404, 400 y 500 incluidos). Cada pantalla se monta en ancho de
/// telefono, tableta y escritorio y falla ante cualquier excepcion de Flutter
/// (desbordes incluidos).

const _tipos = {1: 'LIVIANO', 2: 'MEDIANO', 3: 'PESADO', 4: 'OTROS'};

const _nombres = {
  26: 'Adhesivo Brillo',
  27: 'Adhesivo Mate',
  8: 'Couche',
  12: 'Kraft',
  13: 'Termico',
  10: 'Bond',
};

/// (grupo, tipo, min, max). Se pisan: Adhesivo Brillo y Mate (LIVIANO y MEDIANO),
/// Termico (se tocan en 60) y Bond (sin sugerencia: el mediano esta dentro del
/// liviano). No se marcan: Couche (separados) ni Kraft (rangos identicos).
const _inicial = <(int, int, double, double)>[
  (26, 1, 35, 65),
  (26, 2, 50, 240),
  (26, 3, 250, 350),
  (27, 1, 35, 65),
  (27, 2, 50, 240),
  (27, 3, 250, 350),
  (8, 1, 57, 90),
  (8, 2, 91, 150),
  (8, 3, 151, 350),
  (12, 1, 0, 999),
  (12, 2, 0, 999),
  (12, 3, 0, 999),
  (13, 1, 40, 60),
  (13, 2, 60, 120),
  (10, 1, 40, 100),
  (10, 2, 50, 70),
];

const _msg404 =
    'El servidor todavía no tiene la corrección de rangos de gramaje. '
    'Avise a Sistemas para que la publiquen.';

/// Doble del repositorio con un catalogo que de verdad cambia al aplicar: asi se
/// prueba que la pantalla recarga y el aviso se achica.
class _RepoFalso implements PreciosRepository {
  _RepoFalso() {
    for (final (g, t, min, max) in _inicial) {
      pares[(g, t)] = (min, max);
    }
  }

  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  final pares = <(int, int), (double, double)>{};

  /// Cada consulta de impacto y cada aplicacion que llegan al backend.
  final consultas = <List<AjusteRangoEntity>>[];
  final aplicados = <List<AjusteRangoEntity>>[];

  /// Si se llena, el impacto responde como un backend sin la funcion (404).
  String? impactoFalla;

  /// Si se llena, ajustar responde como el 400 de "no empeora".
  String? rechazoAjuste;

  /// El impacto dice que el ajuste dejaria un par mas pisandose.
  bool forzarEmpeora = false;

  int _idRango((int, int) clave) => pares.keys.toList().indexOf(clave) + 1;

  List<RangoTipo> _filasDe(int grupo, Map<(int, int), (double, double)> m) => [
    for (final e in m.entries)
      if (e.key.$1 == grupo)
        RangoTipo(
          idGrpFamiliaSap: grupo,
          grupo: _nombres[grupo]!,
          idTipo: e.key.$2,
          tipo: _tipos[e.key.$2]!,
          min: e.value.$1,
          max: e.value.$2,
        ),
  ];

  @override
  Future<List<AjusteRangoImpactoEntity>> obtenerImpactoAjusteRangos(
    List<AjusteRangoEntity> ajustes,
  ) async {
    consultas.add(ajustes);
    if (impactoFalla != null) throw Exception(impactoFalla);

    final despues = {...pares};
    for (final a in ajustes) {
      despues[(a.idGrpFamiliaSap.toInt(), a.idTipo.toInt())] = (a.min, a.max);
    }
    return [
      for (final a in ajustes)
        () {
          final g = a.idGrpFamiliaSap.toInt();
          final t = a.idTipo.toInt();
          final actual = pares[(g, t)]!;
          final antes = contarSolapes(_filasDe(g, pares));
          final tras = contarSolapes(_filasDe(g, despues));
          return AjusteRangoImpactoEntity(
            idGrpFamiliaSap: a.idGrpFamiliaSap,
            idTipo: a.idTipo,
            grpFam: _nombres[g]!,
            tipo: _tipos[t]!,
            minActual: actual.$1,
            maxActual: actual.$2,
            minNuevo: a.min,
            maxNuevo: a.max,
            familias: 3,
            familiasActivas: 2,
            articulos: 20,
            articulosFuera: a.min > actual.$1 ? 4 : 0,
            solapesAntes: antes,
            solapesDespues: forzarEmpeora ? antes + 1 : tras,
          );
        }(),
    ];
  }

  @override
  Future<int> ajustarRangosGramaje(List<AjusteRangoEntity> ajustes) async {
    if (rechazoAjuste != null) throw Exception(rechazoAjuste);
    aplicados.add(ajustes);
    for (final a in ajustes) {
      pares[(a.idGrpFamiliaSap.toInt(), a.idTipo.toInt())] = (a.min, a.max);
    }
    return ajustes.length;
  }

  @override
  Future<List<GrupoFamiliaSapEntity>> obtenerGruposFamiliaSap() async => [
    for (final e in _nombres.entries)
      GrupoFamiliaSapModel.fromJson({
        'idGrpFamiliaSap': e.key,
        'grpFam': e.value,
        'alias': e.value.toUpperCase(),
        'codGrpFamSap': '${e.key}',
        'codGrpFamSapEpp': '${e.key}',
        'codGrpFamSapProdPap': '${e.key}',
      }).toEntity(),
  ];

  List<TipoProductoEntity> get _entidadesTipo => [
    for (final e in _tipos.entries)
      TipoProductoModel.fromJson({
        'idTipo': e.key,
        'tipo': e.value,
        'estado': 1,
      }).toEntity(),
  ];

  @override
  Future<List<TipoProductoEntity>> obtenerTipos({BigInt? idTipo}) async =>
      _entidadesTipo;

  @override
  Future<List<TipoProductoEntity>> obtenerTiposActivos() async =>
      _entidadesTipo;

  List<RangoGramajeEntity> get _entidadesRango => [
    for (final e in pares.entries)
      RangoGramajeModel.fromJson({
        'idRangoGram': _idRango(e.key),
        'min': e.value.$1,
        'max': e.value.$2,
      }).toEntity(),
  ];

  @override
  Future<List<RangoGramajeEntity>> obtenerRangosGramaje() async =>
      _entidadesRango;

  /// Cuantas veces se leyo lo que usa la ficha de familia.
  int lecturasCombo = 0;
  int lecturasPorGrupo = 0;

  @override
  Future<List<RangoGramajeEntity>> obtenerRangosGramajeParaCombo() async {
    lecturasCombo++;
    return _entidadesRango;
  }

  @override
  Future<List<GrupoFamTipoRangoGramEntity>> obtenerParametrosPorGrupoFamilia(
    BigInt idGrpFamiliaSap,
  ) async {
    lecturasPorGrupo++;
    return [
      for (final p in await obtenerParametrosGramaje())
        if (BigInt.from(p.idGrpFamiliaSap) == idGrpFamiliaSap) p,
    ];
  }

  @override
  Future<List<GrupoFamTipoRangoGramEntity>> obtenerParametrosGramaje() async =>
      [
        for (final k in pares.keys)
          GrupoFamTipoRangoGramEntity(
            idGrpFamiliaSap: k.$1,
            idTipo: k.$2,
            idRangoGram: _idRango(k),
            audUsuario: BigInt.zero,
          ),
      ];

  // Las otras secciones de la pantalla: vacias, sin ruido.
  @override
  Future<List<CostoIvaItEntity>> obtenerCostosIvaIt() async => const [];
  @override
  Future<List<TcAnclaEntity>> obtenerAnclasTipoCambio() async => const [];
  @override
  Future<List<GramajeTipoEntity>> obtenerGramajesTipo({
    BigInt? idGrpFamiliaSap,
    bool? soloMovibles,
  }) async => const [];
  @override
  Future<List<GramajeSinTipoEntity>> obtenerGramajesSinTipo({
    BigInt? idGrpFamiliaSap,
  }) async => const [];
}

Widget _app(Widget pantalla, _RepoFalso repo, {ThemeData? tema}) =>
    ProviderScope(
      overrides: [preciosRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: tema ?? ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        // Igual que la app: las tablas del modulo lo exigen.
        builder:
            (context, child) => ResponsiveBreakpoints.builder(
              child: child!,
              breakpoints: ResponsiveUtilsBosque.breakpoints,
            ),
        home: Scaffold(body: pantalla),
      ),
    );

Future<void> _montar(
  WidgetTester tester,
  double ancho,
  _RepoFalso repo, {
  double alto = 1000,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(const ParametrosPreciosScreen(), repo));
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

/// Deja pasar la espera de 400 ms del dialogo y la respuesta del impacto.
Future<void> _esperarImpacto(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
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

/// testWidgets que al terminar desmonta y deja correr los 5 s del aviso: sin eso
/// el temporizador del toast queda pendiente y la prueba falla.
void prueba(String nombre, Future<void> Function(WidgetTester) cuerpo) =>
    testWidgets(nombre, (tester) async {
      await cuerpo(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

Finder get _enDialogo => find.byType(Dialog);

Finder _deDialogo(Finder f) => find.descendant(of: _enDialogo, matching: f);

Finder get _camposDelDialogo => _deDialogo(find.byType(TextField));

/// Las celdas "Se pisan" del dialogo (una por cada par que cambia).
Finder get _todosLosPisan => _deDialogo(
  find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('pisan-'),
  ),
);

/// Lo que dice la celda "Se pisan" de un par: "1>0" es de 1 a 0 pares. La
/// flecha entre las dos cifras es un icono.
String _pisan(WidgetTester tester, String clave) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(ValueKey('pisan-$clave')),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data)
    .join('>');

FilledButton _boton(WidgetTester tester, String texto) => tester
    .widget<FilledButton>(_deDialogo(find.widgetWithText(FilledButton, texto)));

/// Abre "Corregir en lote" desde el aviso.
Future<void> _abrirLote(WidgetTester tester) =>
    _tocar(tester, find.widgetWithText(FilledButton, 'Corregir en lote'));

/// Abre "Corregir" del primer grupo de la lista (Adhesivo Brillo): en la tabla
/// es un boton con tooltip; en tarjetas, una opcion del menu.
Future<void> _abrirUno(WidgetTester tester, bool tarjetas) async {
  if (tarjetas) {
    await _tocar(tester, find.byTooltip('Acciones').first);
    await _tocar(tester, find.text('Corregir rangos'));
  } else {
    await _tocar(tester, find.byTooltip('Corregir rangos del grupo').first);
  }
}

class _Red implements HttpClientAdapter {
  _Red(this.status, this.cuerpo);

  final int status;
  final Object? cuerpo;
  Object? ultimoCuerpo;
  String? ultimaRuta;

  @override
  Future<ResponseBody> fetch(
    RequestOptions opciones,
    Stream<Uint8List>? cuerpoPedido,
    Future<void>? cancelar,
  ) async {
    ultimaRuta = opciones.path;
    ultimoCuerpo = opciones.data;
    return ResponseBody.fromString(
      cuerpo == null ? '' : jsonEncode(cuerpo),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

PreciosImpl _conRed(_Red red) {
  final r = PreciosImpl();
  // El interceptor de sesion lee el token del almacenamiento seguro, que en
  // una prueba no existe: aqui solo se prueba la lectura de la respuesta.
  r.dio.interceptors.clear();
  r.dio.httpClientAdapter = red;
  return r;
}

final _ajuste = AjusteRangoEntity(
  idGrpFamiliaSap: BigInt.from(26),
  idTipo: BigInt.two,
  min: 65.01,
  max: 240,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // La fuente real: la de reemplazo de flutter test ensancha el texto y marca
  // desbordes que la app no tiene.
  setUpAll(() async {
    dotenv.testLoad(
      fileInput:
          'BASE_URL_DEV=http://127.0.0.1:1\nBASE_URL_PROD=http://127.0.0.1:1',
    );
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

  group('Modelo', () {
    test('AjusteRangoModel manda ids como numero y los dos limites', () {
      final json = AjusteRangoModel.fromEntity(_ajuste).toJson();
      expect(json, {
        'idGrpFamiliaSap': 26,
        'idTipo': 2,
        'min': 65.01,
        'max': 240.0,
      });
      expect(AjusteRangoModel.fromJson(json).toEntity(), _ajuste);
    });

    test('AjusteRangoImpactoModel lee numeros, cadenas y nulos', () {
      final i =
          AjusteRangoImpactoModel.fromJson({
            'idGrpFamiliaSap': '26',
            'idTipo': 2,
            'grpFam': ' Adhesivo Brillo ',
            'tipo': 'MEDIANO',
            'minActual': 50,
            'maxActual': '240,00',
            'minNuevo': 65.01,
            'maxNuevo': 240,
            'familias': 12,
            'familiasActivas': null,
            'articulos': '340',
            'articulosFuera': 5,
            'solapesAntes': 2,
            'solapesDespues': 3,
          }).toEntity();
      expect(i.idGrpFamiliaSap, BigInt.from(26));
      expect(i.grpFam, 'Adhesivo Brillo');
      expect(i.maxActual, 240);
      expect(i.familiasActivas, 0);
      expect(i.articulos, 340);
      expect(i.empeora, isTrue);
    });

    test('dos consultas con los mismos ajustes son la misma clave', () {
      expect(
        ConsultaAjustesRango([_ajuste]),
        ConsultaAjustesRango([
          AjusteRangoEntity(
            idGrpFamiliaSap: BigInt.from(26),
            idTipo: BigInt.two,
            min: 65.01,
            max: 240,
          ),
        ]),
      );
    });
  });

  group('Repositorio real con HTTP simulado', () {
    test('impacto: manda {ajustes:[...]} y lee la lista', () async {
      final red = _Red(200, {
        'message': 'ok',
        'status': 200,
        'data': [
          {
            'idGrpFamiliaSap': 26,
            'idTipo': 2,
            'grpFam': 'Adhesivo Brillo',
            'tipo': 'MEDIANO',
            'minActual': 50,
            'maxActual': 240,
            'minNuevo': 65.01,
            'maxNuevo': 240,
            'familias': 3,
            'familiasActivas': 2,
            'articulos': 20,
            'articulosFuera': 4,
            'solapesAntes': 1,
            'solapesDespues': 0,
          },
        ],
      });
      final r = await _conRed(red).obtenerImpactoAjusteRangos([_ajuste]);
      expect(red.ultimaRuta, endsWith('/grupo-fam-tipo-rango/impacto-ajuste'));
      expect(red.ultimoCuerpo, {
        'ajustes': [
          {'idGrpFamiliaSap': 26, 'idTipo': 2, 'min': 65.01, 'max': 240.0},
        ],
      });
      expect(r.single.articulosFuera, 4);
      expect(r.single.solapesDespues, 0);
    });

    test('ajustar: devuelve la cantidad de pares ajustados', () async {
      final red = _Red(200, {'message': 'ok', 'status': 200, 'data': 3});
      expect(await _conRed(red).ajustarRangosGramaje([_ajuste]), 3);
      expect(red.ultimaRuta, endsWith('/grupo-fam-tipo-rango/ajustar-rangos'));
    });

    test('un 400 llega con el mensaje del backend', () async {
      final red = _Red(400, {
        'message': 'No empeora: el grupo queda peor',
        'status': 400,
      });
      await expectLater(
        _conRed(red).ajustarRangosGramaje([_ajuste]),
        throwsA(
          predicate((e) => '$e'.contains('No empeora: el grupo queda peor')),
        ),
      );
    });

    test('un 404 avisa que el servidor todavia no tiene la funcion', () async {
      final red = _Red(404, {'message': 'Not Found', 'status': 404});
      await expectLater(
        _conRed(red).obtenerImpactoAjusteRangos([_ajuste]),
        throwsA(
          predicate((e) => '$e'.contains('todavía no tiene la corrección')),
        ),
      );
    });

    test('un 500 no se disfraza de error de red', () async {
      final red = _Red(500, {'message': '', 'status': 500});
      await expectLater(
        _conRed(red).ajustarRangosGramaje([_ajuste]),
        throwsA(predicate((e) => '$e'.contains('error en el servidor'))),
      );
    });
  });

  for (final ancho in const <double>[360, 800, 1400]) {
    final tarjetas = ancho < 600;

    group('Corregir rangos a $ancho px', () {
      prueba('avisa cuantos grupos se pisan y marca Revisar', (tester) async {
        await _montar(tester, ancho, _RepoFalso());
        _sinErrores(tester, 'montaje');

        expect(
          find.text('4 grupos tienen rangos que se pisan'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(FilledButton, 'Corregir en lote'),
          findsOneWidget,
        );
        // Primera pagina: Brillo, Mate y Bond (y Couche, que no se marca, en la
        // tabla de escritorio). 6 filas por pagina en tarjetas, 10 en tabla.
        expect(find.text('Revisar'), findsNWidgets(tarjetas ? 6 : 8));
      });

      prueba('sin solapes no se muestra ningun aviso', (tester) async {
        final repo =
            _RepoFalso()..pares.removeWhere((k, _) => k.$1 != 8 && k.$1 != 12);
        await _montar(tester, ancho, repo);
        _sinErrores(tester, 'montaje');
        expect(find.textContaining('rangos que se pisan'), findsNothing);
        expect(find.text('Revisar'), findsNothing);
        expect(find.text('Corregir en lote'), findsNothing);
      });

      prueba('uno por uno: viene con la sugerencia y aplica', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        await _abrirUno(tester, tarjetas);
        _sinErrores(tester, 'dialogo abierto');

        expect(find.text('Corregir: Adhesivo Brillo'), findsOneWidget);
        // Los tres tipos del grupo, con Desde y Hasta cada uno.
        expect(_camposDelDialogo, findsNWidgets(6));
        // El mediano pasa de 50-240 a 65,01-240; los demas siguen igual.
        expect(_deDialogo(find.text('65,01')), findsOneWidget);
        expect(_deDialogo(find.text('240')), findsWidgets);
        // El impacto de lo que cambia: antes -> despues.
        expect(_pisan(tester, '26-2'), '1>0');
        expect(_deDialogo(find.textContaining('4 de 20')), findsOneWidget);
        expect(_boton(tester, 'Aplicar').onPressed, isNotNull);

        await _tocar(
          tester,
          _deDialogo(find.widgetWithText(FilledButton, 'Aplicar')),
        );
        _sinErrores(tester, 'aplicado');

        expect(repo.aplicados, hasLength(1));
        expect(repo.aplicados.single.single, _ajuste);
        expect(find.text('Corregir: Adhesivo Brillo'), findsNothing);
        expect(find.text('Se corrigió 1 rango en 1 grupo.'), findsOneWidget);
        // Se recargo el catalogo: ese grupo ya no se pisa.
        expect(
          find.text('3 grupos tienen rangos que se pisan'),
          findsOneWidget,
        );
      });

      prueba('aplicar recarga lo que usa la ficha de familia', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        // Lo que lee la ficha de familia: se mantiene vivo como si estuviera abierta.
        final c = ProviderScope.containerOf(
          tester.element(find.byType(ParametrosPreciosScreen)),
        );
        final subs = [
          c.listen(rangosGramajeComboProvider, (_, __) {}),
          c.listen(
            parametrosPorGrupoFamiliaProvider(BigInt.from(26)),
            (_, __) {},
          ),
        ];
        addTearDown(() {
          for (final s in subs) {
            s.close();
          }
        });
        await tester.pump();
        expect(repo.lecturasCombo, 1);
        expect(repo.lecturasPorGrupo, 1);

        await _abrirUno(tester, tarjetas);
        await _tocar(
          tester,
          _deDialogo(find.widgetWithText(FilledButton, 'Aplicar')),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(repo.lecturasCombo, 2, reason: 'la lista de rangos se recarga');
        expect(
          repo.lecturasPorGrupo,
          2,
          reason: 'el catalogo del grupo tambien',
        );
        final rangos = c.read(rangosGramajeComboProvider).valueOrNull!;
        expect(rangos.any((r) => r.min == 65.01 && r.max == 240), isTrue);
      });

      prueba('uno por uno: valida antes de dejar aplicar', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        await _abrirUno(tester, tarjetas);

        // Desde del mediano con tres decimales.
        await tester.enterText(_camposDelDialogo.at(2), '65,015');
        await tester.pump();
        expect(_deDialogo(find.text('Máx. 2 decimales')), findsOneWidget);
        expect(_boton(tester, 'Aplicar').onPressed, isNull);

        // Desde mayor que Hasta.
        await tester.enterText(_camposDelDialogo.at(2), '300');
        await tester.pump();
        expect(_deDialogo(find.text('Menor que Desde')), findsOneWidget);
        expect(_boton(tester, 'Aplicar').onPressed, isNull);

        // Vacio.
        await tester.enterText(_camposDelDialogo.at(2), '');
        await tester.pump();
        expect(_deDialogo(find.text('Obligatorio')), findsOneWidget);
        expect(_boton(tester, 'Aplicar').onPressed, isNull);
        _sinErrores(tester, 'con errores de validacion');

        // Punto o coma valen igual.
        await tester.enterText(_camposDelDialogo.at(2), '70.5');
        await _esperarImpacto(tester);
        expect(_boton(tester, 'Aplicar').onPressed, isNotNull);
        expect(repo.consultas.last.single.min, 70.5);
      });

      prueba('uno por uno: el impacto espera a que se deje de escribir', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        await _abrirUno(tester, tarjetas);
        expect(repo.consultas, hasLength(1), reason: 'la sugerencia inicial');

        await tester.enterText(_camposDelDialogo.at(2), '7');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(_camposDelDialogo.at(2), '70');
        await tester.pump(const Duration(milliseconds: 100));
        expect(repo.consultas, hasLength(1), reason: 'todavia escribiendo');
        // Mientras espera no se puede aplicar con cifras viejas.
        expect(_boton(tester, 'Aplicar').onPressed, isNull);

        await _esperarImpacto(tester);
        expect(repo.consultas, hasLength(2), reason: 'una sola llamada');
        expect(repo.consultas.last.single.min, 70);
        expect(_boton(tester, 'Aplicar').onPressed, isNotNull);
        _sinErrores(tester, 'tras la espera');
      });

      prueba('uno por uno: no deja aplicar si empeora los solapes', (
        tester,
      ) async {
        final repo = _RepoFalso()..forzarEmpeora = true;
        await _montar(tester, ancho, repo);
        await _abrirUno(tester, tarjetas);
        _sinErrores(tester, 'dialogo abierto');

        expect(_pisan(tester, '26-2'), '1>2');
        expect(
          _deDialogo(find.textContaining('más rangos que se pisan que hoy')),
          findsOneWidget,
        );
        expect(_boton(tester, 'Aplicar').onPressed, isNull);
        expect(repo.aplicados, isEmpty);
      });

      prueba(
        'uno por uno: si el servidor no tiene el endpoint avisa y no rompe',
        (tester) async {
          final repo = _RepoFalso()..impactoFalla = _msg404;
          await _montar(tester, ancho, repo);
          await _abrirUno(tester, tarjetas);
          _sinErrores(tester, 'dialogo abierto sin endpoint');

          expect(
            _deDialogo(find.textContaining('todavía no tiene la corrección')),
            findsOneWidget,
          );
          expect(_deDialogo(find.text('Reintentar')), findsOneWidget);
          expect(_boton(tester, 'Aplicar').onPressed, isNull);

          // La pantalla de atras sigue entera.
          await _tocar(tester, _deDialogo(find.text('Cancelar')));
          expect(find.text('Parámetros de gramaje'), findsOneWidget);
          expect(
            find.text('4 grupos tienen rangos que se pisan'),
            findsOneWidget,
          );
          _sinErrores(tester, 'tras cerrar');
        },
      );

      prueba('uno por uno: el 400 de ajustar se ve y no cierra el dialogo', (
        tester,
      ) async {
        final repo =
            _RepoFalso()
              ..rechazoAjuste =
                  'No empeora: el grupo Adhesivo Brillo quedaria con 2 pares que se pisan.';
        await _montar(tester, ancho, repo);
        await _abrirUno(tester, tarjetas);

        await _tocar(
          tester,
          _deDialogo(find.widgetWithText(FilledButton, 'Aplicar')),
        );
        _sinErrores(tester, 'rechazado');

        expect(
          _deDialogo(
            find.textContaining('No empeora: el grupo Adhesivo Brillo'),
          ),
          findsOneWidget,
        );
        expect(find.text('Corregir: Adhesivo Brillo'), findsOneWidget);
        expect(_boton(tester, 'Aplicar').onPressed, isNotNull);
      });

      prueba('uno por uno: un grupo sin sugerencia se corrige a mano', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        // Bond: el mediano (50-70) esta dentro del liviano (40-100).
        if (tarjetas) {
          // En el telefono la primera pagina (6 filas) son los dos adhesivos.
          await _tocar(tester, find.byTooltip('Siguiente'));
          await _tocar(tester, find.byTooltip('Acciones').first);
          await _tocar(tester, find.text('Corregir rangos'));
        } else {
          // Bond es el tercer grupo: despues de las 6 filas de los adhesivos.
          await _tocar(
            tester,
            find.byTooltip('Corregir rangos del grupo').at(6),
          );
        }
        _sinErrores(tester, 'dialogo abierto');

        expect(find.text('Corregir: Bond'), findsOneWidget);
        expect(
          _deDialogo(find.textContaining('no tiene corrección automática')),
          findsOneWidget,
        );
        expect(_boton(tester, 'Aplicar').onPressed, isNull);
        expect(
          _deDialogo(
            find.textContaining('Cambie el rango de al menos un tipo'),
          ),
          findsOneWidget,
        );

        // Se corrige a mano: el mediano pasa a 101-200.
        await tester.enterText(_camposDelDialogo.at(2), '101');
        await tester.pump();
        await tester.enterText(_camposDelDialogo.at(3), '200');
        await _esperarImpacto(tester);
        expect(_boton(tester, 'Aplicar').onPressed, isNotNull);
        await _tocar(
          tester,
          _deDialogo(find.widgetWithText(FilledButton, 'Aplicar')),
        );
        expect(repo.aplicados.single.single.min, 101);
        expect(repo.aplicados.single.single.max, 200);
      });

      prueba('lote: marca los que tienen sugerencia y aplica solo los marcados', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        await _abrirLote(tester);
        _sinErrores(tester, 'lote abierto');

        expect(_deDialogo(find.text('Aplicar 3 correcciones')), findsOneWidget);
        // Cuatro grupos, tres marcados: Bond no tiene sugerencia.
        final casillas =
            tester
                .widgetList<Checkbox>(_deDialogo(find.byType(Checkbox)))
                .toList();
        expect(casillas.map((c) => c.value), [true, true, false, true]);
        expect(
          casillas[2].onChanged,
          isNull,
          reason: 'Bond no se puede marcar',
        );
        expect(
          _deDialogo(find.textContaining('Sin sugerencia automática')),
          findsOneWidget,
        );
        // Rango actual y el contexto de los demas tipos del grupo.
        expect(
          _deDialogo(
            find.textContaining('Hoy: LIVIANO 35 a 65 g · MEDIANO 50 a 240 g'),
          ),
          findsWidgets,
        );
        // Una sola llamada de impacto con los tres ajustes.
        expect(repo.consultas, hasLength(1));
        expect(repo.consultas.single, hasLength(3));
        // Resumen: 3 grupos, 9 familias, 12 articulos fuera.
        expect(_deDialogo(find.text('9')), findsOneWidget);
        expect(_deDialogo(find.text('12')), findsOneWidget);
        expect(_todosLosPisan, findsNWidgets(3));
        for (final clave in ['26-2', '27-2', '13-2']) {
          expect(_pisan(tester, clave), '1>0');
        }

        // Se desmarca Adhesivo Mate: queda en dos y se vuelve a pedir el impacto.
        await _tocar(tester, _deDialogo(find.byType(Checkbox)).at(1));
        await _esperarImpacto(tester);
        expect(_deDialogo(find.text('Aplicar 2 correcciones')), findsOneWidget);
        expect(repo.consultas, hasLength(2));
        expect(repo.consultas.last, hasLength(2));

        await _tocar(
          tester,
          _deDialogo(
            find.widgetWithText(FilledButton, 'Aplicar 2 correcciones'),
          ),
        );
        _sinErrores(tester, 'lote aplicado');

        expect(repo.aplicados.single.map((a) => a.idGrpFamiliaSap.toInt()), [
          26,
          13,
        ]);
        expect(
          find.text('Se corrigieron 2 rangos en 2 grupos.'),
          findsOneWidget,
        );
        // Quedan Mate y Bond.
        expect(
          find.text('2 grupos tienen rangos que se pisan'),
          findsOneWidget,
        );
      });

      prueba('lote: sin nada marcado no deja aplicar', (tester) async {
        final repo = _RepoFalso();
        await _montar(tester, ancho, repo);
        await _abrirLote(tester);

        await _tocar(tester, _deDialogo(find.text('Desmarcar todos')));
        await _esperarImpacto(tester);
        expect(_deDialogo(find.text('Aplicar correcciones')), findsOneWidget);
        expect(_boton(tester, 'Aplicar correcciones').onPressed, isNull);
        expect(
          _deDialogo(find.textContaining('marque al menos un grupo')),
          findsOneWidget,
        );
        expect(repo.aplicados, isEmpty);
        _sinErrores(tester, 'lote vacio');
      });

      prueba(
        'lote: un valor invalido de un grupo marcado bloquea; desmarcarlo lo libera',
        (tester) async {
          await _montar(tester, ancho, _RepoFalso());
          await _abrirLote(tester);

          // Desde del primer grupo con un valor que no es numero valido.
          await tester.enterText(_camposDelDialogo.at(0), '1,234');
          await tester.pump();
          expect(_boton(tester, 'Aplicar 3 correcciones').onPressed, isNull);

          await _tocar(tester, _deDialogo(find.byType(Checkbox)).first);
          await _esperarImpacto(tester);
          expect(_boton(tester, 'Aplicar 2 correcciones').onPressed, isNotNull);
          _sinErrores(tester, 'lote con un grupo desmarcado');
        },
      );
    });
  }

  // Capturas en el tema REAL de la app, claro y oscuro. No son pruebas de
  // aceptacion: dejan PNG para mirar la disposicion de cada ancho. La carpeta
  // es la de la guia de migracion; si no existe (otra maquina) no se escribe.
  const salida = 'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas';

  Future<void> capturar(
    WidgetTester tester,
    String nombre, {
    required double ancho,
    required double alto,
    required Future<void> Function(WidgetTester tester) preparar,
    bool oscuro = false,
  }) async {
    tester.view.physicalSize = Size(ancho, alto);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final clave = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: clave,
        child: _app(
          const ParametrosPreciosScreen(),
          _RepoFalso(),
          tema: AppTheme(isDarkMode: oscuro).getTheme(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await preparar(tester);
    await tester.runAsync(() async {
      final limite =
          clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final imagen = await limite.toImage(pixelRatio: 1);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      final destino = Directory(salida);
      if (!destino.existsSync()) return;
      File('$salida/$nombre.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    tester.takeException(); // las capturas no juzgan: eso lo hacen las pruebas
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  group('Captura', () {
    for (final (ancho, alto) in const [
      (360.0, 780.0),
      (800.0, 900.0),
      (1400.0, 900.0),
    ]) {
      final w = ancho.toInt();
      final tarjetas = ancho < 600;

      testWidgets('corregir_rangos_$w (lote)', (tester) async {
        await capturar(
          tester,
          'corregir_rangos_$w',
          ancho: ancho,
          alto: alto,
          preparar: (t) async {
            await _abrirLote(t);
            await _esperarImpacto(t);
          },
        );
      });

      testWidgets('corregir_rangos_uno_$w', (tester) async {
        await capturar(
          tester,
          'corregir_rangos_uno_$w',
          ancho: ancho,
          alto: alto,
          preparar: (t) async {
            await _abrirUno(t, tarjetas);
            await _esperarImpacto(t);
          },
        );
      });

      testWidgets('corregir_rangos_seccion_$w', (tester) async {
        await capturar(
          tester,
          'corregir_rangos_seccion_$w',
          ancho: ancho,
          alto: alto,
          preparar: (t) async {},
        );
      });
    }

    testWidgets('corregir_rangos_1400_oscuro (lote)', (tester) async {
      await capturar(
        tester,
        'corregir_rangos_1400_oscuro',
        ancho: 1400,
        alto: 900,
        oscuro: true,
        preparar: (t) async {
          await _abrirLote(t);
          await _esperarImpacto(t);
        },
      );
    });
  });
}
