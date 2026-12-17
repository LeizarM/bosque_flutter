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
import 'package:bosque_flutter/core/state/button_permissions_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/config_sap_model.dart';
import 'package:bosque_flutter/data/models/propuesta_tipo_model.dart';
import 'package:bosque_flutter/domain/entities/config_sap_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';
import 'package:bosque_flutter/presentation/widgets/precios/dialogo_aprobar_con_tipo.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_en_autorizacion.dart';
import 'package:bosque_flutter/presentation/widgets/precios/seccion_aplicar_tipo.dart';
import 'package:bosque_flutter/presentation/widgets/precios/seccion_config_sap.dart';

/// Configuracion del cambio de tipo en SAP (tpr_configSap): la tarjeta de
/// Parametros de precios, los avisos de aplicar y de aprobar que dependen del
/// ambiente (PRUEBA o PRODUCCION) y los models. Repositorio falso.

ConfigSapEntity _c(String clave, String valor) => ConfigSapEntity(
  clave: clave,
  valor: valor,
  descripcion: '',
  audUsuario: BigInt.one,
);

PropuestaTipoListadoEntity _cambio(int id, int propuesta) =>
    PropuestaTipoListadoEntity(
      idPropuestaTipo: BigInt.from(id),
      idPropuesta: BigInt.from(propuesta),
      idGrpFamiliaSap: BigInt.from(8),
      grpFam: 'Couche',
      gramaje: 115,
      idTipoActual: BigInt.one,
      tipoActual: 'MEDIANO A',
      idTipoNuevo: BigInt.two,
      tipoNuevo: 'LIVIANO',
      escenarioOrigen: 'Prueba 1',
      candadoResultado: 'El costo real queda por debajo del precio.',
      conPerdida: false,
      estado: 0,
      estadoTexto: 'Incluido',
      resultadoSap: '',
      idGramajeTipo: BigInt.from(id),
      articulos: 32,
      familias: 6,
      propuestaAprobada: true,
      audUsuario: BigInt.one,
      aplicadoPor: BigInt.zero,
    );

class _Repo implements PreciosRepository {
  final llamadas = <String>[];

  /// Lo que guardo: {clave, valor}.
  final guardados = <({String clave, String valor})>[];

  List<ConfigSapEntity> config = [
    _c(ConfigSapEntity.claveAmbiente, 'PRUEBA'),
    _c(ConfigSapEntity.claveCampo, 'ShipType'),
  ];

  /// Si no es null, leer la configuracion falla con este mensaje.
  String? errorCarga;

  /// Si no es null, guardar responde 400 (o 403) con este mensaje.
  String? errorGuardar;

  List<PropuestaTipoListadoEntity> pendientes = [
    _cambio(31, 201),
    _cambio(32, 201),
  ];

  @override
  dynamic noSuchMethod(Invocation i) => Future<BigInt>.value(BigInt.one);

  @override
  Future<List<ConfigSapEntity>> obtenerConfigSap() async {
    llamadas.add('config');
    if (errorCarga != null) throw Exception(errorCarga);
    return config;
  }

  @override
  Future<BigInt> guardarConfigSap({
    required String clave,
    required String valor,
  }) async {
    llamadas.add('guardar:$clave:$valor');
    if (errorGuardar != null) throw Exception(errorGuardar);
    guardados.add((clave: clave, valor: valor));
    config = [
      for (final c in config)
        if (c.clave == clave) _c(clave, valor) else c,
    ];
    return BigInt.one;
  }

  @override
  Future<List<PropuestaTipoListadoEntity>>
  obtenerCambiosTipoPendientes() async => pendientes;

  @override
  Future<BigInt> resolverPropuesta({
    required BigInt idPropuesta,
    required int esAprobada,
  }) async {
    llamadas.add('resolver:$idPropuesta:$esAprobada');
    return BigInt.one;
  }

