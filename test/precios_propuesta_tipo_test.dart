import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/armado_propuesta_provider.dart';
import 'package:bosque_flutter/core/state/button_permissions_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/propuesta_tipo_model.dart';
import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/costo_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/screens/precios/armado_propuesta_screen.dart';
import 'package:bosque_flutter/presentation/screens/precios/escenario_tipo_screen.dart';
import 'package:bosque_flutter/presentation/screens/precios/propuestas_screen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/dialogo_aprobar_con_tipo.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_en_autorizacion.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cambios_tipo_propuesta.dart';
import 'package:bosque_flutter/presentation/widgets/precios/seccion_aplicar_tipo.dart';

/// Cambios de tipo en una propuesta (tpr_propuestaTipo): el cruce del escenario y
/// "Armar propuesta nueva con estos cambios", la seccion de la propuesta, "Aplicar cambios de
/// tipo" de Parametros y los models de la tabla. Repositorio falso, sin backend.
///
/// Capturas (no son pruebas): CAPTURA=1
///   flutter test test/precios_propuesta_tipo_test.dart --plain-name "Captura"

PropuestaTipoListadoEntity _cambio(
  int id,
  int propuesta,
  String grupo,
  double gramaje,
  String actual,
  String nuevo, {
  int estado = 0,
  bool conPerdida = false,
  String candado =
      'El costo real queda por debajo del precio en las 12 listas.',
  int articulos = 32,
  int familias = 6,
  bool aprobada = false,
}) => PropuestaTipoListadoEntity(
  idPropuestaTipo: BigInt.from(id),
  idPropuesta: BigInt.from(propuesta),
  idGrpFamiliaSap: BigInt.from(grupo == 'Couche' ? 8 : 10),
  grpFam: grupo,
  gramaje: gramaje,
  idTipoActual: BigInt.one,
  tipoActual: actual,
  idTipoNuevo: BigInt.two,
  tipoNuevo: nuevo,
  escenarioOrigen: 'Prueba 1',
  candadoResultado: candado,
  conPerdida: conPerdida,
  estado: estado,
  estadoTexto: switch (estado) {
    1 => 'Aplicado',
    2 => 'Anulado',
    _ => 'Incluido',
  },
  resultadoSap: '',
  idGramajeTipo: BigInt.from(id),
  articulos: articulos,
  familias: familias,
  propuestaAprobada: aprobada,
  audUsuario: BigInt.one,
  aplicadoPor: BigInt.zero,
);

Map<String, dynamic> _fila(int id, int tipo, String titulo, String estado) => {
  'idAutorizacion': id,
  'idPropuesta': id,
  'tipo': tipo,
  'titulo': titulo,
  'datoPersonaP': 'Ana Pérez',
  'audFechaPropuesta': null,
  'estado': estado,
};

const _tipos = {1: 'LIVIANO', 2: 'MEDIANO', 5: 'MEDIANO A', 6: 'MEDIANO B'};

class _RepoFalso implements PreciosRepository {
  /// Lo que paso, en orden: «incluir:555:Prueba 1», «aplicar:201:true», etc.
  final llamadas = <String>[];

  /// Propuestas del listado (solo las por familia Pendientes reciben cambios).
  List<Map<String, dynamic>> propuestas = [
    _fila(101, 1, 'Reprecio Couche diciembre', 'Pendiente'),
    _fila(102, 2, 'Por artículo de prueba', 'Pendiente'),
    _fila(103, 1, 'Ya enviada a autorizar', 'En Espera'),
    _fila(104, 1, 'Bond Blanco enero', 'Pendiente'),
  ];

  /// El cruce de "Prueba 1" (el de "Otro" va vacio).
  List<CruceEscenarioEntity> cruce = [
    for (final (fam, art, abiertas) in const [
      (8305, 20, 1),
      (8306, 5, 0),
      (null, 2, 0),
    ])
      CruceEscenarioEntity(
        idGrpFamiliaSap: BigInt.from(8),
        grpFam: 'Couche',
        gramaje: 115,
        tipoReal: 'MEDIANO A',
        tipoEscenario: 'LIVIANO',
        codigoFamilia: fam,
        articulos: art,
        propuestasAbiertas: abiertas,
      ),
    CruceEscenarioEntity(
      idGrpFamiliaSap: BigInt.from(10),
      grpFam: 'Papel Bond Blanco',
      gramaje: 70,
      tipoReal: 'LIVIANO',
      tipoEscenario: 'MEDIANO B',
      codigoFamilia: 9001,
      articulos: 30,
      propuestasAbiertas: 2,
    ),
  ];

  /// Cambios incluidos por propuesta.
  final cambios = <int, List<PropuestaTipoListadoEntity>>{};

  /// Los aprobados que esperan aplicarse.
  List<PropuestaTipoListadoEntity> pendientes = [
    _cambio(31, 201, 'Couche', 115, 'MEDIANO A', 'LIVIANO', aprobada: true),
    _cambio(
      32,
      201,
      'Papel Bond Blanco',
      70,
      'LIVIANO',
      'MEDIANO B',
      aprobada: true,
      conPerdida: true,
      candado: 'Hay 2 listas con el precio por debajo del costo.',
    ),
    _cambio(33, 202, 'Couche', 90, 'LIVIANO', 'MEDIANO A', aprobada: true),
  ];

  /// Si no es null, `/incluir` responde 400 con este mensaje.
  String? errorAlIncluir;
  String? errorAlAplicar;

  /// Si no es null, `/aplicar` espera a que se complete.
  Completer<void>? esperaAplicar;

  /// Errores de una empresa en el resultado de aplicar.
  int erroresEmpresa = 0;

  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  @override
  Future<List<TipoProductoEntity>> obtenerTipos({BigInt? idTipo}) async => [
    for (final e in _tipos.entries)
      TipoProductoEntity(
        idTipo: BigInt.from(e.key),
        tipo: e.value,
        estado: 1,
        audUsuario: BigInt.zero,
      ),
  ];

  @override
  Future<List<EscenarioResumenEntity>> obtenerEscenariosTipo() async => [
    EscenarioResumenEntity(nombre: 'Prueba 1', cambios: 2, ultimoCambio: null),
    EscenarioResumenEntity(nombre: 'Otro', cambios: 1, ultimoCambio: null),
  ];

  @override
  Future<List<EscenarioGramajeEntity>> obtenerGramajesEscenario(
    String nombre,
  ) async => [
    EscenarioGramajeEntity(
      idGrpFamiliaSap: BigInt.from(8),
      grpFam: 'Couche',
      gramaje: 115,
      idTipoReal: BigInt.from(5),
      tipoReal: 'MEDIANO A',
      idTipoEscenario: BigInt.from(nombre.isEmpty ? 5 : 1),
      tipoEscenario: nombre.isEmpty ? 'MEDIANO A' : 'LIVIANO',
      articulos: 27,
      toneladas: 60,
      dolares: 51600,
      costoTon: 860,
    ),
  ];

  @override
  Future<List<EscenarioResultadoEntity>> obtenerResultadoEscenario(
    String nombre,
  ) async => const [];

  @override
  Future<List<EscenarioArticuloEntity>> obtenerArticulosEscenario({
    required String nombre,
    bool soloConDisponible = false,
  }) async => const [];

  @override
  Future<CorteCostosEntity?> obtenerCorteCostos() async => CorteCostosEntity(
    fechaCorte: DateTime.now().subtract(const Duration(days: 1)),
    articulos: 1000,
    filas: 2000,
    empresas: 3,
  );

  @override
  Future<List<Map<String, dynamic>>> obtenerPropuestasParaAutorizar() async {
    llamadas.add('propuestas');
    return propuestas;
  }

  @override
  Future<List<CruceEscenarioEntity>> obtenerCruceEscenario(
    String nombre,
  ) async {
    llamadas.add('cruce:$nombre');
    return nombre == 'Otro' ? const [] : cruce;
  }

  @override
  Future<List<PropuestaTipoListadoEntity>> obtenerCambiosTipoPropuesta(
    BigInt idPropuesta,
  ) async {
    llamadas.add('listar:$idPropuesta');
    return cambios[idPropuesta.toInt()] ?? const [];
  }

  @override
  Future<List<PropuestaTipoListadoEntity>>
  obtenerCambiosTipoPendientes() async {
    llamadas.add('pendientes');
    return pendientes;
  }

  @override
  Future<BigInt> incluirCambiosTipo({
    required BigInt idPropuesta,
    required String nombre,
  }) async {
    llamadas.add('incluir:$idPropuesta:$nombre');
    if (errorAlIncluir != null) throw Exception(errorAlIncluir);
    (cambios[idPropuesta.toInt()] ??= []).add(
      _cambio(70, idPropuesta.toInt(), 'Couche', 115, 'MEDIANO A', 'LIVIANO'),
    );
    return BigInt.one;
  }

  /// Aprobar: si no es null, `/resolverPropuesta` responde 400 con este mensaje.
  String? errorAlResolver;

  /// Si no es null, `/resolverPropuesta` espera a que se complete.
  Completer<void>? esperaResolver;

  @override
  Future<BigInt> resolverPropuesta({
    required BigInt idPropuesta,
    required int esAprobada,
  }) async {
    llamadas.add('resolver:$idPropuesta:$esAprobada');
    await esperaResolver?.future;
    if (errorAlResolver != null) throw Exception(errorAlResolver);
    return BigInt.one;
  }

  /// Lo que guardo el armado, en orden de tandas.
  final guardados = <Map<int, double>>[];

