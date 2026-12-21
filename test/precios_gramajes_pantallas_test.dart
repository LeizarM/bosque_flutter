import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/grupo_familia_sap_model.dart';
import 'package:bosque_flutter/data/models/rango_gramaje_model.dart';
import 'package:bosque_flutter/data/models/tipo_producto_model.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/grupo_fam_tipo_rango_gram_entity.dart';
import 'package:bosque_flutter/domain/entities/grupo_familia_sap_entity.dart';
import 'package:bosque_flutter/domain/entities/rango_gramaje_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/screens/precios/parametros_precios_screen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_paso_familias.dart';
import 'package:bosque_flutter/presentation/widgets/precios/dialogo_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/familia_vista.dart';

/// Pantallas de gramaje y tipo: el panel Alcance del paso de familias, la
/// pantalla de Parametros y la ficha de familia con grupo -> tipo -> rango. El
/// tipo de un articulo es el de su familia. Se monta cada una en ancho de
/// telefono y de escritorio y falla ante cualquier excepcion de Flutter
/// (desbordes incluidos).

ArticuloPrecioEntity _art(String cod, int familia, double g) =>
    ArticuloPrecioEntity(
      codArticulo: cod,
      codigoFamilia: familia,
      datoArt: 'Articulo $cod',
      datoArtExt: '',
      stock: 0,
      utm: 0,
      unidadMedida: '',
      gramajeSap: g,
      audUsuario: BigInt.zero,
      audFecha: null,
    );

const _liviano = (1, 'LIVIANO');
const _medianoA = (5, 'MEDIANO A');
const _medianoB = (6, 'MEDIANO B');
const _pesado = (3, 'PESADO');

final _idCouche = BigInt.from(8);

final _grupos = [
  for (final g in [(8, 'Couche'), (10, 'Papel Bond Blanco'), (11, 'Adhesivos')])
    GrupoFamiliaSapModel.fromJson({
      'idGrpFamiliaSap': g.$1,
      'grpFam': g.$2,
      'alias': g.$2.toUpperCase(),
      'codGrpFamSap': '${g.$1}',
      'codGrpFamSapEpp': '${g.$1}',
      'codGrpFamSapProdPap': '${g.$1}',
    }).toEntity(),
];

final _tipos = [
  for (final t in [_liviano, (2, 'MEDIANO'), _pesado, _medianoA, _medianoB])
    TipoProductoModel.fromJson({
      'idTipo': t.$1,
      'tipo': t.$2,
      'estado': 1,
    }).toEntity(),
];

final _rangos = [
  for (final r in [
    (1, 57.0, 90.0),
    (2, 113.0, 157.0),
    (3, 170.0, 210.0),
    (4, 250.0, 350.0),
  ])
    RangoGramajeModel.fromJson({
      'idRangoGram': r.$1,
      'min': r.$2,
      'max': r.$3,
    }).toEntity(),
];

// Catalogo de Couche: un rango por tipo. Adhesivos no tiene.
final _catalogoCouche = [
  GrupoFamTipoRangoGramEntity(
    idGrpFamiliaSap: 8,
    idTipo: 1,
    idRangoGram: 1,
    audUsuario: BigInt.zero,
  ),
  GrupoFamTipoRangoGramEntity(
    idGrpFamiliaSap: 8,
    idTipo: 5,
    idRangoGram: 2,
    audUsuario: BigInt.zero,
  ),
  GrupoFamTipoRangoGramEntity(
    idGrpFamiliaSap: 8,
    idTipo: 6,
    idRangoGram: 3,
    audUsuario: BigInt.zero,
  ),
  GrupoFamTipoRangoGramEntity(
    idGrpFamiliaSap: 8,
    idTipo: 3,
    idRangoGram: 4,
    audUsuario: BigInt.zero,
  ),
];

Map<String, dynamic> _familia(
  int codigo,
  String grupo,
  String proveedor, {
  String tipo = 'MEDIANO A',
}) => {
  'codigoFamilia': codigo,
  'proveedorSap': proveedor,
  'grpFamilia': grupo,
  'presentacion': 'Resma',
  'tipo': tipo,
  'rangoGramaje': '[ 113.00 - 157.00 ]',
  'gramaje': '',
  'formato': '',
  'color': 'Blanco',
  'estado': 1,
  'costoTM': 1000.0,
  'idPropuestaAprobada': 0,
};

// Couche: (articulos en 128 g, articulos en 90 g) por familia. Con el rango
// 115-150 entran 11 familias y 88 articulos, 8 de ellas a medias.
const _cantidades = {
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
  8310: (0, 12),
};

