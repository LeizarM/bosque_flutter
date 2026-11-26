import 'dart:io';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/repositories/prestamo_vehiculos_impl.dart';
import 'package:bosque_flutter/domain/entities/estado_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_solicitud_entity.dart';
import 'package:bosque_flutter/presentation/screens/prestamo_vehiculos/prestamo_dashboard_screen.dart';
import 'package:bosque_flutter/presentation/screens/prestamo_vehiculos/prestamo_view_screen.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/estado_vehiculos_screen.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/solicitud_vehiculos_screen.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/recepcion_prestamo_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:responsive_framework/responsive_framework.dart';

// ── Datos de prueba ────────────────────────────────────────────────────────

SolicitudChoferEntity coche(
  int id,
  String texto, {
  bool libre = true,
  String motivo = '',
  String usuario = '',
}) => SolicitudChoferEntity(
  idSolicitud: 0,
  fechaSolicitud: DateTime(2026, 11, 24),
  motivo: '',
  codEmpSoli: 0,
  cargo: '',
  estado: 0,
  idCocheSol: id,
  idES: 0,
  requiereChofer: 0,
  audUsuario: 0,
  fechaSolicitudCad: '',
  estadoCad: '',
  codSucursal: 20,
  coche: texto,
  disponible: libre ? 1 : 0,
  motivoCoche: motivo,
  usuarioCoche: usuario,
);

PrestamoChoferEntity fila(
  int id,
  String estado, {
  int aprueba = 1,
  int entrega = 1,
  String motivoCoche = '',
  int idPrestamo = 0,
  String registradoPor = '',
  int? devuelve, // por defecto igual que `entrega`: así lo calcula el SP (puedeDevolver incluye puedeEntregar)
}) => PrestamoChoferEntity(
  idPrestamo: idPrestamo,
  idCoche: id,
  idSolicitud: id,
  codSucursal: 20,
  fechaEntrega: DateTime(2026, 11, 24),
  codEmpChoferSolicitado: 0,
  codEmpEntregadoPor: 0,
  kilometrajeEntrega: 0,
  kilometrajeRecepcion: 0,
  nivelCombustibleEntrega: 0,
  nivelCombustibleRecepcion: 0,
  estadoLateralesEntrega: 0,
  estadoInteriorEntrega: 0,
  estadoDelanteraEntrega: 0,
  estadoTraseraEntrega: 0,
  estadoCapoteEntrega: 0,
  estadoLateralRecepcion: 0,
  estadoInteriorRecepcion: 0,
  estadoDelanteraRecepcion: 0,
  estadoTraseraRecepcion: 0,
  estadoCapoteRecepcion: 0,
  audUsuario: 0,
  fechaSolicitud: '2026-11-24T00:00:00.000+00:00',
  motivo: 'Visita a un cliente en el parque industrial',
  solicitante: 'Alexandro Zaballa Mendoza',
  cargo: 'Gerente Comercial de la sucursal',
  coche: 'Toyota Hilux; 3878-KCK',
  estadoDisponibilidad: estado,
  requiereChofer: 0,
  estadoLateralesEntregaAux: '',
  estadoInteriorEntregaAux: '',
  estadoDelanteraEntregaAux: '',
  estadoTraseraEntregaAux: '',
  estadoCapoteEntregaAux: '',
  estadoLateralRecepcionAux: '',
  estadoInteriorRecepcionAux: '',
  estadoDelanteraRecepcionAux: '',
  estadoTraseraRecepcionAux: '',
  estadoCapoteRecepcionAux: '',
  motivoCoche: motivoCoche,
  puedeAprobar: aprueba,
  puedeEntregar: entrega,
  registradoPor: registradoPor,
  puedeDevolver: devuelve ?? entrega,
);

/// Un repositorio que no sale a la red.
class RepoFalso extends PrestamoVehiculosImpl {
  RepoFalso({this.filas = const [], this.coches = const []});

  final List<PrestamoChoferEntity> filas;
  final List<SolicitudChoferEntity> coches;

  /// La última solicitud que la pantalla mandó a guardar.
  SolicitudChoferEntity? enviada;

  @override
  Future<List<SolicitudChoferEntity>> obtainCoches() async => coches;