  @override
  Future<FletesArmadoEntity> obtenerFletesArmado(BigInt? idPropuesta) async =>
      FletesArmadoEntity(
        deLaPropuesta: false,
        fletes: [
          FleteArmadoEntity(
            codSucursal: BigInt.one,
            nombreSucursal: 'Central',
            valor: 10,
          ),
        ],
      );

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
  }) async => [
    for (final (cod, grupo, tipo) in [
      (8305, 'Couche', 'MEDIANO'),
      (8306, 'Couche', 'MEDIANO'),
      (9001, 'Adhesivos', 'PESADO'),
      // 37 familias que no toca el escenario.
      for (var i = 0; i < 37; i++) (7000 + i, 'Bond', 'LIVIANO'),
    ])
      {
        'codigoFamilia': cod,
        'proveedorSap': 'SUZANO',
        'grpFamilia': grupo,
        'presentacion': 'PAQUETE',
        'tipo': tipo,
        'rangoGramaje': '[ 110.00 - 240.00 ]',
        'gramaje': '',
        'formato': '',
        'color': 'Blanco',
        'estado': 1,
        'costoTM': 900.0,
        'idPropuestaAprobada': 0,
      },
  ];

  @override
  Future<List<ArticuloPrecioEntity>> obtenerArticulosPorFamilias(
    List<int> codigosFamilia,
  ) async => const [];

  @override
  Future<List<GramajeTipoEntity>> obtenerGramajesTipo({
    BigInt? idGrpFamiliaSap,
  }) async => const [];

  @override
  Future<ResultadoArmadoEntity> guardarFamiliasArmado({
    BigInt? idPropuesta,
    String? titulo,
    String? obs,
    List<FleteArmadoEntity>? fletes,
    required Map<int, double> costos,
  }) async {
    llamadas.add('guardar:${idPropuesta ?? 'nueva'}:${costos.length}');
    guardados.add(costos);
    return ResultadoArmadoEntity(
      idPropuesta: idPropuesta ?? BigInt.from(555),
      articulos: 0,
      omitidos: 0,
      familiasRecalculadas: costos.length,
      lineasEscritas: costos.length * 12,
    );
  }

  @override
  Future<BigInt> quitarCambioTipo(BigInt idPropuestaTipo) async {
    llamadas.add('quitar:$idPropuestaTipo');
    for (final l in cambios.values) {
      l.removeWhere((c) => c.idPropuestaTipo == idPropuestaTipo);
    }
    return BigInt.one;
  }

  @override
  Future<ResultadoAplicarTipoEntity> aplicarCambiosTipo({
    required BigInt idPropuesta,
    required bool simular,
  }) async {
    llamadas.add('aplicar:$idPropuesta:$simular');
    await esperaAplicar?.future;
    if (errorAlAplicar != null) throw Exception(errorAlAplicar);
    final propios =
        pendientes.where((c) => c.idPropuesta == idPropuesta).toList();
    if (!simular) {
      pendientes = [...pendientes.where((c) => c.idPropuesta != idPropuesta)];
    }
    return ResultadoAplicarTipoEntity(
      simulado: simular,
      aplicados: propios.length - (erroresEmpresa > 0 ? 1 : 0),
      fallidos: erroresEmpresa > 0 ? 1 : 0,
      detalle: [
        for (final c in propios)
          DetalleAplicarEntity(
            idPropuestaTipo: c.idPropuestaTipo,
            grpFam: c.grpFam,
            gramaje: c.gramaje,
            estado:
                erroresEmpresa > 0 && c == propios.last
                    ? 'Con errores'
                    : 'Aplicado',
            mensaje:
                simular ? 'Se escribirían 15 artículos en cada empresa.' : '',
            empresas: [
              for (final (e, esc, ya) in const [
                ('IMPEXPAP', 12, 3),
                ('ESPPAPEL', 9, 6),
                ('PRODUCTIVA PAPEL', 15, 0),
              ])
                EmpresaAplicarEntity(
                  empresa: e,
                  escritos: esc,
                  yaEstaban: ya,
                  errores: e == 'ESPPAPEL' ? erroresEmpresa : 0,
                ),
            ],
          ),
      ],
    );
  }
}

/// Los botones que se le digan, sin pasar por la red.
class _Botones extends ButtonPermissionsNotifier {
  _Botones(Ref ref, this.otorgados)
    : super(ref, UserStateNotifier.sinStorage(null), null) {
    state = const AsyncValue.data([]);
  }

  final Set<String> otorgados;

  @override
  bool tienePermiso(String nombreBtn) => otorgados.contains(nombreBtn);
}

/// Quien usa la pantalla: su rol y los botones que tiene.
class _Quien {
  const _Quien(this.rol, [this.botones = const {}]);

  final String rol;
  final Set<String> botones;
}