final _familias = [
  for (final c in _cantidades.keys)
    _familia(c, 'Couche', switch (c) {
      8300 => 'SUZANO',
      8301 => 'SUZANO 2',
      _ => 'Asia Pulp',
    }),
  _familia(9001, 'Adhesivos', 'Henkel', tipo: 'PESADO'),
];

final _articulos = [
  for (final e in _cantidades.entries) ...[
    for (var i = 0; i < e.value.$1; i++) _art('${e.key}-a$i', e.key, 128),
    for (var i = 0; i < e.value.$2; i++) _art('${e.key}-b$i', e.key, 90),
  ],
  _art('9001-a', 9001, 31),
  _art('9001-b', 9001, 40),
];

/// Doble del repositorio: las lecturas devuelven los datos de arriba y lo que
/// no se declara cae en noSuchMethod con un id.
class _RepoFalso implements PreciosRepository {
  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  @override
  Future<List<Map<String, dynamic>>> obtenerFamilias({
    int? codigoFamilia,
    BigInt? idGrpFamiliaSap,
    BigInt? idProveedorSap,
    BigInt? idPresentacion,
    BigInt? idTipo,
    BigInt? idRangoGram,
    String? formato,
    String? gramaje,
    BigInt? idColor,
    int? estado,
  }) async => _familias;

  @override
  Future<List<ArticuloPrecioEntity>> obtenerArticulosPorFamilias(
    List<int> codigosFamilia,
  ) async => [
    for (final a in _articulos)
      if (codigosFamilia.contains(a.codigoFamilia)) a,
  ];

  // Parametros
  @override
  Future<List<GrupoFamiliaSapEntity>> obtenerGruposFamiliaSap() async =>
      _grupos;
  @override
  Future<List<TipoProductoEntity>> obtenerTipos({BigInt? idTipo}) async =>
      _tipos;
  @override
  Future<List<TipoProductoEntity>> obtenerTiposActivos() async => _tipos;
  @override
  Future<List<RangoGramajeEntity>> obtenerRangosGramaje() async => _rangos;
  @override
  Future<List<RangoGramajeEntity>> obtenerRangosGramajeParaCombo() async =>
      _rangos;
  @override
  Future<List<GrupoFamTipoRangoGramEntity>> obtenerParametrosGramaje() async =>
      _catalogoCouche;
  @override
  Future<List<GrupoFamTipoRangoGramEntity>> obtenerParametrosPorGrupoFamilia(
    BigInt idGrpFamiliaSap,
  ) async => idGrpFamiliaSap == _idCouche ? _catalogoCouche : const [];
}

