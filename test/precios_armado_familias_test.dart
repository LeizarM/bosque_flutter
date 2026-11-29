import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/armado_propuesta_model.dart';
import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_fila_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_familias.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_tabla.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_paso_familias.dart';

/// Paso 2 "Familias" en carga en lote: la escena de la queja del usuario
/// (grupo Couche, marca SUZANO, gramaje desde 90 g; costo 750 puesto a tres
/// familias, una lista y dos bloqueadas por el candado de utilidad).
///
/// Capturas (no son pruebas): CAPTURA_ETAPA=antes|despues
///   flutter test test/precios_armado_familias_test.dart --plain-name "Captura"

const _candado8305 =
    'Candado de utilidad: el gramaje 115 g de la familia 8305 cuesta 778,41 '
    'por tonelada en SAP; con IVA/IT y flete la lista Sucursal 5 Santa Cruz · '
    '1 (Precio 1) no puede bajar de 926,67 y quedaria en 900,00. Suba el costo '
    'o los porcentajes, o desactive el candado de ese gramaje en Parametros de '
    'precios.';
const _candado8306 =
    'Candado de utilidad: el gramaje 120 g de la familia 8306 cuesta 781,20 '
    'por tonelada en SAP; con IVA/IT y flete la lista Sucursal 5 Santa Cruz · '
    '1 (Precio 1) no puede bajar de 928,40 y quedaria en 900,00. Suba el costo '
    'o los porcentajes, o desactive el candado de ese gramaje en Parametros de '
    'precios.';

Map<String, dynamic> _familia(
  int codigo,
  String grupo,
  String proveedor,
  String tipo,
  String rango,
) => {
  'codigoFamilia': codigo,
  'proveedorSap': proveedor,
  'grpFamilia': grupo,
  'presentacion': 'PAQUETE',
  'tipo': tipo,
  'rangoGramaje': rango,
  'gramaje': '',
  'formato': '',
  'color': 'Blanco',
  'estado': 1,
  'costoTM': 900.0,
  'idPropuestaAprobada': 0,
};

final _familias = [
  _familia(8005, 'Couche', 'SUZANO', 'LIVIANO', '[ 55.00 - 105.00 ]'),
  _familia(8305, 'Couche', 'SUZANO', 'MEDIANO', '[ 110.00 - 240.00 ]'),
  _familia(8306, 'Couche', 'SUZANO', 'MEDIANO', '[ 110.00 - 240.00 ]'),
  // Fuera del alcance de la escena: otra marca y otro grupo.
  _familia(8300, 'Couche', 'Asia Pulp', 'MEDIANO', '[ 110.00 - 240.00 ]'),
  _familia(9001, 'Adhesivos', 'Henkel', 'PESADO', '[ 20.00 - 50.00 ]'),
];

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

final _articulos = [
  for (var i = 0; i < 6; i++) _art('8005-$i', 8005, 90),
  for (var i = 0; i < 20; i++) _art('8305-$i', 8305, 115),
  for (var i = 0; i < 5; i++) _art('8306-$i', 8306, 120),
  for (var i = 0; i < 4; i++) _art('8300-$i', 8300, 128),
  for (var i = 0; i < 2; i++) _art('9001-$i', 9001, 31),
];