  @override
  Future<ResultadoAplicarTipoEntity> aplicarCambiosTipo({
    required BigInt idPropuesta,
    required bool simular,
  }) async {
    llamadas.add('aplicar:$idPropuesta:$simular');
    // El servidor dice el ambiente que uso, tambien al simular.
    final ambiente =
        config
            .where((c) => c.clave == ConfigSapEntity.claveAmbiente)
            .map((c) => c.valor)
            .firstOrNull ??
        'PRODUCCION';
    return ResultadoAplicarTipoEntity(
      simulado: simular,
      aplicados: 2,
      fallidos: 0,
      ambiente: ambiente,
      detalle: [
        for (final c in pendientes.where((c) => c.idPropuesta == idPropuesta))
          DetalleAplicarEntity(
            idPropuestaTipo: c.idPropuestaTipo,
            grpFam: c.grpFam,
            gramaje: c.gramaje,
            estado: 'Aplicado',
            mensaje: '',
            empresas: const [
              EmpresaAplicarEntity(
                empresa: 'IMPEXPAP',
                escritos: 12,
                yaEstaban: 3,
                errores: 0,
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
const _comun = _Quien('ROLE_LIM', {AppConstants.botonAplicarTipo});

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

Future<void> _montar(
  WidgetTester tester,
  _Repo repo,
  Widget pantalla,
  double ancho, {
  _Quien quien = _admin,
  double alto = 1000,
  GlobalKey? clave,
}) async {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final app = ProviderScope(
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
      theme: AppTheme(isDarkMode: false).getTheme(),
      builder:
          (context, child) => ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: ResponsiveUtilsBosque.breakpoints,
          ),
      home: Scaffold(body: pantalla),
    ),
  );
  await tester.pumpWidget(
    clave == null ? app : RepaintBoundary(key: clave, child: app),
  );
  await _esperar(tester);
}

Widget _tarjeta(double ancho) => SingleChildScrollView(
  padding: const EdgeInsets.all(Esp.m),
  child: SeccionConfigSap(aire: Aire.de(ancho)),
);

Widget _aplicar(double ancho) => SingleChildScrollView(
  padding: const EdgeInsets.all(Esp.m),
  child: SeccionAplicarTipo(aire: Aire.de(ancho)),
);

Finder _boton(String texto) => find.ancestor(
  of: find.text(texto),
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

  group('La tarjeta "Cambio de tipo en SAP"', () {
    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets('se dibuja a ${ancho.toInt()} px sin desbordes', (
        tester,
      ) async {
        final repo = _Repo();
        await _montar(tester, repo, _tarjeta(ancho), ancho);
        _sinErrores(tester, 'primer dibujo');

        expect(find.text('Cambio de tipo en SAP'), findsOneWidget);
        // El ambiente, en grande, y el campo.
        expect(find.text('PRUEBA'), findsOneWidget);
        expect(
          find.text('SAP de prueba: Aplicar no toca el SAP real.'),
          findsOneWidget,
        );
        expect(find.text('ShipType'), findsWidgets);
        // El administrador ve los controles.
        expect(find.byType(SegmentedButton<String>), findsOneWidget);
        expect(find.text('Guardar'), findsOneWidget);
        expect(find.textContaining('Solo un administrador'), findsNothing);

        // Y en PRODUCCION el cartel dice que es el SAP real.
        repo.config = [
          _c(ConfigSapEntity.claveAmbiente, 'PRODUCCION'),
          _c(ConfigSapEntity.claveCampo, 'ShipType'),
        ];
        await _tocar(tester, find.byTooltip('Actualizar'));
        _sinErrores(tester, 'produccion');
        expect(find.text('PRODUCCION'), findsOneWidget);
        expect(
          find.text(
            'SAP real: Aplicar escribe en IMPEXPAP, ESPPAPEL y PRODUCTIVA PAPEL.',
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('quien no es administrador lo ve en solo lectura', (
      tester,
    ) async {
      await _montar(tester, _Repo(), _tarjeta(800), 800, quien: _comun);
      _sinErrores(tester, 'solo lectura');
      expect(find.text('PRUEBA'), findsOneWidget);
      expect(find.text('ShipType'), findsOneWidget);
      expect(find.byType(SegmentedButton<String>), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Guardar'), findsNothing);
      expect(
        find.textContaining('Solo un administrador puede cambiar'),
        findsOneWidget,
      );
    });

    testWidgets('pasar a PRODUCCION pide confirmar y guarda tipoSapAmbiente', (
      tester,
    ) async {
      final repo = _Repo();
      await _montar(tester, repo, _tarjeta(1400), 1400);

      await _tocar(tester, find.text('Producción'));
      expect(find.text('¿Pasar a PRODUCCION?'), findsOneWidget);
      expect(
        find.text(
          'A partir de ahora Aplicar escribirá en el SAP real de IMPEXPAP, '
          'ESPPAPEL y PRODUCTIVA PAPEL.',
        ),
        findsOneWidget,
      );
      // Cancelar no guarda nada.
      await _tocar(tester, find.text('Cancelar'));
      expect(repo.guardados, isEmpty);
      expect(find.text('PRUEBA'), findsOneWidget);

      await _tocar(tester, find.text('Producción'));
      await _tocar(tester, find.text('Pasar a PRODUCCION'));
      _sinErrores(tester, 'confirmado');
      expect(repo.guardados, hasLength(1));
      expect(repo.guardados.single.clave, 'tipoSapAmbiente');
      expect(repo.guardados.single.valor, 'PRODUCCION');
      // Se vuelve a leer y el cartel cambia.
      expect(find.text('PRODUCCION'), findsOneWidget);
      expect(find.text('PRUEBA'), findsNothing);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('volver a PRUEBA tambien se confirma', (tester) async {
      final repo =
          _Repo()
            ..config = [
              _c(ConfigSapEntity.claveAmbiente, 'PRODUCCION'),
              _c(ConfigSapEntity.claveCampo, 'ShipType'),
            ];
      await _montar(tester, repo, _tarjeta(800), 800);
      await _tocar(tester, find.text('Prueba'));
      expect(find.text('¿Pasar a PRUEBA?'), findsOneWidget);
      expect(
        find.textContaining('SAP de PRUEBA y no en el real'),
        findsOneWidget,
      );
      await _tocar(tester, find.text('Pasar a PRUEBA'));
      expect(repo.guardados.single.valor, 'PRUEBA');
      expect(find.text('PRUEBA'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('el campo se guarda con su boton; un 400 queda visible', (
      tester,
    ) async {
      const mensaje =
          'El campo del tipo solo admite letras, numeros y guion bajo.';
      final repo = _Repo()..errorGuardar = mensaje;
      await _montar(tester, repo, _tarjeta(800), 800);

      // Sin cambios no se puede guardar.
      expect(tester.widget<FilledButton>(_boton('Guardar')).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'U Tipo!');
      await tester.pump();
      expect(
        tester.widget<FilledButton>(_boton('Guardar')).onPressed,
        isNotNull,
      );

      await _tocar(tester, _boton('Guardar'));
      _sinErrores(tester, 'error 400');
      expect(repo.llamadas, contains('guardar:tipoSapCampo:U Tipo!'));
      expect(find.text(mensaje), findsOneWidget);
      // No es un aviso que se va.
      await tester.pump(const Duration(seconds: 30));
      expect(find.text(mensaje), findsOneWidget);
      // Lo escrito se conserva para corregirlo.
      expect(find.text('U Tipo!'), findsOneWidget);

      repo.errorGuardar = null;
      await tester.enterText(find.byType(TextField), 'U_Tipo');
      await tester.pump();
      await _tocar(tester, _boton('Guardar'));
      expect(repo.guardados.single.clave, 'tipoSapCampo');
      expect(repo.guardados.single.valor, 'U_Tipo');
      expect(find.text(mensaje), findsNothing);
      expect(find.text('U_Tipo'), findsWidgets);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('un 403 al guardar el ambiente se ve y no cambia nada', (
      tester,
    ) async {
      final repo =
          _Repo()
            ..errorGuardar =
                'Solo un administrador puede cambiar la configuración de SAP.';
      await _montar(tester, repo, _tarjeta(800), 800);
      await _tocar(tester, find.text('Producción'));
      await _tocar(tester, find.text('Pasar a PRODUCCION'));
      _sinErrores(tester, 'error 403');
      expect(
        find.textContaining(
          'Solo un administrador puede cambiar la configuración de SAP.',
        ),
        findsOneWidget,
      );
      expect(find.text('PRUEBA'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('si la configuracion no carga, asume PRODUCCION y lo dice', (
      tester,
    ) async {
      final repo = _Repo()..errorCarga = 'El servidor no responde.';
      await _montar(tester, repo, _tarjeta(360), 360);
      _sinErrores(tester, 'fallo de carga');
      expect(find.text('PRODUCCION'), findsOneWidget);
      expect(
        find.textContaining('No se pudo leer el ambiente'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.text('PRUEBA'), findsNothing);
    });
  });

  group('Los avisos de aplicar dependen del ambiente', () {
    Future<_Repo> abrirAplicar(
      WidgetTester tester,
      String ambiente, {
      bool falla = false,
    }) async {
      final repo = _Repo();
      if (falla) {
        repo.errorCarga = 'El servidor no responde.';
      } else {
        repo.config = [
          _c(ConfigSapEntity.claveAmbiente, ambiente),
          _c(ConfigSapEntity.claveCampo, 'ShipType'),
        ];
      }
      await _montar(tester, repo, _aplicar(1400), 1400, quien: _comun);
      return repo;
    }

    testWidgets('en PRUEBA dice SAP de PRUEBA, sin alarma', (tester) async {
      final repo = await abrirAplicar(tester, 'PRUEBA');
      await _tocar(tester, find.text('Simular'));
      expect(
        find.text('Desmarcada: Aplicar escribe en SAP de PRUEBA.'),
        findsOneWidget,
      );

      await _tocar(tester, _boton('Aplicar').first);
      expect(find.text('Aplicar en SAP de PRUEBA'), findsNWidgets(2));
      expect(
        find.textContaining('Esto escribirá el tipo en SAP de PRUEBA'),
        findsOneWidget,
      );
      expect(find.textContaining('SAP REAL'), findsNothing);
      expect(find.textContaining('No se puede deshacer'), findsNothing);

      await _tocar(
        tester,
        find.widgetWithText(FilledButton, 'Aplicar en SAP de PRUEBA'),
      );
      _sinErrores(tester, 'aplicado en prueba');
      expect(repo.llamadas, contains('aplicar:201:false'));
      // El resultado dice el ambiente que uso el servidor.
      expect(find.text('SAP: PRUEBA'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('en PRODUCCION sigue diciendo SAP REAL', (tester) async {
      final repo = await abrirAplicar(tester, 'PRODUCCION');
      await _tocar(tester, find.text('Simular'));
      expect(
        find.text('Desmarcada: Aplicar escribe en SAP real.'),
        findsOneWidget,
      );

      await _tocar(tester, _boton('Aplicar').first);
      expect(find.text('Aplicar en SAP real'), findsNWidgets(2));
      expect(
        find.textContaining('Esto escribirá el tipo en SAP REAL'),
        findsOneWidget,
      );
      expect(find.textContaining('No se puede deshacer'), findsOneWidget);
      await _tocar(
        tester,
        find.widgetWithText(FilledButton, 'Aplicar en SAP real'),
      );
      expect(repo.llamadas, contains('aplicar:201:false'));
      expect(find.text('SAP: PRODUCCION'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('simular muestra el ambiente que uso el servidor', (
      tester,
    ) async {
      await abrirAplicar(tester, 'PRUEBA');
      await _tocar(tester, _boton('Aplicar').first);
      expect(find.text('Simulación: no se escribió nada'), findsOneWidget);
      expect(find.text('SAP: PRUEBA'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('si la configuracion no carga asume SAP REAL', (tester) async {
      await abrirAplicar(tester, '', falla: true);
      await _tocar(tester, find.text('Simular'));
      expect(
        find.text('Desmarcada: Aplicar escribe en SAP real.'),
        findsOneWidget,
      );
      await _tocar(tester, _boton('Aplicar').first);
      expect(find.text('Aplicar en SAP real'), findsNWidgets(2));
      expect(
        find.textContaining('Esto escribirá el tipo en SAP REAL'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 8));
    });
  });

  group('El dialogo de aprobar y aplicar depende del ambiente', () {
    Future<_Repo> abrirDialogo(
      WidgetTester tester,
      double ancho, {
      String? ambiente,
      bool falla = false,
    }) async {
      final repo = _Repo();
      if (falla) {
        repo.errorCarga = 'El servidor no responde.';
      } else {
        repo.config = [
          _c(ConfigSapEntity.claveAmbiente, ambiente!),
          _c(ConfigSapEntity.claveCampo, 'ShipType'),
        ];
      }
      final fila = PropuestaEnAutorizacion.desdeFila(const {
        'idAutorizacion': 201,
        'idPropuesta': 201,
        'tipo': 1,
        'titulo': 'Reprecio de diciembre',
        'datoPersonaP': 'Ana Pérez',
        'estado': 'En Espera',
      });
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
                        cambios: repo.pendientes,
                        puedeAplicar: true,
                      ),
                  child: const Text('Abrir'),
                ),
          ),
        ),
        ancho,
        quien: _comun,
        alto: 900,
      );
      await _tocar(tester, find.text('Abrir'));
      return repo;
    }

    for (final ancho in [360.0, 800.0, 1400.0]) {
      testWidgets(
        'en PRUEBA dice SAP de PRUEBA y el resultado, a ${ancho.toInt()} px',
        (tester) async {
          final repo = await abrirDialogo(tester, ancho, ambiente: 'PRUEBA');
          _sinErrores(tester, 'dialogo a $ancho');
          expect(find.textContaining('SAP de PRUEBA'), findsOneWidget);
          expect(find.textContaining('SAP REAL'), findsNothing);

          await _tocar(tester, find.text('Aprobar y aplicar a SAP'));
          await _esperar(tester);
          _sinErrores(tester, 'resultado a $ancho');
          expect(repo.llamadas, contains('aplicar:201:false'));
          expect(
            find.text('Tipo cambiado en SAP (PRUEBA) y en Bosque'),
            findsOneWidget,
          );
          expect(find.text('SAP: PRUEBA'), findsWidgets);
          await tester.pump(const Duration(seconds: 8));
        },
      );
    }

    testWidgets('en PRODUCCION sigue diciendo SAP REAL', (tester) async {
      await abrirDialogo(tester, 1400, ambiente: 'PRODUCCION');
      expect(find.textContaining('SAP REAL'), findsOneWidget);
      await _tocar(tester, find.text('Aprobar y aplicar a SAP'));
      await _esperar(tester);
      expect(
        find.text('Tipo cambiado en SAP (PRODUCCION) y en Bosque'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 8));
    });

    testWidgets('si la configuracion no carga asume SAP REAL', (tester) async {
      await abrirDialogo(tester, 800, falla: true);
      _sinErrores(tester, 'sin config');
      expect(find.textContaining('SAP REAL'), findsOneWidget);
      expect(find.textContaining('SAP de PRUEBA'), findsNothing);
    });
  });

  // Capturas (no son pruebas): CAPTURA=1
  //   flutter test test/precios_config_sap_test.dart --plain-name "Captura"
  final capturar = Platform.environment['CAPTURA'] != null;
  const salida = 'D:/Claude Projects/Claude/ClaudePreciosMigracion/capturas';

  Future<void> tomar(
    WidgetTester tester,
    String nombre,
    _Repo repo,
    double ancho,
    double alto, {
    _Quien quien = _admin,
  }) async {
    final clave = GlobalKey();
    await _montar(
      tester,
      repo,
      _tarjeta(ancho),
      ancho,
      alto: alto,
      quien: quien,
      clave: clave,
    );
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

  for (final (ancho, alto) in const [
    (360.0, 700.0),
    (800.0, 520.0),
    (1400.0, 460.0),
  ]) {
    testWidgets('Captura tarjeta ${ancho.toInt()}', skip: !capturar, (
      tester,
    ) async {
      await tomar(tester, 'config_sap_${ancho.toInt()}', _Repo(), ancho, alto);
    });
  }
  testWidgets('Captura tarjeta produccion 1400', skip: !capturar, (
    tester,
  ) async {
    final repo =
        _Repo()
          ..config = [
            _c(ConfigSapEntity.claveAmbiente, 'PRODUCCION'),
            _c(ConfigSapEntity.claveCampo, 'ShipType'),
          ];
    await tomar(tester, 'config_sap_produccion_1400', repo, 1400, 460);
  });
  testWidgets('Captura tarjeta solo lectura 360', skip: !capturar, (
    tester,
  ) async {
    final repo =
        _Repo()
          ..config = [
            _c(ConfigSapEntity.claveAmbiente, 'PRODUCCION'),
            _c(ConfigSapEntity.claveCampo, 'ShipType'),
          ];
    await tomar(
      tester,
      'config_sap_solo_lectura_360',
      repo,
      360,
      520,
      quien: _comun,
    );
  });

  group('Modelos de tpr_configSap', () {
    test('JSON -> model -> entity -> model -> JSON', () {
      final modelo = ConfigSapModel.fromJson({
        'clave': 'tipoSapAmbiente',
        'valor': 'PRUEBA',
        'descripcion': 'Ambiente de SAP donde se escribe el tipo',
        'audUsuario': '12',
        'audFecha': 1796205600000,
      });
      final e = modelo.toEntity();
      expect(e.clave, ConfigSapEntity.claveAmbiente);
      expect(e.valor, 'PRUEBA');
      expect(e.descripcion, startsWith('Ambiente de SAP'));
      expect(e.audUsuario, BigInt.from(12));
      expect(e.audFecha, isNotNull);

      // Solo viajan clave y valor: lo demas lo pone el servidor.
      final json = ConfigSapModel.fromEntity(e).toJson();
      expect(json, {'clave': 'tipoSapAmbiente', 'valor': 'PRUEBA'});
      // Sin descripcion ni auditoria no falla.
      final vacio =
          ConfigSapModel.fromJson({
            'clave': 'tipoSapCampo',
            'valor': ' ShipType ',
          }).toEntity();
      expect(vacio.valor, 'ShipType');
      expect(vacio.descripcion, '');
      expect(vacio.audFecha, isNull);
    });

    test('el resultado de aplicar trae el ambiente', () {
      final r =
          ResultadoAplicarTipoModel.fromJson({
            'simulado': true,
            'aplicados': 0,
            'fallidos': 0,
            'ambiente': 'prueba',
            'detalle': <Object>[],
          }).toEntity();
      expect(r.ambiente, 'PRUEBA');
      expect(r.simulado, isTrue);
      // Si el servidor no lo manda queda vacio y los textos no lo inventan.
      expect(ResultadoAplicarTipoModel.fromJson({}).toEntity().ambiente, '');
    });
  });
}