  @override
  Future<bool> registerSolicitudChofer(SolicitudChoferEntity mb) async {
    enviada = mb;
    return true;
  }

  @override
  Future<List<TipoSolicitudEntity>> lstTipoSolicitudes() async => [
    TipoSolicitudEntity(idES: 1, descripcion: 'Trabajo', estado: 1, audUsuario: 0),
    TipoSolicitudEntity(idES: 3, descripcion: 'Uso Gerentes', estado: 1, audUsuario: 0, paraGerente: 1),
  ];

  @override
  Future<List<ResponsablePrestamoEntity>> lstGerentes() async => const [
    ResponsablePrestamoEntity(
      idResp: 0,
      codEmpleado: 20,
      nombreCompleto: 'HANS MARTIN ANEIVA JEMIO',
      puedeAprobar: false,
      puedeEntregar: false,
      cargo: 'GERENTE DE SISTEMAS Y OPERACIONES',
    ),
    ResponsablePrestamoEntity(
      idResp: 0,
      codEmpleado: 21,
      nombreCompleto: 'ALEXEI ALFRED ANEIVA JEMIO',
      puedeAprobar: false,
      puedeEntregar: false,
      cargo: 'GERENTE GENERAL',
    ),
  ];

  @override
  Future<List<SolicitudChoferEntity>> obtainSolicitudes(int codEmpleado) async => [
    SolicitudChoferEntity(
      idSolicitud: 7,
      fechaSolicitud: DateTime(2026, 11, 24),
      motivo: 'Reunión con el proveedor de resmas',
      codEmpSoli: codEmpleado,
      cargo: 'Jefe de ventas',
      estado: 1,
      idCocheSol: 3,
      idES: 1,
      requiereChofer: 1,
      audUsuario: 0,
      fechaSolicitudCad: '2026-11-24 09:00:00.0',
      estadoCad: 'Pendiente',
      codSucursal: 20,
      coche: '',
    ),
  ];

  @override
  Future<List<PrestamoChoferEntity>> lstSolicitudesPretamos(int s, int e) async => filas;

  @override
  Future<List<EstadoChoferEntity>> lstEstados() async => [
    for (final (id, texto) in [(1, 'Bueno'), (2, 'Regular'), (4, 'Rayón')])
      EstadoChoferEntity(idEst: id, estado: texto, audUsuario: 0),
  ];
}

/// Una sola solicitud, hecha por un encargado a nombre de un gerente.
class _RepoConSolicitudGerente extends RepoFalso {
  @override
  Future<List<SolicitudChoferEntity>> obtainSolicitudes(int codEmpleado) async => [
    SolicitudChoferEntity(
      idSolicitud: 9,
      fechaSolicitud: DateTime(2026, 11, 26),
      motivo: 'Traslado de estructuras',
      codEmpSoli: 20,
      cargo: 'GERENTE DE SISTEMAS Y OPERACIONES',
      estado: 1,
      idCocheSol: 3,
      idES: 3,
      requiereChofer: 0,
      audUsuario: 0,
      fechaSolicitudCad: '2026-11-26 09:00:00.0',
      estadoCad: 'Pendiente',
      codSucursal: 20,
      coche: '',
      registradoPor: 'MARCELO JAVIER',
      solicitante: 'HANS MARTIN ANEIVA',
    ),
  ];
}

final _usuario = LoginEntity.fromJson(<String, dynamic>{
  'tipoUsuario': 'ROLE_LIM',
  'codUsuario': 34,
  'codEmpleado': 172,
  'codSucursal': 20,
  'cargo': 'Analista de sistemas',
});

ResponsablePrestamoEntity _permisos({bool aprueba = true, bool entrega = true}) =>
    ResponsablePrestamoEntity(
      idResp: 1,
      codEmpleado: 172,
      nombreCompleto: 'Yo',
      puedeAprobar: aprueba,
      puedeEntregar: entrega,
    );