/// El calculo del servidor para una familia. 8005 sale bien (12 listas, -16,3 %
/// contra lo vigente); 8305 y 8306 las frena el candado de utilidad.
CalculoFamiliaEntity _calculo(int codigo, double costo, {bool extra = false}) {
  final bloqueo = switch (codigo) {
    8305 => _candado8305,
    8306 => _candado8306,
    _ => null,
  };
  final tipo = codigo == 8005 ? 'LIVIANO' : 'MEDIANO';
  final rango = codigo == 8005 ? '[ 55.00 - 105.00 ]' : '[ 110.00 - 240.00 ]';
  final lineas = [
    for (var i = 0; i < 12; i++)
      {
        'idPrecio': 3000 + i,
        'idClasificacion': i + 1,
        'codSucursal': 1 + i ~/ 4,
        'nombreSucursal':
            ['Central', 'Sucursal 5 Santa Cruz', 'Sucursal 6 Cochabamba'][i ~/
                4],
        'nombrePrecio': 'Precio',
        'vpp': 1 + i % 4,
        'listNum': i + 1,
        'porcentaje': 27.0,
        'iva': 15.476,
        'it': 3.57,
        'flete': 0.0,
        'precioActual': 1400.0 + i * 10,
        'precioCalculado': (1400.0 + i * 10) * (1 - 0.163),
        'estado': 'NUEVA',
        'fueraDeOrden': false,
      },
  ];
  return CalculoFamiliaModel.fromJson({
    'idPropuesta': null,
    'codigoFamilia': codigo,
    'grupoFamilia': 'Couche',
    'proveedor': 'SUZANO',
    'impedimento': bloqueo,
    'presentacion': 'PAQUETE',
    'tipo': tipo,
    'rangoGramaje': rango,
    'color': 'Blanco',
    'costo': costo,
    'costoActual': 900.0,
    'costoGuardado': null,
    'enPropuesta': false,
    'lineas': lineas,
    'errores':
        extra && codigo == 8306
            ? [
              'Central: la lista 2 (Precio 2) quedaría en 1.400,00, por debajo de la lista 1.',
              'Sucursal 6 Cochabamba: la lista 6 quedaría por debajo de la lista 5.',
            ]
            : <String>[],
    'lineasNuevas': 12,
    'lineasActualizadas': 0,
    'lineasSinCambio': 0,
    'porcentajesCambiados': 0,
    'listasInactivas': <String>[],
    'guardado': false,
  }).toEntity();
}

class _RepoFalso implements PreciosRepository {
  /// 8306 trae, ademas del candado, dos listas fuera de orden.
  bool erroresExtra = false;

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

  @override
  Future<List<GramajeTipoEntity>> obtenerGramajesTipo({
    BigInt? idGrpFamiliaSap,
    bool? soloMovibles,
  }) async => const [];