Widget _app(Widget pantalla, _RepoFalso repo) => ProviderScope(
  overrides: [preciosRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(
    theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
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
  Widget pantalla,
  double ancho,
  _RepoFalso repo, {
  double alto = 900,
  bool ocultarAvisoListTile = true,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // El ExpansionTile de FiltrosPropuesta (telefono) cuelga de un Container con
  // color y Flutter lo avisa en debug; no es de esta pantalla ni rompe nada.
  final previo = FlutterError.onError;
  FlutterError.onError = (d) {
    if (ocultarAvisoListTile &&
        ancho < 600 &&
        d.exceptionAsString().contains('ListTile background color')) {
      return;
    }
    previo?.call(d);
  };
  addTearDown(() => FlutterError.onError = previo);
  await tester.pumpWidget(_app(pantalla, repo));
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

Finder _contador(String texto) => find.textContaining(texto);

/// testWidgets que al terminar desmonta y deja correr los 5 s del aviso: sin eso
/// el temporizador del toast queda pendiente y la prueba falla.
void prueba(String nombre, Future<void> Function(WidgetTester) cuerpo) =>
    testWidgets(nombre, (tester) async {
      await cuerpo(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // La fuente real: la de reemplazo de flutter test ensancha el texto y marca
  // desbordes que la app no tiene.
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

  // Panel Alcance del paso de familias

  for (final ancho in const <double>[360, 1280]) {
    final chico = ancho < 600;

    group('Alcance a $ancho px', () {
      prueba('sin filtros cuenta todo y no desborda', (tester) async {
        await _montar(
          tester,
          ArmadoPasoFamilias(aire: Aire.de(ancho)),
          ancho,
          _RepoFalso(),
          alto: 900,
        );
        _sinErrores(tester, 'montaje');
        // La barra: buscador y filtros en una sola superficie.
        expect(
          find.text('Grupo de familia SAP'),
          chico ? findsNothing : findsOneWidget,
        );
        expect(
          find.text(chico ? 'Filtros' : 'Limpiar'),
          chico ? findsOneWidget : findsNothing,
        );
        final totalArticulos = _articulos.length;
        expect(
          _contador('13 familias'),
          findsOneWidget,
          reason: 'las 12 de Couche y la de Adhesivos',
        );
        expect(_contador('$totalArticulos artículos'), findsOneWidget);
        expect(find.textContaining('parcial'), findsNothing);
      });

      prueba(
        'gramaje entre 115 y 150: 11 familias, 88 articulos, 8 parciales',
        (tester) async {
          await _montar(
            tester,
            ArmadoPasoFamilias(aire: Aire.de(ancho)),
            ancho,
            _RepoFalso(),
          );
          if (chico) await _tocar(tester, find.text('Filtros'));
          _sinErrores(tester, 'filtros abiertos');

          await tester.enterText(
            find.widgetWithText(TextField, chico ? 'Gramaje desde' : 'Desde'),
            '115',
          );
          await tester.enterText(
            find.widgetWithText(TextField, chico ? 'hasta' : 'Hasta'),
            '150',
          );
          await tester.pump();
          if (chico) {
            await _tocar(tester, find.text('Aplicar'));
          } else {
            await tester.pump(const Duration(milliseconds: 300));
          }
          _sinErrores(tester, 'rango puesto');

          expect(_contador('11 familias'), findsOneWidget);
          expect(_contador('88 artículos'), findsOneWidget);
          expect(find.text('8 parciales'), findsOneWidget);
          expect(
            find.textContaining('familias quedan a medias'),
            findsOneWidget,
          );
          // La fila de la 8300 dice cuantos de sus 33 articulos entran.
          expect(find.text('Parcial 20/33'), findsOneWidget);
          // Solo las completas: quedan 3 familias enteras, 13 articulos.
          if (chico) await _tocar(tester, find.textContaining('Filtros'));
          await _tocar(
            tester,
            find.text(
              chico
                  ? 'Solo familias completas dentro del alcance'
                  : 'Solo familias completas',
            ),
          );
          if (chico) await _tocar(tester, find.text('Aplicar'));
          _sinErrores(tester, 'solo completas');
          expect(_contador('3 familias'), findsOneWidget);
          expect(_contador('13 artículos'), findsOneWidget);
          expect(find.textContaining('parcial'), findsNothing);
        },
      );

      prueba('proveedor: SUZANO y SUZANO 2 son distintos', (tester) async {
        await _montar(
          tester,
          ArmadoPasoFamilias(aire: Aire.de(ancho)),
          ancho,
          _RepoFalso(),
        );
        if (chico) await _tocar(tester, find.text('Filtros'));
        await _tocar(tester, find.text('Marca o proveedor'));
        _sinErrores(tester, 'cuadro de proveedores');
        // SUZANO es solo el nombre completo: SUZANO 2 queda en la lista aparte.
        await _tocar(tester, find.widgetWithText(CheckboxListTile, 'SUZANO'));
        await _tocar(tester, find.text('Aplicar').last);
        if (chico) await _tocar(tester, find.text('Aplicar'));
        _sinErrores(tester, 'proveedor aplicado');

        // Solo la 8300 (SUZANO): 33 articulos.
        expect(_contador('1 familia · 33 artículos'), findsOneWidget);
      });
    });
  }

  prueba('Alcance en escritorio: el tipo es el de la familia', (tester) async {
    await _montar(
      tester,
      ArmadoPasoFamilias(aire: Aire.de(1280)),
      1280,
      _RepoFalso(),
    );
    await _tocar(tester, find.text('Tipo'));
    await _tocar(tester, find.text('MEDIANO A').last);
    _sinErrores(tester, 'tipo elegido');
    // Las 12 familias de Couche son MEDIANO A con todos sus articulos (los de
    // 90 g tambien): ninguna queda a medias.
    expect(_contador('12 familias'), findsOneWidget);
    expect(_contador('${_articulos.length - 2} artículos'), findsOneWidget);
    expect(find.textContaining('parcial'), findsNothing);
  });

  // Capturas de Parametros de precios (no son pruebas): CAPTURA=1
  //   flutter test test/precios_gramajes_pantallas_test.dart --plain-name "Captura"
  for (final (ancho, alto) in const [
    (360.0, 2600.0),
    (800.0, 2200.0),
    (1400.0, 1900.0),
  ]) {
    testWidgets(
      'Captura parametros ${ancho.toInt()}',
      skip: Platform.environment['CAPTURA'] == null,
      (tester) async {
        await _montar(
          tester,
          const ParametrosPreciosScreen(),
          ancho,
          _RepoFalso(),
          alto: alto,
        );
        RenderObject? o = tester.renderObject(find.byType(Scaffold).first);
        while (o != null && o is! RenderRepaintBoundary) {
          o = o.parent;
        }
        await tester.runAsync(() async {
          final imagen = await (o! as RenderRepaintBoundary).toImage();
          final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
          File(
              'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas/parametros_gramajes_${ancho.toInt()}.png',
            )
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
        _sinErrores(tester, 'captura');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      },
    );
  }

  // Parametros de precios: sin la tarjeta de tipo por gramaje

  for (final ancho in const <double>[360, 800, 1400]) {
    prueba(
      'Parametros a $ancho px: impuestos, gramaje y ancla, sin gramajes por tipo',
      (tester) async {
        await _montar(
          tester,
          const ParametrosPreciosScreen(),
          ancho,
          _RepoFalso(),
          alto: 1400,
        );
        _sinErrores(tester, 'montaje');
        expect(find.text('Impuestos'), findsOneWidget);
        expect(find.text('Parámetros de gramaje'), findsOneWidget);
        expect(find.text('Tipo de cambio ancla'), findsOneWidget);
        expect(find.text('Gramajes por tipo'), findsNothing);
      },
    );
  }

  // Ficha de familia: grupo -> tipo -> rango

  for (final ancho in const <double>[360, 1000]) {
    group('Ficha de familia a $ancho px', () {
      Future<void> abrir(WidgetTester tester, Map<String, dynamic> fila) async {
        await _montar(
          tester,
          Builder(
            builder:
                (context) => Center(
                  child: ElevatedButton(
                    onPressed:
                        () => showDialog<void>(
                          context: context,
                          builder:
                              (_) => Dialog(
                                insetPadding: const EdgeInsets.all(8),
                                child: DialogoFamilia(
                                  editar: FamiliaVista.deMapa(fila),
                                  mostrarAsa: false,
                                ),
                              ),
                        ),
                    child: const Text('abrir'),
                  ),
                ),
          ),
          ancho,
          _RepoFalso(),
          alto: 1000,
        );
        await _tocar(tester, find.text('abrir'));
        await tester.pump(const Duration(seconds: 1));
      }

      prueba(
        'con catalogo: el rango es de solo lectura y avisa los gramajes fuera',
        (tester) async {
          await abrir(tester, _familia(8300, 'Couche', 'SUZANO'));
          _sinErrores(tester, 'ficha con catalogo');

          // Tipo MEDIANO A -> rango 113 a 157 g, sin combo propio.
          expect(find.text('Rango de gramaje'), findsOneWidget);
          expect(find.textContaining('113'), findsWidgets);
          expect(
            find.text('Lo define el catálogo del grupo para ese tipo'),
            findsOneWidget,
          );
          expect(find.text('Los tipos del catálogo del grupo'), findsOneWidget);
          // Sus 13 articulos de 90 g quedan fuera del rango.
          expect(
            find.textContaining(
              '13 artículos de esta familia tienen un gramaje fuera del rango: 90 g',
            ),
            findsOneWidget,
          );
        },
      );

      prueba('sin catalogo: se avisa y los combos quedan como antes', (
        tester,
      ) async {
        await abrir(
          tester,
          _familia(9001, 'Adhesivos', 'Henkel', tipo: 'PESADO'),
        );
        _sinErrores(tester, 'ficha sin catalogo');
        expect(
          find.textContaining('no tiene catálogo de tipos y rangos'),
          findsOneWidget,
        );
        expect(find.text('Rango de gramaje *'), findsOneWidget);
      });
    });
  }

  // Regresion: en el telefono el buscador de "Parametros de gramaje" va dentro
  // de un ExpansionTile; abrirlo y escribir mostraba "Algo salio mal".
  // No se oculta el aviso de ListTile para que esta prueba lo vea.
  prueba(
    'Buscador de Parametros de gramaje en movil: abrir y escribir sin errores',
    (tester) async {
      await _montar(
        tester,
        const ParametrosPreciosScreen(),
        360,
        _RepoFalso(),
        alto: 1000,
        ocultarAvisoListTile: false,
      );
      expect(tester.takeException(), isNull, reason: 'montaje');
      await _tocar(tester, find.text('Buscar'));
      expect(tester.takeException(), isNull, reason: 'al abrir "Buscar"');
      final campo = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Buscar grupo, tipo o rango',
      );
      expect(campo, findsOneWidget);
      await tester.enterText(campo, 'Bond');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: 'al escribir');
      expect(find.text('Algo salió mal'), findsNothing);
      // Filtra de verdad y el desplegable sigue abierto.
      await tester.enterText(campo, 'zzzz');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.takeException(),
        isNull,
        reason: 'al filtrar sin resultados',
      );
      expect(find.textContaining('0 de'), findsOneWidget);
      expect(campo, findsOneWidget);
    },
  );
}