List<PrestamoChoferEntity> _todasLasFilas({int aprueba = 1, int entrega = 1}) => [
  fila(1, estadoPendienteAprobacion, aprueba: aprueba, entrega: entrega),
  fila(2, estadoNoDisponibleEnRuta, aprueba: aprueba, entrega: entrega, motivoCoche: 'En ruta de entregas - ALFREDO MAMANI'),
  fila(3, estadoPendienteEntrega, aprueba: aprueba, entrega: entrega),
  fila(4, estadoCocheNoDisponible, aprueba: aprueba, entrega: entrega, motivoCoche: 'Prestado, pendiente de devolucion'),
  fila(5, estadoPendienteDevolucion, aprueba: aprueba, entrega: entrega, idPrestamo: 9),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Con la fuente real los desbordes que aparecen son reales.
  setUpAll(() async {
    dotenv.testLoad(fileInput: '');
    final cargador = FontLoader('Roboto');
    for (final archivo in ['Roboto-Regular', 'Roboto-Medium', 'Roboto-Bold']) {
      final f = File('assets/fonts/$archivo.ttf');
      if (f.existsSync()) {
        cargador.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await cargador.load();
  });

  Widget app(
    Widget home, {
    RepoFalso? repo,
    ResponsablePrestamoEntity? permisos,
  }) => ProviderScope(
    overrides: [
      userProvider.overrideWith((ref) => UserStateNotifier.sinStorage(_usuario)),
      prestamoVehiculosProvider.overrideWithValue(repo ?? RepoFalso()),
      permisosPrestamoProvider.overrideWith((ref) async => permisos ?? _permisos()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme().getTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder:
          (context, child) => ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: ResponsiveUtilsBosque.breakpoints,
          ),
      home: home,
    ),
  );

  /// pump() y no pumpAndSettle(): los indicadores de carga animan en bucle.
  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Abre [pantalla] a un ancho y con una escala de letra; devuelve los errores de layout.
  Future<List<FlutterErrorDetails>> abrir(
    WidgetTester tester,
    Widget pantalla, {
    double ancho = 1400,
    double alto = 900,
    double letra = 1.0,
    RepoFalso? repo,
    ResponsablePrestamoEntity? permisos,
  }) async {
    tester.view.physicalSize = Size(ancho, alto);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final errores = <FlutterErrorDetails>[];
    final previo = FlutterError.onError;
    FlutterError.onError = errores.add;
    try {
      await tester.pumpWidget(app(pantalla, repo: repo, permisos: permisos));
      await esperar(tester);
    } finally {
      FlutterError.onError = previo;
    }
    return errores;
  }

  RepoFalso repoCompleto({int aprueba = 1, int entrega = 1}) => RepoFalso(
    filas: _todasLasFilas(aprueba: aprueba, entrega: entrega),
    coches: [
      coche(3, 'La Paz - Toyota Hilux; 3878-KCK'),
      coche(
        1,
        'Santa Cruz - Nissan Frontier; 917-SKP',
        libre: false,
        motivo: 'En ruta de entregas - ALFREDO MAMANI',
      ),
    ],
  );

  // ── Reglas de las acciones ───────────────────────────────────────────────

  group('accionesDe: qué puede hacer quien consulta', () {
    test('aprobar y entregar son permisos distintos', () {
      List<AccionPrestamo> de(String estado, {int a = 0, int e = 0}) =>
          accionesDe(fila(1, estado, aprueba: a, entrega: e));

      expect(de(estadoPendienteAprobacion, a: 1), [AccionPrestamo.aprobar, AccionPrestamo.rechazar]);
      expect(de(estadoPendienteAprobacion, e: 1), isEmpty);
      expect(de(estadoNoDisponibleEnRuta, a: 1), [AccionPrestamo.rechazar]);
      expect(de(estadoNoDisponibleEnUso, e: 1), isEmpty);
      expect(de(estadoNoDisponibleReservado, a: 1), [AccionPrestamo.rechazar]);
      expect(de(estadoPendienteEntrega, e: 1), [AccionPrestamo.entregar]);
      // Aprobada sin entregar: el aprobador la puede cancelar (libera el coche reservado).
      expect(de(estadoPendienteEntrega, a: 1), [AccionPrestamo.cancelar]);
      expect(de(estadoPendienteEntrega, a: 1, e: 1), [AccionPrestamo.cancelar, AccionPrestamo.entregar]);
      expect(de(estadoCocheNoDisponible, e: 1), isEmpty);
      expect(de(estadoCocheNoDisponible, a: 1, e: 1), [AccionPrestamo.cancelar]);
      expect(de(estadoPendienteDevolucion, e: 1), [AccionPrestamo.recibir]);
      // Solicitud a nombre de un gerente: el encargado o el gerente devuelven sin ser responsables.
      expect(
        accionesDe(fila(1, estadoPendienteDevolucion, aprueba: 0, entrega: 0, devuelve: 1)),
        [AccionPrestamo.recibir],
      );
      // ...pero eso no les da permiso de entregar ni de aprobar.
      expect(accionesDe(fila(1, estadoPendienteEntrega, aprueba: 0, entrega: 0, devuelve: 1)), isEmpty);
      expect(de(estadoPendienteDevolucion, a: 1), isEmpty);
    });
  });

  // ── Estado de vehículos: quién tiene cada coche ──────────────────────────

  testWidgets('estado de vehículos dice si está en ruta o prestado y quién lo usa', (tester) async {
    final repo = RepoFalso(
      coches: [
        coche(3, 'La Paz - Toyota Hilux; 3878-KCK'),
        coche(
          1,
          'Santa Cruz - Nissan Frontier; 917-SKP',
          libre: false,
          motivo: 'En ruta de entregas - ALFREDO MAMANI',
          usuario: 'ALFREDO MAMANI',
        ),
        coche(
          2,
          'La Paz - Suzuki Minibus; 4744-CEI',
          libre: false,
          motivo: 'Prestado, pendiente de devolucion - ANA PEREZ',
          usuario: 'ANA PEREZ',
        ),
      ],
    );
    final errores = await abrir(tester, const Scaffold(body: EstadoVehiculosScreen()), repo: repo);

    expect(errores, isEmpty);
    expect(find.text('Lo usa'), findsOneWidget); // cabecera de la tabla
    expect(find.text('En ruta'), findsOneWidget);
    expect(find.text('Prestado'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('ALFREDO MAMANI'), findsOneWidget);
    expect(find.text('ANA PEREZ'), findsOneWidget);
  });

  testWidgets('estado de vehículos en móvil muestra «Lo usa» solo en los ocupados', (tester) async {
    final repo = RepoFalso(
      coches: [
        coche(3, 'La Paz - Toyota Hilux; 3878-KCK'),
        coche(1, 'Santa Cruz - Nissan Frontier; 917-SKP',
            libre: false, motivo: 'En ruta de entregas - ALFREDO MAMANI', usuario: 'ALFREDO MAMANI'),
      ],
    );
    final errores = await abrir(
      tester,
      const Scaffold(body: EstadoVehiculosScreen()),
      repo: repo,
      ancho: 390,
      letra: 1.6,
    );

    expect(errores, isEmpty);
    // «Lo usa  NOMBRE» solo en el coche ocupado; el libre no lleva ese dato.
    expect(find.textContaining('Lo usa  ALFREDO MAMANI', findRichText: true), findsOneWidget);
    expect(find.textContaining('Lo usa', findRichText: true), findsOneWidget);
  });

  testWidgets('estado de vehículos marca «Reservado» al coche con solicitud aprobada sin entregar', (tester) async {
    final repo = RepoFalso(
      coches: [
        coche(
          3,
          'La Paz - Foton Camion; 3878-KCK',
          libre: false,
          motivo: 'Reservado, solicitud aprobada pendiente de entrega - EDGAR ZABALLA',
          usuario: 'EDGAR ZABALLA',
        ),
      ],
    );
    final errores = await abrir(tester, const Scaffold(body: EstadoVehiculosScreen()), repo: repo);

    expect(errores, isEmpty);
    expect(find.text('Reservado'), findsOneWidget);
    expect(find.text('EDGAR ZABALLA'), findsOneWidget);
  });

  // ── Solicitar: coches no disponibles ─────────────────────────────────────

  testWidgets('el coche no disponible se ve con su motivo y no se puede elegir', (tester) async {
    await abrir(tester, const Scaffold(body: NuevaSolicitudDialog()), repo: repoCompleto(), alto: 1000);

    final libre = find.widgetWithText(ListTile, 'La Paz - Toyota Hilux; 3878-KCK');
    final ocupado = find.widgetWithText(ListTile, 'Santa Cruz - Nissan Frontier; 917-SKP');
    expect(tester.widget<ListTile>(libre).enabled, isTrue);
    expect(tester.widget<ListTile>(ocupado).enabled, isFalse);
    expect(find.text('En ruta de entregas - ALFREDO MAMANI'), findsOneWidget);
    expect(find.text('No disponible'), findsOneWidget);

    await tester.tap(ocupado);
    await tester.pump();
    expect(find.byIcon(Icons.radio_button_checked), findsNothing);

    await tester.tap(libre);
    await tester.pump();
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
  });

  testWidgets('sin coches libres lo dice y no deja guardar', (tester) async {
    final repo = RepoFalso(
      coches: [coche(1, 'Santa Cruz - Nissan; 917-SKP', libre: false, motivo: 'Coche inactivo')],
    );
    await abrir(tester, const Scaffold(body: NuevaSolicitudDialog()), repo: repo, alto: 1000);

    expect(find.textContaining('no hay vehículos disponibles'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Visita a un cliente');
    await tester.tap(find.text('Guardar solicitud'));
    await tester.pump();
    expect(find.text('Elige un coche disponible'), findsOneWidget);
  });

  // ── Solicitar a nombre de un gerente ─────────────────────────────────────

  Future<void> elegirTipo(WidgetTester tester, String texto) async {
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(texto).last);
    await tester.pumpAndSettle();
  }

  testWidgets('el selector de gerente solo aparece en el tipo «a nombre de un gerente»', (tester) async {
    await abrir(tester, const Scaffold(body: NuevaSolicitudDialog()), repo: repoCompleto(), alto: 1200);
    expect(find.textContaining('Gerente (la solicitud sale a su nombre)'), findsNothing);

    await elegirTipo(tester, 'Trabajo');
    expect(find.textContaining('Gerente (la solicitud sale a su nombre)'), findsNothing);

    await elegirTipo(tester, 'Uso Gerentes');
    expect(find.textContaining('Gerente (la solicitud sale a su nombre)'), findsOneWidget);

    await elegirTipo(tester, 'Trabajo');
    expect(find.textContaining('Gerente (la solicitud sale a su nombre)'), findsNothing);
  });

  testWidgets('a nombre de un gerente: sin gerente no guarda; con gerente la solicitud sale a su nombre y con su cargo', (tester) async {
    final repo = repoCompleto();
    await abrir(tester, const Scaffold(body: NuevaSolicitudDialog()), repo: repo, alto: 1200);

    await elegirTipo(tester, 'Uso Gerentes');
    await tester.enterText(find.byType(TextFormField).first, 'Traslado de estructuras');
    await tester.tap(find.widgetWithText(ListTile, 'La Paz - Toyota Hilux; 3878-KCK'));
    await tester.pump();

    await tester.tap(find.text('Guardar solicitud'));
    await tester.pump();
    expect(find.text('Elige el gerente a cuyo nombre sale'), findsOneWidget);
    expect(repo.enviada, isNull);

    // Se elige al gerente en el combo con buscador.
    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('HANS MARTIN ANEIVA JEMIO').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('La solicitud saldrá a nombre de HANS MARTIN ANEIVA JEMIO'), findsOneWidget);
    // El «Cargo» del diálogo pasa a ser el del gerente (DatoPrestamo lo pinta como «Cargo  VALOR»).
    expect(find.text('Cargo  GERENTE DE SISTEMAS Y OPERACIONES', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Guardar solicitud'));
    await tester.pumpAndSettle();
    expect(repo.enviada, isNotNull);
    expect(repo.enviada!.codEmpSoli, 20);
    expect(repo.enviada!.cargo, 'GERENTE DE SISTEMAS Y OPERACIONES');
    expect(repo.enviada!.idES, 3);
  });

  testWidgets('«Mis solicitudes» muestra a nombre de quién está y quién la registró', (tester) async {
    final repo = RepoFalso();
    // obtainSolicitudes del repo falso devuelve una solicitud propia; se reemplaza por una a nombre de un gerente.
    final conGerente = _RepoConSolicitudGerente();
    await abrir(tester, const Scaffold(body: SolicitudVehiculosScreen()), repo: conGerente);

    expect(repo.enviada, isNull);
    expect(find.text('HANS MARTIN ANEIVA'), findsOneWidget);
    expect(find.text('Registrada por MARCELO JAVIER'), findsOneWidget);
  });

  // ── Gestión: botones según permisos y estado ─────────────────────────────

  testWidgets('quien solo aprueba ve aprobar y rechazar, no entregar ni recibir', (tester) async {
    await abrir(tester, const PrestamoViewScreen(), repo: repoCompleto(entrega: 0), permisos: _permisos(entrega: false));

    expect(find.byTooltip('Aprobar'), findsOneWidget);
    expect(find.byTooltip('Rechazar'), findsNWidgets(2)); // pendiente y no disponible
    expect(find.byTooltip('Entregar vehículo'), findsNothing);
    expect(find.byTooltip('Recibir vehículo'), findsNothing);
    expect(find.text('En ruta de entregas - ALFREDO MAMANI'), findsOneWidget);
  });

  testWidgets('quien solo entrega ve entregar y recibir, no aprobar', (tester) async {
    await abrir(tester, const PrestamoViewScreen(), repo: repoCompleto(aprueba: 0), permisos: _permisos(aprueba: false));

    expect(find.byTooltip('Entregar vehículo'), findsOneWidget);
    expect(find.byTooltip('Recibir vehículo'), findsOneWidget);
    expect(find.byTooltip('Aprobar'), findsNothing);
    expect(find.byTooltip('Rechazar'), findsNothing);
  });

  testWidgets('sin ningún permiso explica por qué no hay nada', (tester) async {
    await abrir(
      tester,
      const PrestamoViewScreen(),
      repo: repoCompleto(),
      permisos: _permisos(aprueba: false, entrega: false),
    );
    expect(find.text('No eres responsable de préstamos'), findsOneWidget);
    expect(find.byTooltip('Aprobar'), findsNothing);
  });

  testWidgets('escritorio: tabla con columnas y acciones en línea', (tester) async {
    await abrir(tester, const PrestamoViewScreen(), repo: repoCompleto());
    expect(find.text('Acciones'), findsOneWidget);
    expect(find.byType(TarjetaPrestamo), findsNothing);
    expect(find.text('Filtros'), findsNothing);
  });

  testWidgets('teléfono: tarjetas, filtros plegados y botones con texto', (tester) async {
    await abrir(tester, const PrestamoViewScreen(), repo: repoCompleto(), ancho: 390, alto: 844);
    expect(find.text('Acciones'), findsNothing);
    expect(find.byType(TarjetaPrestamo), findsWidgets);
    expect(find.text('Filtros'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Aprobar'), findsOneWidget);
  });
  // ── Devolución: las 5 zonas son obligatorias ─────────────────────────────

  group('recepción', () {
    Map<String, dynamic>? resultado;
    var cerro = false;

    setUp(() {
      resultado = null;
      cerro = false;
    });

    Future<void> abrirRecepcion(
      WidgetTester tester, {
      double ancho = 800,
      double letra = 1.0,
    }) async {
      await abrir(
        tester,
        Scaffold(
          body: Builder(
            builder:
                (context) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      resultado = await showDialog<Map<String, dynamic>>(
                        context: context,
                        builder:
                            (_) => RecepcionPrestamoDialog(
                              solicitud: fila(5, estadoPendienteDevolucion, idPrestamo: 9),
                            ),
                      );
                      cerro = true;
                    },
                    child: const Text('abrir'),
                  ),
                ),
          ),
        ),
        ancho: ancho,
        alto: 1700,
        letra: letra,
      );
      await tester.tap(find.text('abrir'));
      await esperar(tester);
    }

    FilledButton boton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byWidgetPredicate((w) => w is FilledButton));

    Future<void> elegir(WidgetTester tester, int zona, String condicion) async {
      final ficha = find.widgetWithText(FilterChip, condicion).at(zona);
      await tester.ensureVisible(ficha);
      await tester.tap(ficha);
      await tester.pump();
    }

    testWidgets('no se confirma hasta verificar las 5 zonas', (tester) async {
      await abrirRecepcion(tester);

      expect(boton(tester).onPressed, isNull);
      expect(find.textContaining('Falta verificar: Laterales, Interior, Delantera, Trasera, Capote'), findsOneWidget);

      for (var zona = 0; zona < 4; zona++) {
        await elegir(tester, zona, 'Bueno');
        expect(boton(tester).onPressed, isNull, reason: 'con ${zona + 1} de 5 zonas');
      }
      expect(find.textContaining('Falta verificar: Capote'), findsOneWidget);

      await elegir(tester, 4, 'Bueno');
      expect(boton(tester).onPressed, isNotNull);
      expect(find.textContaining('Falta verificar'), findsNothing);
    });

    testWidgets('el kilometraje debe ser mayor a 0 y no se cierra el diálogo', (tester) async {
      await abrirRecepcion(tester);
      for (var zona = 0; zona < 5; zona++) {
        await elegir(tester, zona, 'Bueno');
      }
      await tester.enterText(find.byType(TextFormField), '0');
      await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
      await tester.pump();

      expect(find.text('Ingrese un kilometraje mayor a 0'), findsOneWidget);
      expect(cerro, isFalse);
    });

    testWidgets('completo devuelve el mapa que consume el backend', (tester) async {
      await abrirRecepcion(tester);
      for (var zona = 0; zona < 5; zona++) {
        await elegir(tester, zona, 'Bueno');
      }
      await elegir(tester, 4, 'Rayón'); // el capote queda con Bueno y Rayón
      await tester.enterText(find.byType(TextFormField), '1520,5');
      await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
      await esperar(tester);

      expect(cerro, isTrue);
      expect(resultado, isNotNull);
      expect(resultado!['idPrestamo'], 9);
      expect(resultado!['kilometrajeRecepcion'], 1520.5);
      expect(resultado!['estadoLateralRecepcionAux'], '1');
      expect(resultado!['estadoInteriorRecepcionAux'], '1');
      expect(resultado!['estadoDelanteraRecepcionAux'], '1');
      expect(resultado!['estadoTraseraRecepcionAux'], '1');
      expect(resultado!['estadoCapoteRecepcionAux'], '1,4');
      expect(resultado!['audUsuario'], 34);
    });

    testWidgets('sin desborde a 390 px con letra al 160 %', (tester) async {
      await abrirRecepcion(tester, ancho: 390, letra: 1.6);
      expect(find.byType(FilterChip), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
  // ── Sin desbordes en cada ancho y con letra al 160 % ─────────────────────

  for (final ancho in [390.0, 600.0, 800.0, 1400.0]) {
    for (final letra in [1.0, 1.6]) {
      final alto = ancho <= 450 ? 844.0 : 900.0;
      final etiqueta = '${ancho.toInt()} px, letra ${(letra * 100).toInt()} %';

      testWidgets('gestión sin desborde a $etiqueta', (tester) async {
        final errores = await abrir(tester, const PrestamoViewScreen(), ancho: ancho, alto: alto, letra: letra, repo: repoCompleto());
        for (final e in errores) {
          debugPrint('DETALLE $etiqueta:\n$e');
        }
        expect(errores, isEmpty);
        expect(find.text('Gestión de Préstamos de Vehículos'), findsOneWidget);
      });

      testWidgets('solicitar sin desborde a $etiqueta (vehículos, mis solicitudes y alta)', (tester) async {
        final errores = await abrir(tester, const PrestamoDashboardScreen(), ancho: ancho, alto: alto, letra: letra, repo: repoCompleto());
        expect(find.text('Disponible'), findsWidgets);

        await tester.tap(find.text('Mis solicitudes'));
        await esperar(tester);
        expect(find.textContaining('Reunión con el proveedor'), findsWidgets);

        await tester.tap(find.text('Nueva solicitud').last);
        await esperar(tester);
        expect(find.text('Guardar solicitud'), findsOneWidget);

        for (final e in errores) {
          debugPrint('DETALLE $etiqueta:\n$e');
        }
        expect(errores, isEmpty);
      });
    }
  }
}