  @override
  Future<List<CalculoFamiliaEntity>> calcularFamiliasArmado({
    BigInt? idPropuesta,
    List<FleteArmadoEntity>? fletes,
    required Map<int, double> costos,
  }) async => [
    for (final e in costos.entries)
      _calculo(e.key, e.value, extra: erroresExtra),
  ];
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

// ---------------------------------------------------------------------------
// Como se maneja la pantalla. Es lo unico que cambia si cambia el diseno.
// ---------------------------------------------------------------------------

Future<void> _ponerFiltros(WidgetTester tester, {required bool chico}) async {
  if (chico) await _tocar(tester, find.text('Filtros'));
  await _tocar(tester, find.text('Grupo de familia SAP'));
  await _tocar(tester, find.text('Couche').last);
  await _tocar(tester, find.text('Marca o proveedor'));
  await _tocar(tester, find.widgetWithText(CheckboxListTile, 'SUZANO'));
  await _tocar(tester, find.text('Aplicar').last);
  await tester.enterText(
    find.widgetWithText(TextField, chico ? 'Gramaje desde' : 'Desde'),
    '90',
  );
  await tester.pump();
  if (chico) {
    await _tocar(tester, find.text('Aplicar'));
  } else {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _entrarEnLote(WidgetTester tester) =>
    _tocar(tester, find.text('En lote'));

Future<void> _marcarTodas(WidgetTester tester, {required bool chico}) =>
    _tocar(tester, find.text(chico ? 'Marcar todas' : '0 de 3 marcadas'));

Future<void> _ponerCosto(
  WidgetTester tester, {
  required bool chico,
  String costo = '750',
}) async {
  await tester.enterText(
    find.widgetWithText(TextField, 'Costo propuesto'),
    costo,
  );
  await tester.pump();
  await _tocar(
    tester,
    find.text(chico ? 'Poner (3)' : 'Poner a las 3 marcadas'),
  );
}

// ---------------------------------------------------------------------------

Widget _app(
  Widget pantalla,
  _RepoFalso repo, {
  bool oscuro = false,
  double escala = 1,
}) => ProviderScope(
  overrides: [preciosRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme(isDarkMode: oscuro).getTheme(),
    builder:
        (context, child) => MediaQuery(
          // La letra mas grande que pone el usuario en el sistema.
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: ResponsiveUtilsBosque.breakpoints,
          ),
        ),
    home: Scaffold(body: pantalla),
  ),
);

Future<void> _montar(
  WidgetTester tester,
  double ancho, {
  double alto = 900,
  bool oscuro = false,
  GlobalKey? clave,
  double escala = 1,
  _RepoFalso? repo,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final pantalla = ArmadoPasoFamilias(aire: Aire.de(ancho));
  await tester.pumpWidget(
    clave == null
        ? _app(pantalla, repo ?? _RepoFalso(), oscuro: oscuro, escala: escala)
        : RepaintBoundary(
          key: clave,
          child: _app(
            pantalla,
            repo ?? _RepoFalso(),
            oscuro: oscuro,
            escala: escala,
          ),
        ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

/// La escena de la queja, lista para mirar.
Future<void> _escena(WidgetTester tester, double ancho) async {
  final chico = ancho < 600;
  await _ponerFiltros(tester, chico: chico);
  await _entrarEnLote(tester);
  await _marcarTodas(tester, chico: chico);
  await _ponerCosto(tester, chico: chico);
  // Que se vaya el aviso del calculo: tapa la cabecera.
  await tester.pump(const Duration(seconds: 7));
  await tester.pump(const Duration(seconds: 1));
}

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

  // Pruebas

  /// testWidgets que al terminar desmonta y deja correr el aviso del calculo:
  /// sin eso su temporizador queda pendiente y la prueba falla.
  void prueba(String nombre, Future<void> Function(WidgetTester) cuerpo) =>
      testWidgets(nombre, (tester) async {
        await cuerpo(tester);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 6));
      });

  /// En el telefono la lista es un ListView que no construye lo que queda
  /// fuera de la pantalla: se baja hasta lo que se busca.
  Future<void> bajarHasta(WidgetTester tester, Finder f) =>
      tester.scrollUntilVisible(
        f,
        150,
        maxScrolls: 40,
        scrollable:
            find
                .descendant(
                  of: find.byType(TarjetasLoteFamilias),
                  matching: find.byType(Scrollable),
                )
                .first,
      );

  group('Carga en lote: el motivo del bloqueo', () {
    prueba('escritorio: se lee en la fila, sin pasar el mouse', (tester) async {
      await _montar(tester, 1400);
      await _escena(tester, 1400);
      _sinErrores(tester, 'escena a 1400');

      // Las dos bloqueadas dicen por que, escrito en pantalla.
      expect(find.text('No se puede guardar'), findsNWidgets(2));
      expect(find.textContaining('Candado de utilidad'), findsNWidgets(2));
      expect(find.textContaining('la familia 8305'), findsOneWidget);
      expect(find.textContaining('la familia 8306'), findsOneWidget);
      expect(find.textContaining('no puede bajar de 926,67'), findsOneWidget);
      // La que se puede guardar no lleva motivo, pero si su resumen.
      expect(find.text('Lista para guardar'), findsOneWidget);
      expect(find.textContaining('12 listas'), findsOneWidget);

      // El texto cabe en dos lineas a este ancho: no hay nada que expandir.
      expect(find.text('Ver completo'), findsNothing);
    });

    prueba('escritorio: la familia se lee entera, con tipo y rango', (
      tester,
    ) async {
      await _montar(tester, 1400);
      await _escena(tester, 1400);

      expect(find.text('Couche · Blanco'), findsNWidgets(3));
      expect(find.text('SUZANO · PAQUETE'), findsNWidgets(3));
      expect(find.text('LIVIANO'), findsOneWidget);
      expect(find.text('MEDIANO'), findsNWidgets(2));
      expect(find.text('55-105 g'), findsOneWidget);
      expect(find.text('110-240 g'), findsNWidgets(2));
      // Solo la casilla: el circulo de "ya esta en la propuesta" no va en lote.
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);
      // La maestra y una por fila.
      expect(find.byType(Checkbox), findsNWidgets(4));
      _sinErrores(tester, 'familia entera');
    });

    prueba('telefono: se lee en la tarjeta y "Ver completo" abre el texto', (
      tester,
    ) async {
      await _montar(tester, 360, alto: 780);
      await _escena(tester, 360);
      _sinErrores(tester, 'escena a 360');

      await bajarHasta(tester, find.text('Familia 8305'));
      expect(find.text('No se puede guardar'), findsWidgets);
      // Visible sin tocar nada: la primera frase, recortada a dos lineas.
      expect(find.textContaining('Candado de utilidad'), findsWidgets);
      // La segunda frase (que hacer) todavia no esta a la vista...
      expect(find.textContaining('Suba el costo'), findsNothing);

      // ...hasta tocar "Ver completo".
      await _tocar(tester, find.text('Ver completo').first);
      _sinErrores(tester, 'cuadro abierto');
      expect(find.text('Por qué no se puede guardar'), findsOneWidget);
      expect(find.textContaining('Suba el costo'), findsOneWidget);
      expect(find.textContaining('Familia 8305'), findsWidgets);
      await _tocar(tester, find.text('Cerrar'));
      expect(find.text('Por qué no se puede guardar'), findsNothing);
    });

    prueba('con varios motivos muestra el primero y "+N más"', (tester) async {
      final repo = _RepoFalso()..erroresExtra = true;
      await _montar(tester, 1400, repo: repo);
      await _escena(tester, 1400);
      _sinErrores(tester, 'con errores extra');

      // La 8306 trae el candado y dos listas fuera de orden: +2 mas.
      expect(find.text('+2 más'), findsOneWidget);
      expect(find.text('Ver completo'), findsOneWidget);
      expect(find.textContaining('Central: la lista 2'), findsNothing);

      await _tocar(tester, find.text('Ver completo'));
      _sinErrores(tester, 'cuadro con tres motivos');
      expect(find.textContaining('Central: la lista 2'), findsOneWidget);
      expect(find.textContaining('Sucursal 6 Cochabamba'), findsOneWidget);
      expect(find.textContaining('Candado de utilidad'), findsNWidgets(3));
    });
  });

  group('Carga en lote: contadores que filtran', () {
    for (final ancho in const [1400.0, 360.0]) {
      final chico = ancho < 600;
      // El codigo de cada familia como se lee en cada diseno.
      Finder fam(int c) => find.text(chico ? 'Familia $c' : '$c');

      prueba('"Ver solo con problemas" a ${ancho.toInt()} px', (tester) async {
        await _montar(tester, ancho, alto: chico ? 1600 : 900);
        await _escena(tester, ancho);
        expect(fam(8005), findsOneWidget);

        await _tocar(tester, find.text('2 familias con problemas'));
        _sinErrores(tester, 'filtro de problemas');
        expect(fam(8005), findsNothing, reason: 'la lista queda fuera');
        expect(fam(8305), findsOneWidget);
        expect(fam(8306), findsOneWidget);
        expect(find.text('No se puede guardar'), findsNWidgets(2));

        // Otra vez: vuelven todas.
        await _tocar(tester, find.text('2 familias con problemas'));
        expect(fam(8005), findsOneWidget);

        // Y el de las listas deja solo la que se puede guardar.
        await _tocar(tester, find.text('1 familia lista para guardar'));
        expect(fam(8005), findsOneWidget);
        expect(fam(8305), findsNothing);
        expect(fam(8306), findsNothing);
        _sinErrores(tester, 'filtro de listas');
      });
    }
  });

  group('Carga en lote: la franja de modo', () {
    prueba('la ayuda larga esta cerrada y se despliega con el "?"', (
      tester,
    ) async {
      await _montar(tester, 1400);
      expect(find.textContaining('Carga en lote: marque'), findsNothing);
      expect(find.textContaining('Elija una familia.'), findsNothing);

      await _tocar(tester, find.byTooltip('Cómo se arma'));
      _sinErrores(tester, 'ayuda abierta');
      // Sin propuesta: los tres pasos y lo que se hace de a una.
      expect(find.textContaining('Elija una familia.'), findsOneWidget);
      expect(
        find.textContaining('Toque una familia para cargarla'),
        findsOneWidget,
      );

      // En lote, la explicacion cambia.
      await _tocar(tester, find.text('En lote'));
      expect(
        find.textContaining('Carga en lote: marque las familias'),
        findsOneWidget,
      );

      await _tocar(tester, find.byTooltip('Ocultar la ayuda'));
      expect(find.textContaining('Carga en lote: marque'), findsNothing);
      _sinErrores(tester, 'ayuda cerrada');
    });

    prueba('en lote sin costos, la ayuda del pie queda junto a los botones', (
      tester,
    ) async {
      await _montar(tester, 1400);
      await _tocar(tester, find.text('En lote'));
      final ayuda = find.text(
        'Escriba el costo de las familias que quiere repreciar.',
      );
      expect(ayuda, findsOneWidget);
      // A la derecha, pegada a Calcular y Guardar.
      expect(tester.getTopRight(ayuda).dx, greaterThan(700));
      expect(
        tester.getTopRight(ayuda).dx,
        lessThan(tester.getTopLeft(find.text('Calcular')).dx),
      );
      // Sin nada escrito no hay nada que calcular ni guardar.
      expect(find.text('1 familia lista para guardar'), findsNothing);
      _sinErrores(tester, 'lote vacio');
    });

    prueba('"Una por una" sale del lote y pregunta si hay costos escritos', (
      tester,
    ) async {
      await _montar(tester, 1400);
      await _escena(tester, 1400);
      expect(find.widgetWithText(TextField, 'Costo propuesto'), findsOneWidget);

      await _tocar(tester, find.text('Una por una'));
      expect(find.text('¿Salir de la carga en lote?'), findsOneWidget);
      await _tocar(tester, find.text('Seguir en lote'));
      expect(find.widgetWithText(TextField, 'Costo propuesto'), findsOneWidget);

      await _tocar(tester, find.text('Una por una'));
      await _tocar(tester, find.text('Salir sin guardar'));
      _sinErrores(tester, 'fuera del lote');
      expect(find.widgetWithText(TextField, 'Costo propuesto'), findsNothing);
      expect(find.text('Cargar precios'), findsNWidgets(3));
    });
  });

  group('Carga en lote: cada ancho tiene su diseno', () {
    for (final ancho in const [320.0, 360.0, 412.0]) {
      prueba('${ancho.toInt()} px: sin desbordes ni scroll horizontal', (
        tester,
      ) async {
        await _montar(tester, ancho, alto: 780);
        await _escena(tester, ancho);
        _sinErrores(tester, 'escena');

        final pantalla = find.byType(ArmadoPasoFamilias);
        bool horizontal(Widget w) =>
            (w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal) ||
            (w is ListView && w.scrollDirection == Axis.horizontal);
        expect(
          find.descendant(
            of: pantalla,
            matching: find.byWidgetPredicate(horizontal),
          ),
          findsNothing,
        );

        // Nada se sale de la pantalla a lo ancho: ni la barra de abajo ni las
        // tarjetas.
        for (final f in [
          find.text('Poner (3)'),
          find.text('Calcular 2'),
          find.text('Guardar 1'),
          find.text('1 familia lista para guardar'),
          find.text('2 familias con problemas'),
        ]) {
          final caja = tester.getRect(f);
          expect(caja.left, greaterThanOrEqualTo(0), reason: '$f');
          expect(caja.right, lessThanOrEqualTo(ancho), reason: '$f');
        }
        // Y las tarjetas bajan hasta la segunda sin errores.
        await bajarHasta(tester, find.text('Familia 8306'));
        _sinErrores(tester, 'bajando');
      });
    }

    for (final (ancho, escala) in const [
      (1000.0, 1.0),
      (1000.0, 1.3),
      (1100.0, 1.3),
      (360.0, 1.3),
      (800.0, 1.3),
    ]) {
      prueba('${ancho.toInt()} px con la letra al ${(escala * 100).toInt()} %: '
          'entra sin desbordes', (tester) async {
        await _montar(tester, ancho, alto: 900, escala: escala);
        await _escena(tester, ancho);
        _sinErrores(tester, 'escena');
        expect(find.textContaining('Candado de utilidad'), findsWidgets);
        expect(find.text('No se puede guardar'), findsWidgets);
      });
    }

    prueba('800 px: tarjetas de a dos', (tester) async {
      await _montar(tester, 800);
      await _escena(tester, 800);
      _sinErrores(tester, 'tableta');
      final a = tester.getTopLeft(find.text('Familia 8005'));
      final b = tester.getTopLeft(find.text('Familia 8305'));
      expect(a.dy, b.dy, reason: 'la segunda tarjeta va al lado de la primera');
      expect(b.dx, greaterThan(a.dx + 300));
      expect(find.textContaining('Candado de utilidad'), findsWidgets);
    });

    prueba('1400 px: tabla con su cabecera y la banda de costos', (
      tester,
    ) async {
      await _montar(tester, 1400);
      await _escena(tester, 1400);
      for (final t in [
        'Código',
        'Familia y proveedor',
        'Artículos',
        'Actual',
        'Propuesto',
        'Variación',
        'Estado al guardar',
        'Costo por tonelada (USD)',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      // Los tres costos van con variacion de -16,7 % (900 -> 750).
      expect(find.text('-16,7 %'), findsNWidgets(3));
      _sinErrores(tester, 'tabla');
    });
  });

  group('Carga en lote: reglas puras', () {
    test('primeraFrase corta en el punto y no parte los importes', () {
      expect(
        primeraFrase('Quedaria en 1.250,00. Suba el costo.'),
        'Quedaria en 1.250,00.',
      );
      expect(primeraFrase('Una sola frase'), 'Una sola frase');
      expect(
        primeraFrase('  Con 1.250,00 sin cortar  '),
        'Con 1.250,00 sin cortar',
      );
    });

    test('rangoGramajeCorto', () {
      expect(rangoGramajeCorto('[ 55.00 - 105.00 ]'), '55-105 g');
      expect(rangoGramajeCorto('[ 75.01 - 120.50 ]'), '75,01-120,5 g');
      expect(rangoGramajeCorto(''), isNull);
      expect(rangoGramajeCorto('[ sin rango ]'), 'sin rango');
    });

    test('motivosDelProblema: impedimento primero, despues los errores', () {
      final c = _calculo(8306, 750, extra: true);
      final m = motivosDelProblema(c);
      expect(m, hasLength(3));
      expect(m.first, startsWith('Candado de utilidad'));
      expect(m.last, startsWith('Sucursal 6'));
      expect(motivosDelProblema(null), ['No se pudo calcular.']);
    });
  });

  // Capturas

  final etapa = Platform.environment['CAPTURA_ETAPA'];
  const salida = 'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas';

  Future<void> capturar(
    WidgetTester tester,
    String nombre,
    double ancho,
    double alto, {
    bool oscuro = false,
    Future<void> Function(WidgetTester)? despues,
    bool conEscena = true,
  }) async {
    final clave = GlobalKey();
    await _montar(tester, ancho, alto: alto, oscuro: oscuro, clave: clave);
    if (conEscena) await _escena(tester, ancho);
    if (despues != null) await despues(tester);
    await tester.runAsync(() async {
      final limite =
          clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final imagen = await limite.toImage(pixelRatio: 1);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      File('$salida/$nombre.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    tester.takeException();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  for (final (ancho, alto) in const [
    (360.0, 780.0),
    (800.0, 900.0),
    (1400.0, 900.0),
  ]) {
    testWidgets(
      'Captura ${ancho.toInt()}',
      skip: etapa == null,
      (tester) async => capturar(
        tester,
        etapa == 'antes'
            ? 'armado_familias_antes_${ancho.toInt()}'
            : 'armado_familias_${ancho.toInt()}',
        ancho,
        alto,
      ),
    );
  }
  testWidgets(
    'Captura 1400 oscuro',
    skip: etapa == null || etapa == 'antes',
    (tester) async => capturar(
      tester,
      'armado_familias_1400_oscuro',
      1400,
      900,
      oscuro: true,
    ),
  );

  // Otros estados del mismo paso, para revisar el diseno (solo "despues").
  final extra = etapa == null || etapa == 'antes';
  testWidgets(
    'Captura 360 completa',
    skip: extra,
    (tester) async =>
        capturar(tester, 'armado_familias_360_completa', 360, 1500),
  );
  testWidgets(
    'Captura 360 filtros',
    skip: extra,
    (tester) async => capturar(
      tester,
      'armado_familias_360_filtros',
      360,
      780,
      conEscena: false,
      despues: (t) async {
        await _tocar(t, find.text('Filtros'));
      },
    ),
  );
  testWidgets(
    'Captura 1400 una por una',
    skip: extra,
    (tester) async => capturar(
      tester,
      'armado_familias_1400_una_por_una',
      1400,
      900,
      despues: (t) async {
        await _tocar(t, find.text('Una por una'));
        await _tocar(t, find.text('Salir sin guardar'));
        await _tocar(t, find.byTooltip('Cómo se arma'));
      },
    ),
  );
  testWidgets(
    'Captura 1100',
    skip: extra,
    (tester) async => capturar(tester, 'armado_familias_1100', 1100, 800),
  );
  testWidgets(
    'Captura 360 oscuro',
    skip: extra,
    (tester) async =>
        capturar(tester, 'armado_familias_360_oscuro', 360, 780, oscuro: true),
  );
}