const _admin = _Quien('ROLE_ADM');
const _conBoton = _Quien('ROLE_LIM', {AppConstants.botonAplicarTipo});
const _sinBoton = _Quien('ROLE_LIM');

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
  _RepoFalso repo,
  Widget pantalla, {
  bool oscuro = false,
  _Quien quien = _admin,
}) => ProviderScope(
  overrides: [
    preciosRepositoryProvider.overrideWithValue(repo),
    userProvider.overrideWith(
      (ref) => UserStateNotifier.sinStorage(
        LoginEntity.fromJson(<String, dynamic>{
          'tipoUsuario': quien.rol,
          'codUsuario': 7,
        }),
      ),
    ),
    buttonPermissionsProvider.overrideWith(
      (ref) => _Botones(ref, quien.botones),
    ),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme(isDarkMode: oscuro).getTheme(),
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
  _RepoFalso repo,
  Widget pantalla,
  double ancho, {
  double alto = 900,
  bool oscuro = false,
  GlobalKey? clave,
  _Quien quien = _admin,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final app = _app(repo, pantalla, oscuro: oscuro, quien: quien);
  await tester.pumpWidget(
    clave == null ? app : RepaintBoundary(key: clave, child: app),
  );
  await _esperar(tester);
}

/// La seccion de la propuesta dentro de una hoja con scroll, como en el dialogo.
Widget _seccionPropuesta(int id, {bool puedeQuitar = true}) =>
    SingleChildScrollView(
      child: CambiosTipoPropuesta(
        idPropuesta: BigInt.from(id),
        puedeQuitar: puedeQuitar,
        margen: const EdgeInsets.all(Esp.m),
      ),
    );

/// La seccion de aplicar, como en Parametros de precios.
Widget _seccionAplicar(double ancho) => SingleChildScrollView(
  padding: const EdgeInsets.all(Esp.m),
  child: SeccionAplicarTipo(aire: Aire.de(ancho)),
);

Future<void> _elegirEscenario(WidgetTester tester, String texto) async {
  await _tocar(tester, find.byType(DropdownButton<String>).first);
  await _tocar(tester, find.textContaining(texto).last);
}

Finder _botonArmar(double ancho) => find.text(
  ancho >= 600
      ? 'Armar propuesta nueva con estos cambios'
      : 'Armar propuesta nueva',
);

// FilledButton.icon es una subclase: se busca por tipo con is, no por igualdad.
Finder _botonAplicar() => find.ancestor(
  of: find.text('Aplicar'),
  matching: find.byWidgetPredicate((w) => w is FilledButton),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // El cliente HTTP lee dotenv al armarse; solo lo arma el cableado de permisos.
    dotenv.testLoad(fileInput: '');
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

  group('A quien afecta (cruce del escenario)', () {
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('se dibuja a ${ancho.toInt()} px sin desbordes', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(tester, repo, const EscenarioTipoScreen(), ancho);
        _sinErrores(tester, 'primer dibujo');
        // Sin escenario elegido no hay nada que cruzar ni se pide.
        expect(find.text('A quién afecta'), findsOneWidget);
        expect(
          find.textContaining('Elija o cree un escenario y cambie el tipo'),
          findsOneWidget,
        );
        expect(repo.llamadas.where((l) => l.startsWith('cruce')), isEmpty);

        await _elegirEscenario(tester, 'Prueba 1');
        _sinErrores(tester, 'con escenario a $ancho');
        expect(repo.llamadas, contains('cruce:Prueba 1'));
        expect(
          find.text('Couche 115 g: MEDIANO A pasa a LIVIANO'),
          findsOneWidget,
        );
        expect(
          find.text('Papel Bond Blanco 70 g: LIVIANO pasa a MEDIANO B'),
          findsOneWidget,
        );
        // 2 familias con codigo y 27 articulos en Couche 115.
        expect(
          find.textContaining('2 familias · 27 artículos'),
          findsOneWidget,
        );
        expect(find.text('Familia 8305'), findsOneWidget);
        // El articulo que SAP tiene y Bosque no.
        expect(find.text('Sin familia en Bosque'), findsOneWidget);
        // Las propuestas abiertas que ya incluyen la familia.
        expect(find.text('1 propuesta abierta'), findsOneWidget);
        expect(find.text('2 propuestas abiertas'), findsOneWidget);
        expect(find.text('Ninguna propuesta'), findsNWidgets(2));
      });
    }

    testWidgets('un escenario sin cambios lo dice y no deja armar', (
      tester,
    ) async {
      await _montar(tester, _RepoFalso(), const EscenarioTipoScreen(), 1400);
      await _elegirEscenario(tester, 'Otro');
      _sinErrores(tester, 'cruce vacio');
      expect(
        find.text('Este escenario no cambia ningún gramaje'),
        findsOneWidget,
      );
      final boton = tester.widget<FilledButton>(
        find.ancestor(
          of: _botonArmar(1400),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      expect(boton.onPressed, isNull);
    });
  });

  group('Armar propuesta nueva con estos cambios', () {
    /// El armado abierto: su contenedor de providers.
    ProviderContainer contenedor(WidgetTester tester) =>
        ProviderScope.containerOf(
          tester.element(find.byType(ArmadoPropuestaScreen)),
        );

    Future<_RepoFalso> abrirArmado(
      WidgetTester tester,
      double ancho, {
      _RepoFalso? repo,
      double alto = 900,
    }) async {
      final r = repo ?? _RepoFalso();
      await _montar(tester, r, const EscenarioTipoScreen(), ancho, alto: alto);
      await _elegirEscenario(tester, 'Prueba 1');
      await _tocar(tester, _botonArmar(ancho));
      return r;
    }

    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets(
        'abre el armado de una propuesta nueva a ${ancho.toInt()} px',
        (tester) async {
          final repo = await abrirArmado(tester, ancho);
          _sinErrores(tester, 'armado abierto a $ancho');

          // Es el asistente de siempre, en un alta.
          expect(find.byType(ArmadoPropuestaScreen), findsOneWidget);
          expect(find.text('Nueva propuesta de precios'), findsOneWidget);
          // La nota fija de lo que viaja con la propuesta.
          expect(
            find.text(
              'Al guardar esta propuesta se incluirán 2 cambios de tipo del '
              'escenario Prueba 1. El tipo no cambia hasta que la propuesta se '
              'apruebe y alguien aplique los cambios.',
            ),
            findsOneWidget,
          );
          // Nada se crea ni se incluye mientras no se guarde.
          expect(repo.llamadas.where((l) => l.startsWith('incluir')), isEmpty);
          expect(repo.llamadas.where((l) => l.startsWith('guardar')), isEmpty);
          // Las familias del cruce (las sin codigo no) y el escenario quedan
          // recordados; el arranque pendiente se limpio.
          final c = contenedor(tester);
          final estado = c.read(armadoProvider);
          expect(estado.preseleccion, [8305, 8306, 9001]);
          expect(estado.cambiosTipo?.nombre, 'Prueba 1');
          expect(estado.cambiosTipo?.cambios, 2);
          expect(estado.cambiosTipo?.sinFamilia, 1);
          expect(c.read(arranqueCambiosTipoProvider), isNull);
          expect(estado.idPropuesta, isNull);
          // Y se avisa cuantas filas sin familia se ignoraron.
          await tester.pump(const Duration(seconds: 8));
        },
      );
    }

    testWidgets('en el paso de familias arrancan marcadas las del cruce', (
      tester,
    ) async {
      await abrirArmado(tester, 1400);
      contenedor(
        tester,
      ).read(armadoProvider.notifier).irA(PasoArmado.contenido);
      await _esperar(tester);
      await _esperar(tester);
      _sinErrores(tester, 'paso de familias');

      // En lote y con las tres marcadas (8305, 8306 y 9001).
      expect(find.text('3 de 3 marcadas'), findsOneWidget);
      // La preseleccion se usa una vez.
      expect(contenedor(tester).read(armadoProvider).preseleccion, isEmpty);
    });

    testWidgets('el boton esta apagado sin escenario o sin cambios', (
      tester,
    ) async {
      await _montar(tester, _RepoFalso(), const EscenarioTipoScreen(), 1400);
      FilledButton boton() => tester.widget<FilledButton>(
        find.ancestor(
          of: _botonArmar(1400),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      // Sin escenario elegido.
      expect(boton().onPressed, isNull);
      // Con un escenario que no cambia ningun gramaje.
      await _elegirEscenario(tester, 'Otro');
      expect(boton().onPressed, isNull);
      // Con cambios queda activo.
      await _elegirEscenario(tester, 'Prueba 1');
      expect(boton().onPressed, isNotNull);
    });

    testWidgets('sin ninguna familia con codigo no abre el armado', (
      tester,
    ) async {
      final repo =
          _RepoFalso()
            ..cruce = [
              CruceEscenarioEntity(
                idGrpFamiliaSap: BigInt.from(8),
                grpFam: 'Couche',
                gramaje: 115,
                tipoReal: 'MEDIANO A',
                tipoEscenario: 'LIVIANO',
                codigoFamilia: null,
                articulos: 2,
                propuestasAbiertas: 0,
              ),
            ];
      await _montar(tester, repo, const EscenarioTipoScreen(), 1400);
      await _elegirEscenario(tester, 'Prueba 1');
      await _tocar(tester, _botonArmar(1400));
      expect(find.byType(ArmadoPropuestaScreen), findsNothing);
      expect(
        find.textContaining('Ninguna fila del cruce tiene familia en Bosque'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 8));
    });

    group('la lista de familias arranca reducida a las del escenario', () {
      /// El armado abierto y puesto en el paso de familias.
      Future<void> abrirFamilias(WidgetTester tester, double ancho) async {
        await abrirArmado(tester, ancho, alto: 2400);
        contenedor(
          tester,
        ).read(armadoProvider.notifier).irA(PasoArmado.contenido);
        await _esperar(tester);
        await _esperar(tester);
      }

      const etiquetaChip = 'Solo las del escenario (3)';
      Finder chip() => find.widgetWithText(FilterChip, etiquetaChip);

      for (final ancho in [360.0, 800.0, 1400.0]) {
        testWidgets('solo las N familias y el chip, a ${ancho.toInt()} px', (
          tester,
        ) async {
          await abrirFamilias(tester, ancho);
          _sinErrores(tester, 'familias a $ancho');

          // Las 3 del cruce; las otras 37 no se listan.
          expect(find.textContaining('8305'), findsWidgets);
          expect(find.textContaining('8306'), findsWidgets);
          expect(find.textContaining('9001'), findsWidgets);
          expect(find.textContaining('7000'), findsNothing);
          expect(find.textContaining('7036'), findsNothing);
          // El interruptor, encendido, y la linea que explica que se ve.
          expect(chip(), findsOneWidget);
          expect(tester.widget<FilterChip>(chip()).selected, isTrue);
          expect(
            find.text(
              'Mostrando 3 familias del escenario Prueba 1. Para agregar otra, '
              'apague el filtro o busque.',
            ),
            findsOneWidget,
          );
          // Nada se marco ni se escribio de mas.
          expect(find.text('Agregada'), findsNothing);
          expect(find.text('Otras familias'), findsNothing);
        });
      }

      testWidgets('los contadores reflejan lo visible y el total', (
        tester,
      ) async {
        await abrirFamilias(tester, 1400);
        // Con el chip: 3 de 3.
        expect(find.text('3 de 3 marcadas'), findsOneWidget);

        // Sin el chip: 3 marcadas de las 40.
        await _tocar(tester, chip());
        expect(find.text('3 de 40 marcadas'), findsOneWidget);

        // Y otra vez con el chip.
        await _tocar(tester, chip());
        expect(find.text('3 de 3 marcadas'), findsOneWidget);
        _sinErrores(tester, 'contadores');
      });

      testWidgets(
        'apagar el chip muestra todas, con las del escenario arriba',
        (tester) async {
          await abrirFamilias(tester, 1400);
          await _tocar(tester, chip());
          _sinErrores(tester, 'chip apagado');

          expect(tester.widget<FilterChip>(chip()).selected, isFalse);
          expect(find.textContaining('7000'), findsWidgets);
          // Lo marcado se conserva: las 3 del escenario siguen marcadas.
          expect(find.text('3 de 40 marcadas'), findsOneWidget);
          // Ancladas arriba, un separador sutil y despues las demas.
          expect(find.text('Otras familias'), findsOneWidget);
          final y8305 = tester.getTopLeft(find.text('8305').first).dy;
          final y9001 = tester.getTopLeft(find.text('9001').first).dy;
          final y7000 = tester.getTopLeft(find.text('7000').first).dy;
          final ySep = tester.getTopLeft(find.text('Otras familias')).dy;
          expect(y8305 < y9001, isTrue);
          expect(
            y9001 < ySep,
            isTrue,
            reason: 'el separador va tras las del escenario',
          );
          expect(ySep < y7000, isTrue);
          // Sin la linea de "Mostrando" (el chip esta apagado).
          expect(find.textContaining('Mostrando 3 familias'), findsNothing);
        },
      );

      testWidgets('las extras marcadas se conservan y se etiquetan Agregada', (
        tester,
      ) async {
        await abrirFamilias(tester, 1400);
        await _tocar(tester, chip());

        // Se marca a mano la 7000, que no es del escenario.
        final fila = find.ancestor(
          of: find.text('7000').first,
          matching: find.byType(Row),
        );
        await _tocar(
          tester,
          find.descendant(of: fila.first, matching: find.byType(Checkbox)),
        );
        expect(find.text('Agregada'), findsOneWidget);
        expect(find.text('4 de 40 marcadas'), findsOneWidget);

        // Con el chip otra vez encendido, la extra sigue visible y etiquetada;
        // las otras 36 no.
        await _tocar(tester, chip());
        expect(find.textContaining('7000'), findsWidgets);
        expect(find.textContaining('7001'), findsNothing);
        expect(find.text('Agregada'), findsOneWidget);
        expect(find.text('4 de 4 marcadas'), findsOneWidget);
        _sinErrores(tester, 'extras');

        // Apagarlo de nuevo: tambien arriba, y con su etiqueta.
        await _tocar(tester, chip());
        expect(find.text('Agregada'), findsOneWidget);
        expect(find.text('4 de 40 marcadas'), findsOneWidget);
      });

      testWidgets('buscar apaga el chip solo y avisa', (tester) async {
        await abrirFamilias(tester, 1400);
        expect(tester.widget<FilterChip>(chip()).selected, isTrue);

        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Código, grupo, proveedor, tipo o color',
          ),
          '700',
        );
        await _esperar(tester);
        _sinErrores(tester, 'buscar');

        // Mandan los filtros del usuario: el chip se apago y la busqueda
        // encuentra familias que no son del escenario.
        expect(tester.widget<FilterChip>(chip()).selected, isFalse);
        expect(find.textContaining('7000'), findsWidgets);
        expect(
          find.textContaining(
            'Se apagó «Solo las del escenario» porque usó la búsqueda o un filtro',
          ),
          findsOneWidget,
        );
        // Lo marcado se conserva aunque no se vea.
        expect(find.textContaining('marcadas'), findsWidgets);

        // Volver a encenderlo quita la nota y reduce otra vez.
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Código, grupo, proveedor, tipo o color',
          ),
          '',
        );
        await _tocar(tester, chip());
        expect(find.textContaining('Se apagó'), findsNothing);
        expect(find.textContaining('Mostrando 3 familias'), findsOneWidget);
      });

      testWidgets('"Solo familias completas" funciona con el chip encendido', (
        tester,
      ) async {
        await abrirFamilias(tester, 1400);
        await _tocar(tester, find.text('Solo familias completas'));
        _sinErrores(tester, 'solo completas');
        // No es un filtro de los que apagan el chip.
        expect(tester.widget<FilterChip>(chip()).selected, isTrue);
      });

      testWidgets('sin escenario de origen no hay chip ni cambia nada', (
        tester,
      ) async {
        await _montar(
          tester,
          _RepoFalso(),
          const ArmadoPropuestaScreen(),
          1400,
        );
        ProviderScope.containerOf(
          tester.element(find.byType(ArmadoPropuestaScreen)),
        ).read(armadoProvider.notifier).irA(PasoArmado.contenido);
        await _esperar(tester);
        await _tocar(tester, find.text('En lote'));
        await _esperar(tester);
        _sinErrores(tester, 'sin arranque');

        expect(find.textContaining('Solo las del escenario'), findsNothing);
        expect(find.text('Otras familias'), findsNothing);
        expect(find.text('Agregada'), findsNothing);
        // Todas las familias, ninguna marcada.
        expect(find.textContaining('7000'), findsWidgets);
        expect(find.text('0 de 40 marcadas'), findsOneWidget);
      });
    });

    group('al guardar por primera vez', () {
      /// Un armado con el arranque puesto y sin pantalla, para probar el
      /// primer guardado.
      Future<(ProviderContainer, ArmadoNotifier)> armado(
        _RepoFalso repo, {
        bool conArranque = true,
      }) async {
        final c = ProviderContainer(
          overrides: [preciosRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(c.dispose);
        // autoDispose: se mantiene vivo mientras dura la prueba.
        c.listen(armadoProvider, (_, __) {});
        if (conArranque) {
          c
              .read(arranqueCambiosTipoProvider.notifier)
              .state = const ArranqueCambiosTipo(
            nombre: 'Prueba 1',
            cambios: 2,
            familias: [8305, 8306],
          );
        }
        final n = c.read(armadoProvider.notifier);
        await n.iniciarNueva();
        n.fijarTitulo('Reprecio Couche');
        n.fijarObs('Con los cambios de tipo del escenario');
        return (c, n);
      }

      test('llama /incluir una sola vez con el id nuevo', () async {
        final repo = _RepoFalso();
        final (c, n) = await armado(repo);
        // Nada se llamo al abrir.
        expect(repo.llamadas.where((l) => l.startsWith('incluir')), isEmpty);

        // 45 familias viajan en 3 tandas: la propuesta nace con la primera.
        final r = await n.guardarFamilias({
          for (var i = 0; i < 45; i++) 8000 + i: 900.0,
        });
        expect(r.salio, isTrue);
        expect(repo.guardados, hasLength(3));
        expect(repo.llamadas.where((l) => l.startsWith('incluir')).toList(), [
          'incluir:555:Prueba 1',
        ]);
        final e = c.read(armadoProvider);
        expect(e.idPropuesta, BigInt.from(555));
        expect(e.tipoIncluido, isTrue);
        expect(e.errorTipo, isNull);

        // Guardar otra familia despues ya no vuelve a incluir.
        await n.guardarFamilias({8305: 900});
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(1),
        );
        // Ni un reintento tras lograrlo.
        await n.reintentarIncluirTipo();
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(1),
        );
      });

      test('si falla /incluir queda el error y se puede reintentar', () async {
        const mensaje =
            'El gramaje 115 de Couche ya esta incluido en la propuesta 90.';
        final repo = _RepoFalso()..errorAlIncluir = mensaje;
        final (c, n) = await armado(repo);

        final r = await n.guardarFamilias({8305: 900});
        // La propuesta si se guardo: el fallo es solo de los cambios de tipo.
        expect(r.salio, isTrue);
        var e = c.read(armadoProvider);
        expect(e.idPropuesta, BigInt.from(555));
        expect(e.tipoIncluido, isFalse);
        expect(e.errorTipo, contains('ya esta incluido en la propuesta 90'));
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(1),
        );

        // Otro guardado NO reintenta solo: lo pide quien usa el asistente.
        await n.guardarFamilias({8306: 900});
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(1),
        );

        // El reintento sigue fallando: el error se mantiene.
        await n.reintentarIncluirTipo();
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(2),
        );
        expect(c.read(armadoProvider).errorTipo, isNotNull);

        // Y cuando el servidor deja, sale bien y el error desaparece.
        repo.errorAlIncluir = null;
        await n.reintentarIncluirTipo();
        e = c.read(armadoProvider);
        expect(e.tipoIncluido, isTrue);
        expect(e.errorTipo, isNull);
        expect(
          repo.llamadas.where((l) => l.startsWith('incluir')),
          hasLength(3),
        );
        expect(
          repo.llamadas.where((l) => l == 'incluir:555:Prueba 1'),
          hasLength(3),
        );
      });

      test(
        'una propuesta que no sale de un escenario no incluye nada',
        () async {
          final repo = _RepoFalso();
          final (c, n) = await armado(repo, conArranque: false);
          await n.guardarFamilias({8305: 900});
          expect(repo.llamadas.where((l) => l.startsWith('incluir')), isEmpty);
          expect(c.read(armadoProvider).cambiosTipo, isNull);
          expect(c.read(armadoProvider).tipoIncluido, isFalse);
        },
      );

      test(
        'abandonar el asistente sin guardar no crea ni incluye nada',
        () async {
          final repo = _RepoFalso();
          await armado(repo);
          // Se cierra sin guardar: el contenedor se destruye.
          expect(repo.llamadas.where((l) => l.startsWith('incluir')), isEmpty);
          expect(repo.llamadas.where((l) => l.startsWith('guardar')), isEmpty);
        },
      );

      test('la siguiente propuesta nueva no hereda el arranque', () async {
        final repo = _RepoFalso();
        final (c, n) = await armado(repo);
        expect(c.read(armadoProvider).cambiosTipo, isNotNull);
        // Otro alta, ahora sin escenario.
        await n.iniciarNueva();
        final e = c.read(armadoProvider);
        expect(e.cambiosTipo, isNull);
        expect(e.preseleccion, isEmpty);
      });
    });

    for (final ancho in [360.0, 1400.0]) {
      testWidgets(
        'tras guardar muestra el resultado y el reintento a ${ancho.toInt()} px',
        (tester) async {
          final repo =
              _RepoFalso()..errorAlIncluir = 'El servidor no pudo incluir.';
          await abrirArmado(tester, ancho, repo: repo);
          final n = contenedor(tester).read(armadoProvider.notifier);
          n.fijarTitulo('Reprecio');
          n.fijarObs('Obs');
          await n.guardarFamilias({8305: 900});
          await _esperar(tester);
          _sinErrores(tester, 'despues de guardar');

          // El error del servidor queda escrito en el asistente (no es un aviso
          // que se va) y la propuesta ya tiene numero.
          await tester.pump(const Duration(seconds: 30));
          expect(
            find.textContaining('La propuesta #555 ya existe'),
            findsOneWidget,
          );
          expect(
            find.textContaining('El servidor no pudo incluir.'),
            findsOneWidget,
          );
          expect(
            find.text('Reintentar incluir cambios de tipo'),
            findsOneWidget,
          );

          repo.errorAlIncluir = null;
          await _tocar(tester, find.text('Reintentar incluir cambios de tipo'));
          _sinErrores(tester, 'reintento');
          expect(
            find.textContaining(
              'Propuesta #555 creada con 2 cambios de tipo del escenario Prueba 1',
            ),
            findsOneWidget,
          );
          // El boton desaparece al lograrlo.
          expect(find.text('Reintentar incluir cambios de tipo'), findsNothing);
          expect(
            find.textContaining('La propuesta #555 ya existe'),
            findsNothing,
          );
          expect(
            repo.llamadas.where((l) => l == 'incluir:555:Prueba 1'),
            hasLength(2),
          );
        },
      );
    }
  });

  group('Cambios de tipo incluidos en la propuesta', () {
    final cambiosDe101 = [
      _cambio(7, 101, 'Couche', 115, 'MEDIANO A', 'LIVIANO'),
      _cambio(
        8,
        101,
        'Papel Bond Blanco',
        70,
        'LIVIANO',
        'MEDIANO B',
        conPerdida: true,
        candado: 'Hay 2 listas con el precio por debajo del costo.',
      ),
      _cambio(9, 101, 'Couche', 90, 'LIVIANO', 'MEDIANO A', estado: 1),
    ];

    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('se ve a ${ancho.toInt()} px y se puede quitar uno', (
        tester,
      ) async {
        final repo = _RepoFalso()..cambios[101] = [...cambiosDe101];
        await _montar(tester, repo, _seccionPropuesta(101), ancho);
        _sinErrores(tester, 'primer dibujo');

        expect(find.text('Cambios de tipo incluidos (3)'), findsOneWidget);
        expect(find.text('MEDIANO A pasa a LIVIANO'), findsOneWidget);
        expect(find.text('LIVIANO pasa a MEDIANO B'), findsOneWidget);
        expect(find.textContaining('→'), findsNothing);
        expect(find.text('Con pérdida'), findsOneWidget);
        expect(find.textContaining('por debajo del costo'), findsOneWidget);
        expect(find.text('Aplicado'), findsOneWidget);
        expect(find.text('Incluido'), findsNWidgets(2));
        // Quitar solo en los incluidos (el aplicado no).
        expect(find.text('Quitar'), findsNWidgets(2));

        await _tocar(tester, find.text('Quitar').first);
        expect(find.text('¿Quitar el cambio de tipo?'), findsOneWidget);
        await _tocar(tester, find.text('Cancelar'));
        expect(repo.llamadas.where((l) => l.startsWith('quitar')), isEmpty);

        await _tocar(tester, find.text('Quitar').first);
        await _tocar(tester, find.widgetWithText(FilledButton, 'Quitar'));
        _sinErrores(tester, 'quitado');
        expect(repo.llamadas, contains('quitar:7'));
        // Se vuelve a leer la propuesta.
        expect(find.text('Cambios de tipo incluidos (2)'), findsOneWidget);
        await tester.pump(const Duration(seconds: 8));
      });
    }

    testWidgets('con la propuesta ya enviada no se puede quitar', (
      tester,
    ) async {
      final repo = _RepoFalso()..cambios[101] = [...cambiosDe101];
      await _montar(
        tester,
        repo,
        _seccionPropuesta(101, puedeQuitar: false),
        1400,
      );
      expect(find.text('Cambios de tipo incluidos (3)'), findsOneWidget);
      expect(find.text('Quitar'), findsNothing);
    });

    testWidgets('sin cambios incluidos no muestra nada', (tester) async {
      await _montar(tester, _RepoFalso(), _seccionPropuesta(101), 800);
      _sinErrores(tester, 'vacio');
      expect(find.textContaining('Cambios de tipo incluidos'), findsNothing);
    });
  });

  group('Aplicar cambios de tipo', () {
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('se dibuja a ${ancho.toInt()} px con permiso', (
        tester,
      ) async {
        final repo = _RepoFalso();
        await _montar(
          tester,
          repo,
          _seccionAplicar(ancho),
          ancho,
          quien: _conBoton,
        );
        _sinErrores(tester, 'primer dibujo');

        expect(find.text('Aplicar cambios de tipo'), findsOneWidget);
        expect(find.text('Propuesta #201'), findsOneWidget);
        expect(find.text('Propuesta #202'), findsOneWidget);
        expect(find.text('2 cambios de tipo aprobados'), findsOneWidget);
        expect(find.text('Con pérdida'), findsOneWidget);
        // «Simular» viene marcada.
        expect(
          tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
          isTrue,
        );
        expect(_botonAplicar(), findsNWidgets(2));

        await _tocar(tester, _botonAplicar().first);
        _sinErrores(tester, 'simulado a $ancho');
        expect(find.text('Simulación: no se escribió nada'), findsOneWidget);
        expect(
          find.text('IMPEXPAP: 12 escritos, 3 ya estaban, 0 errores'),
          findsWidgets,
        );
        expect(
          find.text('PRODUCTIVA PAPEL: 15 escritos, 0 ya estaban, 0 errores'),
          findsWidgets,
        );
        await tester.pump(const Duration(seconds: 8));
      });
    }

    testWidgets('simular no pide la confirmacion de SAP real', (tester) async {
      final repo = _RepoFalso();
      await _montar(
        tester,
        repo,
        _seccionAplicar(1400),
        1400,
        quien: _conBoton,
      );

      await _tocar(tester, _botonAplicar().first);
      expect(find.textContaining('SAP REAL'), findsNothing);
      expect(find.text('Aplicar en SAP real'), findsNothing);
      expect(repo.llamadas, contains('aplicar:201:true'));
      // Simular no cambia nada real: lo pendiente sigue ahi.
      expect(find.text('Propuesta #201'), findsOneWidget);
      expect(repo.llamadas.where((l) => l == 'pendientes'), hasLength(1));
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('aplicar de verdad pide confirmar y escribe en SAP real', (
      tester,
    ) async {
      final repo = _RepoFalso()..esperaAplicar = Completer<void>();
      await _montar(
        tester,
        repo,
        _seccionAplicar(1400),
        1400,
        quien: _conBoton,
      );

      // Se desmarca «Simular».
      await _tocar(tester, find.text('Simular'));
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );

      await _tocar(tester, _botonAplicar().first);
      expect(
        find.text('Aplicar en SAP real'),
        findsNWidgets(2),
      ); // titulo y boton
      expect(
        find.textContaining('Esto escribirá el tipo en SAP REAL'),
        findsOneWidget,
      );
      expect(
        find.textContaining('IMPEXPAP, ESPPAPEL y PRODUCTIVA PAPEL'),
        findsWidgets,
      );
      // Cancelar no llama a nada.
      await _tocar(tester, find.text('Cancelar'));
      expect(repo.llamadas.where((l) => l.startsWith('aplicar')), isEmpty);

      await _tocar(tester, _botonAplicar().first);
      await _tocar(
        tester,
        find.widgetWithText(FilledButton, 'Aplicar en SAP real'),
      );
      expect(repo.llamadas, contains('aplicar:201:false'));
      // Mientras tarda: progreso a la vista, el resto sigue usable y no se puede
      // empezar otra propuesta.
      expect(find.text('Aplicando…'), findsOneWidget);
      expect(
        find.textContaining('Puede tardar varios minutos'),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsWidgets);
      final otro = tester.widget<FilledButton>(_botonAplicar().last);
      expect(otro.onPressed, isNull);
      _sinErrores(tester, 'aplicando');

      repo.esperaAplicar!.complete();
      await _esperar(tester);
      _sinErrores(tester, 'aplicado');
      expect(find.text('Aplicado'), findsWidgets);
      // Lo aplicado sale de la lista de pendientes.
      expect(repo.llamadas.where((l) => l == 'pendientes'), hasLength(2));
      expect(find.text('Propuesta #201'), findsNothing);
      expect(find.text('Propuesta #202'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('los errores por empresa se cuentan y se marcan', (
      tester,
    ) async {
      final repo = _RepoFalso()..erroresEmpresa = 2;
      await _montar(tester, repo, _seccionAplicar(800), 800, quien: _conBoton);
      await _tocar(tester, _botonAplicar().first);
      _sinErrores(tester, 'con errores');
      expect(
        find.text('ESPPAPEL: 9 escritos, 6 ya estaban, 2 errores'),
        findsNWidgets(2),
      );
      expect(find.text('1 aplicado · 1 fallido'), findsOneWidget);
      expect(find.text('Con errores'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('un error del servidor (400 o 403) se queda visible', (
      tester,
    ) async {
      final repo =
          _RepoFalso()
            ..errorAlAplicar =
                'SAP primero: falta el tipo en la empresa ESPPAPEL.';
      await _montar(tester, repo, _seccionAplicar(800), 800, quien: _conBoton);
      await _tocar(tester, _botonAplicar().first);
      _sinErrores(tester, 'error al aplicar');
      expect(find.textContaining('SAP primero: falta el tipo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(find.textContaining('SAP primero: falta el tipo'), findsOneWidget);
      // Y se puede volver a intentar.
      expect(_botonAplicar(), findsNWidgets(2));
      await _tocar(tester, find.byTooltip('Descartar el aviso'));
      expect(find.textContaining('SAP primero'), findsNothing);
    });

    testWidgets(
      'sin el permiso se ven los pendientes pero no se puede aplicar',
      (tester) async {
        await _montar(
          tester,
          _RepoFalso(),
          _seccionAplicar(1400),
          1400,
          quien: _sinBoton,
        );
        _sinErrores(tester, 'sin permiso');
        expect(find.text('Propuesta #201'), findsOneWidget);
        expect(_botonAplicar(), findsNothing);
        expect(find.byType(CheckboxListTile), findsNothing);
        expect(
          find.textContaining('hace falta el permiso «btnTipoAplicar»'),
          findsOneWidget,
        );
      },
    );

    testWidgets('el administrador aplica aunque el boton no este asignado', (
      tester,
    ) async {
      await _montar(
        tester,
        _RepoFalso(),
        _seccionAplicar(800),
        800,
        quien: _admin,
      );
      expect(_botonAplicar(), findsNWidgets(2));
    });

    testWidgets('sin cambios pendientes lo dice', (tester) async {
      final repo = _RepoFalso()..pendientes = const [];
      await _montar(tester, repo, _seccionAplicar(360), 360, quien: _conBoton);
      _sinErrores(tester, 'vacio');
      expect(find.text('No hay cambios de tipo por aplicar'), findsOneWidget);
      expect(_botonAplicar(), findsNothing);
    });
  });

  group('Modelos de tpr_propuestaTipo', () {
    final json = <String, dynamic>{
      'idPropuestaTipo': 7,
      'idPropuesta': '101',
      'idGrpFamiliaSap': 8,
      'gramaje': '115,5',
      'idTipoActual': 5,
      'idTipoNuevo': 1,
      'escenarioOrigen': 'Prueba 1',
      'candadoResultado': null,
      'conPerdida': 1,
      'estado': 0,
      'resultadoSap': 'IMPEXPAP: 12 escritos',
      'audUsuario': 12,
      'audFecha': '2026-12-02T10:00:00',
      'aplicadoPor': null,
      'aplicadoFecha': 1796205600000,
    };

    test('JSON -> model -> entity -> model -> JSON', () {
      final modelo = PropuestaTipoModel.fromJson(json);
      final e = modelo.toEntity();
      expect(e.idPropuestaTipo, BigInt.from(7));
      expect(e.idPropuesta, BigInt.from(101));
      expect(e.gramaje, 115.5);
      expect(e.idTipoActual, BigInt.from(5));
      expect(e.idTipoNuevo, BigInt.one);
      expect(e.candadoResultado, '');
      expect(e.conPerdida, isTrue);
      expect(e.estaIncluido, isTrue);
      expect(e.resultadoSap, 'IMPEXPAP: 12 escritos');
      expect(e.audFecha, DateTime(2026, 12, 2, 10));
      expect(e.aplicadoPor, BigInt.zero);
      expect(e.aplicadoFecha, isNotNull);

      final salida = PropuestaTipoModel.fromEntity(e).toJson();
      expect(salida['idPropuestaTipo'], 7);
      expect(salida['idPropuesta'], 101);
      expect(salida['idGrpFamiliaSap'], 8);
      expect(salida['gramaje'], 115.5);
      expect(salida['idTipoActual'], 5);
      expect(salida['idTipoNuevo'], 1);
      expect(salida['escenarioOrigen'], 'Prueba 1');
      expect(salida['conPerdida'], true);
      expect(salida['estado'], 0);
      // La auditoria la sella el servidor: no viaja.
      expect(salida.containsKey('audUsuario'), isFalse);
      expect(salida.containsKey('audFecha'), isFalse);
    });

    test('el listado trae nombres, conteos y el estado en texto', () {
      final l =
          PropuestaTipoListadoModel.fromJson({
            ...json,
            'grpFam': 'Couche',
            'tipoActual': 'MEDIANO A',
            'tipoNuevo': 'LIVIANO',
            'estadoTexto': 'Incluido',
            'idGramajeTipo': 3,
            'articulos': 32,
            'familias': 6,
            'propuestaAprobada': true,
          }).toEntity();
      expect(l.grpFam, 'Couche');
      expect(l.cambioTexto, 'MEDIANO A pasa a LIVIANO');
      expect(l.gramajeLegible, '115,5');
      expect(l.articulos, 32);
      expect(l.familias, 6);
      expect(l.propuestaAprobada, isTrue);
      expect(l.estadoLegible, 'Incluido');
      final vuelta = PropuestaTipoListadoModel.fromEntity(l).toJson();
      expect(vuelta['grpFam'], 'Couche');
      expect(vuelta['propuestaAprobada'], true);
      expect(vuelta['idGramajeTipo'], 3);
      // Sin el texto del estado, sale el del codigo.
      expect(
        PropuestaTipoListadoModel.fromJson({
          'estado': 1,
        }).toEntity().estadoLegible,
        'Aplicado',
      );
    });

    test('el cruce deja la familia vacia en null', () {
      final c =
          CruceEscenarioModel.fromJson({
            'idGrpFamiliaSap': 8,
            'grpFam': 'Couche',
            'gramaje': 115,
            'tipoReal': 'MEDIANO A',
            'tipoEscenario': 'LIVIANO',
            'codigoFamilia': null,
            'articulos': 2,
            'propuestasAbiertas': '1',
          }).toEntity();
      expect(c.codigoFamilia, isNull);
      expect(c.propuestasAbiertas, 1);
      expect(
        CruceEscenarioModel.fromEntity(c).toJson()['codigoFamilia'],
        isNull,
      );
    });

    test('el resultado de aplicar lee las empresas (numeros o listas)', () {
      final r =
          ResultadoAplicarTipoModel.fromJson({
            'simulado': true,
            'aplicados': 1,
            'fallidos': 1,
            'detalle': [
              {
                'idPropuestaTipo': 7,
                'grpFam': 'Couche',
                'gramaje': 115,
                'estado': 'Aplicado',
                'mensaje': null,
                'empresas': [
                  {
                    'empresa': 'IMPEXPAP',
                    'escritos': 12,
                    'yaEstaban': 3,
                    'errores': 0,
                  },
                  {
                    'empresa': 'ESPPAPEL',
                    'escritos': '9',
                    'yaEstaban': 0,
                    'errores': ['No existe el articulo A-1', 'Sin sesion'],
                  },
                ],
              },
            ],
          }).toEntity();
      expect(r.simulado, isTrue);
      expect(r.aplicados, 1);
      expect(r.fallidos, 1);
      expect(r.detalle.single.mensaje, '');
      expect(r.detalle.single.empresas.first.yaEstaban, 3);
      expect(r.detalle.single.empresas.last.escritos, 9);
      expect(r.detalle.single.empresas.last.errores, 2);
      // Sin detalle no falla.
      expect(
        ResultadoAplicarTipoModel.fromJson({}).toEntity().detalle,
        isEmpty,
      );
    });
  });

  group('Aprobar una propuesta con cambios de tipo', () {
    const conPermisoTipo = _Quien('ROLE_LIM', {
      'btnAprobar',
      AppConstants.botonAplicarTipo,
    });
    const sinPermisoTipo = _Quien('ROLE_LIM', {'btnAprobar'});

    List<PropuestaTipoListadoEntity> dos() => [
      _cambio(41, 301, 'Couche', 115, 'MEDIANO A', 'LIVIANO'),
      _cambio(
        42,
        301,
        'Papel Bond Blanco',
        70,
        'LIVIANO',
        'MEDIANO B',
        conPerdida: true,
        candado: 'Hay 2 listas con el precio por debajo del costo.',
      ),
    ];

    /// El repositorio con UNA propuesta En Espera (por familia).
    _RepoFalso repoCon({bool cambiosDeTipo = true}) {
      final r =
          _RepoFalso()
            ..propuestas = [
              _fila(301, 1, 'Reprecio de diciembre', 'En Espera'),
            ];
      if (cambiosDeTipo) {
        r.cambios[301] = dos();
        // Lo que el servidor aplicaria al aprobar.
        r.pendientes = dos();
      }
      return r;
    }

    Finder botonAprobar() => find.byTooltip(
      'Aprobar: los precios propuestos pasan a ser los vigentes',
    );

    Future<void> abrirDesdeElListado(
      WidgetTester tester,
      _RepoFalso repo, {
      _Quien quien = conPermisoTipo,
    }) async {
      await _montar(
        tester,
        repo,
        const PropuestasScreen(),
        1400,
        alto: 1000,
        quien: quien,
      );
      await _tocar(tester, botonAprobar());
    }

    Finder confirmar() => find.text('Aprobar y aplicar a SAP');

    testWidgets(
      'con cambios de tipo, aprobar abre el dialogo con la informacion',
      (tester) async {
        final repo = repoCon();
        await abrirDesdeElListado(tester, repo);
        _sinErrores(tester, 'dialogo abierto');

        expect(find.text('Aprobar la propuesta #301'), findsOneWidget);
        expect(
          find.text('Los cambios de tipo de esta propuesta'),
          findsOneWidget,
        );
        // El detalle de la seccion de aplicar: cambio, articulos, familias, candado.
        expect(find.text('MEDIANO A pasa a LIVIANO'), findsOneWidget);
        expect(find.text('LIVIANO pasa a MEDIANO B'), findsOneWidget);
        expect(find.text('Con pérdida'), findsOneWidget);
        expect(find.textContaining('por debajo del costo'), findsOneWidget);
        // El aviso claro de SAP real y de los precios.
        expect(find.textContaining('SAP REAL'), findsOneWidget);
        expect(
          find.textContaining('IMPEXPAP, ESPPAPEL y PRODUCTIVA PAPEL'),
          findsOneWidget,
        );
        expect(
          find.textContaining('precios de venta vigentes de toda la empresa'),
          findsOneWidget,
        );
        // Sin casilla de simular: la confirmacion es el dialogo.
        expect(find.text('Simular'), findsNothing);
        expect(find.byType(CheckboxListTile), findsNothing);
        expect(confirmar(), findsOneWidget);
        // Nada se llamo todavia.
        expect(
          repo.llamadas.where(
            (l) => l.startsWith('resolver') || l.startsWith('aplicar'),
          ),
          isEmpty,
        );

        await _tocar(tester, find.text('Cancelar'));
        expect(find.text('Aprobar la propuesta #301'), findsNothing);
        expect(
          repo.llamadas.where(
            (l) => l.startsWith('resolver') || l.startsWith('aplicar'),
          ),
          isEmpty,
        );
      },
    );

    testWidgets(
      'confirmar aprueba y despues aplica sin simular, con progreso',
      (tester) async {
        final repo =
            repoCon()
              ..esperaResolver = Completer<void>()
              ..esperaAplicar = Completer<void>();
        await abrirDesdeElListado(tester, repo);

        await _tocar(tester, confirmar());
        // Paso 1 en curso: aprobando; todavia no se aplica el tipo.
        expect(find.textContaining('Aprobando propuesta…'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsWidgets);
        expect(repo.llamadas, contains('resolver:301:1'));
        expect(repo.llamadas.where((l) => l.startsWith('aplicar')), isEmpty);
        // Sin botones mientras trabaja.
        expect(confirmar(), findsNothing);

        repo.esperaResolver!.complete();
        await _esperar(tester);
        // Paso 2 en curso: SAP.
        expect(find.textContaining('Aplicando tipo en SAP…'), findsOneWidget);
        expect(repo.llamadas, contains('aplicar:301:false'));
        expect(
          repo.llamadas.indexOf('resolver:301:1') <
              repo.llamadas.indexOf('aplicar:301:false'),
          isTrue,
          reason: 'primero se aprueba y despues se aplica el tipo',
        );
        _sinErrores(tester, 'aplicando');

        repo.esperaAplicar!.complete();
        await _esperar(tester);
        _sinErrores(tester, 'terminado');
        expect(
          find.text('Propuesta #301 aprobada y precios aplicados.'),
          findsOneWidget,
        );
        expect(find.text('Tipo cambiado en SAP y en Bosque'), findsOneWidget);
        expect(
          find.text(
            'IMPEXPAP: 12 escritos, 3 ya estaban, 0 errores',
            skipOffstage: false,
          ),
          findsWidgets,
        );
        expect(find.text('Reintentar aplicar tipo'), findsNothing);
        // Una sola vez cada cosa, y el listado se vuelve a leer.
        expect(
          repo.llamadas.where((l) => l.startsWith('resolver')),
          hasLength(1),
        );
        expect(
          repo.llamadas.where((l) => l.startsWith('aplicar')),
          hasLength(1),
        );
        expect(
          repo.llamadas.where((l) => l == 'propuestas').length,
          greaterThan(1),
        );
        await _tocar(tester, find.widgetWithText(FilledButton, 'Cerrar'));
        expect(find.text('Aprobar la propuesta #301'), findsNothing);
        await tester.pump(const Duration(seconds: 8));
      },
    );

    testWidgets(
      'si la aprobacion falla no se aplica nada y se puede reintentar',
      (tester) async {
        final repo =
            repoCon()
              ..errorAlResolver = 'No tiene el boton btnAprobar asignado.';
        await abrirDesdeElListado(tester, repo);

        await _tocar(tester, confirmar());
        _sinErrores(tester, 'aprobacion fallida');
        expect(
          find.textContaining(
            'No se pudo aprobar la propuesta. No se aplicó nada',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('No tiene el boton btnAprobar asignado.'),
          findsOneWidget,
        );
        // NO se llama a aplicar.
        expect(repo.llamadas.where((l) => l.startsWith('aplicar')), isEmpty);
        // Queda en la confirmacion: se puede volver a intentar.
        expect(confirmar(), findsOneWidget);
        await tester.pump(const Duration(seconds: 30));
        expect(
          find.textContaining('No tiene el boton btnAprobar asignado.'),
          findsOneWidget,
        );

        repo.errorAlResolver = null;
        await _tocar(tester, confirmar());
        await _esperar(tester);
        expect(
          repo.llamadas.where((l) => l.startsWith('resolver')),
          hasLength(2),
        );
        expect(
          repo.llamadas.where((l) => l.startsWith('aplicar')),
          hasLength(1),
        );
        expect(
          find.text('Propuesta #301 aprobada y precios aplicados.'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 8));
      },
    );

    testWidgets('si falla el tipo, avisa que YA quedo aprobada y deja reintentar', (
      tester,
    ) async {
      final repo =
          repoCon()
            ..errorAlAplicar =
                'SAP primero: falta el tipo en la empresa ESPPAPEL.';
      await abrirDesdeElListado(tester, repo);

      await _tocar(tester, confirmar());
      await _esperar(tester);
      _sinErrores(tester, 'tipo fallido');

      // La aprobacion y los precios no se deshacen: se dice con todas las letras.
      expect(
        find.textContaining(
          'La propuesta #301 YA quedó aprobada y sus precios ya están aplicados',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'El tipo NO se aplicó y quedó pendiente: SAP primero: falta el tipo en la empresa ESPPAPEL.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('avise a Sistemas'), findsWidgets);
      expect(find.text('Reintentar aplicar tipo'), findsOneWidget);
      expect(
        find.text('Propuesta #301 aprobada y precios aplicados.'),
        findsNothing,
      );
      // El mensaje sigue ahi pasado un buen rato.
      await tester.pump(const Duration(seconds: 30));
      expect(
        find.textContaining('falta el tipo en la empresa ESPPAPEL'),
        findsOneWidget,
      );

      // Reintentar solo repite el tipo: no vuelve a aprobar.
      repo.errorAlAplicar = null;
      await _tocar(tester, find.text('Reintentar aplicar tipo'));
      await _esperar(tester);
      _sinErrores(tester, 'reintento');
      expect(
        repo.llamadas.where((l) => l.startsWith('resolver')),
        hasLength(1),
      );
      expect(
        repo.llamadas.where((l) => l == 'aplicar:301:false'),
        hasLength(2),
      );
      expect(
        find.text('Propuesta #301 aprobada y precios aplicados.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar aplicar tipo'), findsNothing);
      expect(find.text('Tipo cambiado en SAP y en Bosque'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets(
      'sin permiso de aplicar tipo solo aprueba y el tipo queda pendiente',
      (tester) async {
        final repo = repoCon();
        await abrirDesdeElListado(tester, repo, quien: sinPermisoTipo);

        // La misma informacion, pero el boton dice lo que pasa.
        expect(find.text('MEDIANO A pasa a LIVIANO'), findsOneWidget);
        expect(find.text('Aprobar y aplicar a SAP'), findsNothing);
        expect(find.textContaining('falta el permiso'), findsOneWidget);
        expect(find.textContaining('SAP REAL'), findsNothing);

        await _tocar(tester, find.text('Aprobar (el tipo quedará pendiente)'));
        await _esperar(tester);
        _sinErrores(tester, 'solo aprueba');
        expect(
          repo.llamadas.where((l) => l.startsWith('resolver')),
          hasLength(1),
        );
        expect(repo.llamadas.where((l) => l.startsWith('aplicar')), isEmpty);
        expect(
          find.text('Propuesta #301 aprobada y precios aplicados.'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'El tipo quedó pendiente: alguien con el permiso',
          ),
          findsOneWidget,
        );
        expect(find.text('Reintentar aplicar tipo'), findsNothing);
        await tester.pump(const Duration(seconds: 8));
      },
    );

    testWidgets('sin cambios de tipo el flujo de aprobar es el de siempre', (
      tester,
    ) async {
      final repo = repoCon(cambiosDeTipo: false);
      await abrirDesdeElListado(tester, repo);
      _sinErrores(tester, 'dialogo de siempre');

      // El dialogo de hoy: con su casilla y su boton "Aprobar".
      expect(find.text('Aprobar la propuesta #301'), findsOneWidget);
      expect(
        find.text('Entiendo que esto cambia los precios de venta vigentes'),
        findsOneWidget,
      );
      expect(confirmar(), findsNothing);
      expect(find.text('Los cambios de tipo de esta propuesta'), findsNothing);

      await _tocar(
        tester,
        find.text('Entiendo que esto cambia los precios de venta vigentes'),
      );
      await _tocar(tester, find.widgetWithText(FilledButton, 'Aprobar'));
      await _esperar(tester);
      expect(repo.llamadas, contains('resolver:301:1'));
      expect(repo.llamadas.where((l) => l.startsWith('aplicar')), isEmpty);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets(
      'los cambios ya aplicados no cuentan: se aprueba como siempre',
      (tester) async {
        final repo = repoCon(cambiosDeTipo: false);
        repo.cambios[301] = [
          _cambio(41, 301, 'Couche', 115, 'MEDIANO A', 'LIVIANO', estado: 1),
        ];
        await abrirDesdeElListado(tester, repo);
        expect(confirmar(), findsNothing);
        expect(
          find.text('Entiendo que esto cambia los precios de venta vigentes'),
          findsOneWidget,
        );
      },
    );

    // El dialogo suelto, para dibujarlo en cada ancho y en cada estado.
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets(
        'se dibuja a ${ancho.toInt()} px en cada paso sin desbordes',
        (tester) async {
          final repo =
              repoCon()
                ..errorAlAplicar =
                    'SAP primero: falta el tipo en la empresa ESPPAPEL.';
          final fila = PropuestaEnAutorizacion.desdeFila(
            repo.propuestas.single,
          );
          await _montar(
            tester,
            repo,
            Center(
              child: Builder(
                builder:
                    (context) => FilledButton(
                      onPressed:
                          () => abrirAprobarConTipo(
                            context,
                            fila: fila,
                            cambios: dos(),
                            puedeAplicar: true,
                          ),
                      child: const Text('Abrir'),
                    ),
              ),
            ),
            ancho,
            alto: 900,
            quien: conPermisoTipo,
          );
          await _tocar(tester, find.text('Abrir'));
          _sinErrores(tester, 'confirmacion a $ancho');
          expect(
            find.byType(BottomSheet),
            ancho < 600 ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(Dialog),
            ancho < 600 ? findsNothing : findsOneWidget,
          );
          expect(find.text('Aprobar y aplicar a SAP'), findsOneWidget);
          expect(find.textContaining('SAP REAL'), findsOneWidget);

          // El tipo falla: aprobada, tipo pendiente y reintento.
          await _tocar(tester, find.text('Aprobar y aplicar a SAP'));
          await _esperar(tester);
          _sinErrores(tester, 'tipo fallido a $ancho');
          expect(find.textContaining('YA quedó aprobada'), findsOneWidget);
          expect(find.text('Reintentar aplicar tipo'), findsOneWidget);

          // Y el reintento sale bien.
          repo.errorAlAplicar = null;
          await _tocar(tester, find.text('Reintentar aplicar tipo'));
          await _esperar(tester);
          _sinErrores(tester, 'resultado a $ancho');
          expect(find.text('Tipo cambiado en SAP y en Bosque'), findsOneWidget);
          expect(
            find.text(
              'ESPPAPEL: 9 escritos, 6 ya estaban, 0 errores',
              skipOffstage: false,
            ),
            findsWidgets,
          );
          await tester.pump(const Duration(seconds: 8));
        },
      );
    }
  });

  // Capturas

  final capturar = Platform.environment['CAPTURA'] != null;
  const salida = 'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas';

  Future<void> tomar(
    WidgetTester tester,
    String nombre,
    Future<void> Function(GlobalKey clave) montar,
    Future<void> Function() preparar,
  ) async {
    final clave = GlobalKey();
    await montar(clave);
    await preparar();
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
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }

  for (final (ancho, alto) in const [(360.0, 2600.0), (1400.0, 1900.0)]) {
    final n = ancho.toInt();
    testWidgets('Captura escenario $n', skip: !capturar, (tester) async {
      await tomar(
        tester,
        'propuesta_tipo_escenario_$n',
        (clave) => _montar(
          tester,
          _RepoFalso(),
          const EscenarioTipoScreen(),
          ancho,
          alto: alto,
          clave: clave,
        ),
        () => _elegirEscenario(tester, 'Prueba 1'),
      );
    });
    testWidgets('Captura armado con la nota $n', skip: !capturar, (
      tester,
    ) async {
      await tomar(
        tester,
        'propuesta_tipo_armado_$n',
        (clave) => _montar(
          tester,
          _RepoFalso(),
          const EscenarioTipoScreen(),
          ancho,
          alto: ancho < 600 ? 780 : 900,
          clave: clave,
        ),
        () async {
          await _elegirEscenario(tester, 'Prueba 1');
          await _tocar(tester, _botonArmar(ancho));
        },
      );
    });
    testWidgets('Captura armado con el error de incluir $n', skip: !capturar, (
      tester,
    ) async {
      final repo =
          _RepoFalso()
            ..errorAlIncluir =
                'El gramaje 115 de Couche ya esta incluido en la propuesta 90.';
      await tomar(
        tester,
        'propuesta_tipo_armado_error_$n',
        (clave) => _montar(
          tester,
          repo,
          const EscenarioTipoScreen(),
          ancho,
          alto: ancho < 600 ? 780 : 900,
          clave: clave,
        ),
        () async {
          await _elegirEscenario(tester, 'Prueba 1');
          await _tocar(tester, _botonArmar(ancho));
          final n = ProviderScope.containerOf(
            tester.element(find.byType(ArmadoPropuestaScreen)),
          ).read(armadoProvider.notifier);
          n.fijarTitulo('Reprecio Couche');
          n.fijarObs('Con los cambios de tipo del escenario');
          await n.guardarFamilias({8305: 900});
          await _esperar(tester);
        },
      );
    });
    testWidgets('Captura armado familias del escenario $n', skip: !capturar, (
      tester,
    ) async {
      await tomar(
        tester,
        'propuesta_tipo_armado_familias_$n',
        (clave) => _montar(
          tester,
          _RepoFalso(),
          const EscenarioTipoScreen(),
          ancho,
          alto: ancho < 600 ? 1500 : 1000,
          clave: clave,
        ),
        () async {
          await _elegirEscenario(tester, 'Prueba 1');
          await _tocar(tester, _botonArmar(ancho));
          ProviderScope.containerOf(
            tester.element(find.byType(ArmadoPropuestaScreen)),
          ).read(armadoProvider.notifier).irA(PasoArmado.contenido);
          await _esperar(tester);
          await _esperar(tester);
        },
      );
    });
    testWidgets('Captura armado familias todas $n', skip: !capturar, (
      tester,
    ) async {
      await tomar(
        tester,
        'propuesta_tipo_armado_familias_todas_$n',
        (clave) => _montar(
          tester,
          _RepoFalso(),
          const EscenarioTipoScreen(),
          ancho,
          alto: ancho < 600 ? 1700 : 1000,
          clave: clave,
        ),
        () async {
          await _elegirEscenario(tester, 'Prueba 1');
          await _tocar(tester, _botonArmar(ancho));
          ProviderScope.containerOf(
            tester.element(find.byType(ArmadoPropuestaScreen)),
          ).read(armadoProvider.notifier).irA(PasoArmado.contenido);
          await _esperar(tester);
          await _esperar(tester);
          // Chip apagado: todas, con las del escenario arriba.
          await _tocar(
            tester,
            find.widgetWithText(FilterChip, 'Solo las del escenario (3)'),
          );
        },
      );
    });
    testWidgets('Captura aprobar con tipo $n', skip: !capturar, (tester) async {
      final repo =
          _RepoFalso()
            ..propuestas = [
              _fila(301, 1, 'Reprecio de diciembre', 'En Espera'),
            ];
      final fila = PropuestaEnAutorizacion.desdeFila(repo.propuestas.single);
      final cambios = [
        _cambio(41, 301, 'Couche', 115, 'MEDIANO A', 'LIVIANO'),
        _cambio(
          42,
          301,
          'Papel Bond Blanco',
          70,
          'LIVIANO',
          'MEDIANO B',
          conPerdida: true,
          candado: 'Hay 2 listas con el precio por debajo del costo.',
        ),
      ];
      await tomar(
        tester,
        'propuesta_tipo_aprobar_$n',
        (clave) => _montar(
          tester,
          repo,
          Center(
            child: Builder(
              builder:
                  (context) => FilledButton(
                    onPressed:
                        () => abrirAprobarConTipo(
                          context,
                          fila: fila,
                          cambios: cambios,
                          puedeAplicar: true,
                        ),
                    child: const Text('Abrir'),
                  ),
            ),
          ),
          ancho,
          alto: ancho < 600 ? 900 : 1000,
          clave: clave,
        ),
        () => _tocar(tester, find.text('Abrir')),
      );
    });
    testWidgets('Captura aprobar con tipo fallido $n', skip: !capturar, (
      tester,
    ) async {
      final repo =
          _RepoFalso()
            ..propuestas = [_fila(301, 1, 'Reprecio de diciembre', 'En Espera')]
            ..errorAlAplicar =
                'SAP primero: falta el tipo en la empresa ESPPAPEL.';
      final fila = PropuestaEnAutorizacion.desdeFila(repo.propuestas.single);
      final cambios = [_cambio(41, 301, 'Couche', 115, 'MEDIANO A', 'LIVIANO')];
      await tomar(
        tester,
        'propuesta_tipo_aprobar_fallo_$n',
        (clave) => _montar(
          tester,
          repo,
          Center(
            child: Builder(
              builder:
                  (context) => FilledButton(
                    onPressed:
                        () => abrirAprobarConTipo(
                          context,
                          fila: fila,
                          cambios: cambios,
                          puedeAplicar: true,
                        ),
                    child: const Text('Abrir'),
                  ),
            ),
          ),
          ancho,
          alto: ancho < 600 ? 900 : 1000,
          clave: clave,
        ),
        () async {
          await _tocar(tester, find.text('Abrir'));
          await _tocar(tester, find.text('Aprobar y aplicar a SAP'));
          await _esperar(tester);
        },
      );
    });
    testWidgets('Captura cambios en la propuesta $n', skip: !capturar, (
      tester,
    ) async {
      await tomar(
        tester,
        'propuesta_tipo_cambios_$n',
        (clave) => _montar(
          tester,
          _RepoFalso()
            ..cambios[101] = [
              _cambio(7, 101, 'Couche', 115, 'MEDIANO A', 'LIVIANO'),
              _cambio(
                8,
                101,
                'Papel Bond Blanco',
                70,
                'LIVIANO',
                'MEDIANO B',
                conPerdida: true,
                candado: 'Hay 2 listas con el precio por debajo del costo.',
              ),
            ],
          _seccionPropuesta(101),
          ancho,
          alto: ancho < 600 ? 900 : 480,
          clave: clave,
        ),
        () async {},
      );
    });
    testWidgets('Captura aplicar $n', skip: !capturar, (tester) async {
      await tomar(
        tester,
        'propuesta_tipo_aplicar_$n',
        (clave) => _montar(
          tester,
          _RepoFalso()..erroresEmpresa = 1,
          _seccionAplicar(ancho),
          ancho,
          alto: ancho < 600 ? 2200 : 1300,
          clave: clave,
          quien: _conBoton,
        ),
        () => _tocar(tester, _botonAplicar().first),
      );
    });
  }
  testWidgets('Captura aplicar 800', skip: !capturar, (tester) async {
    await tomar(
      tester,
      'propuesta_tipo_aplicar_800',
      (clave) => _montar(
        tester,
        _RepoFalso(),
        _seccionAplicar(800),
        800,
        alto: 1500,
        clave: clave,
        quien: _conBoton,
      ),
      () => _tocar(tester, _botonAplicar().first),
    );
  });
  testWidgets('Captura aplicar 1400 oscuro', skip: !capturar, (tester) async {
    await tomar(
      tester,
      'propuesta_tipo_aplicar_1400_oscuro',
      (clave) => _montar(
        tester,
        _RepoFalso(),
        _seccionAplicar(1400),
        1400,
        alto: 1300,
        clave: clave,
        oscuro: true,
        quien: _conBoton,
      ),
      () => _tocar(tester, _botonAplicar().first),
    );
  });
}
