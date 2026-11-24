import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:bosque_flutter/core/state/bit_tarea_ruti_provider.dart';
import 'package:bosque_flutter/core/state/dependientes_jefe_provider.dart';
import 'package:bosque_flutter/core/state/empresas_sucursales_provider.dart';
import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/theme/app_theme.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/repositories/bit_tarea_ruti_impl.dart';
import 'package:bosque_flutter/domain/entities/bit_tarea_ruti_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/presentation/screens/limpieza/limpieza_revision_screen.dart';
import 'package:bosque_flutter/presentation/screens/limpieza/limpieza_screen.dart';
import 'package:bosque_flutter/presentation/screens/tareas-rutinarias/mis_tareas_rutinarias_screen.dart';
import 'package:bosque_flutter/presentation/widgets/tareas-rutinarias/tarea_pendiente_tile.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'fakes/arnes_hex.dart';
import 'fakes/repositorio_limpieza.dart';

/// Limpieza dentro de «Mis tareas rutinarias»: idATR 13 (diaria) y 14
/// (revisión mensual) abren su pantalla con el extra de la tarea.
const _yo = 77;

/// Repositorio mínimo de la lista: solo `obtener`, el resto no se usa aquí.
class _RepoTareasFalso extends Fake implements BitTareaRutiImpl {
  _RepoTareasFalso(this.datos);

  final List<BitTareaRutiEntity> datos;

  @override
  Future<List<BitTareaRutiEntity>> obtener() async => datos;
}

class _NotifierFalso extends BitTareaRutiNotifier {
  _NotifierFalso(List<BitTareaRutiEntity> datos)
    : super(_RepoTareasFalso(datos));
}

BitTareaRutiEntity _tarea(int idATR, {int id = 500, DateTime? fecha}) =>
    BitTareaRutiEntity(
      idBitTarea: id,
      idTarRuti: 900 + idATR,
      codEmpleado: _yo,
      estado: 1,
      fueRealizado: 12,
      idATR: idATR,
      nombreTareaRutinaria:
          idATR == 13 ? 'Limpiar predios' : 'Revisar limpieza',
      fechaPresentacion: fecha ?? DateTime.now(),
      audUsuario: 0,
    );

void main() {
  setUpAll(cargarFuentesHex);

  test('tipoDeAccion conoce el 13 y el 14: no caen como tarea simple', () {
    final limpieza = TareaPendienteTile.tipoDeAccion(13);
    final revision = TareaPendienteTile.tipoDeAccion(14);
    expect(limpieza?.icono, Icons.cleaning_services_outlined);
    expect(limpieza?.etiqueta, 'Limpieza de predios');
    expect(revision?.etiqueta, 'Revisión de limpieza');
    expect(revision?.icono, isNot(limpieza?.icono));
  });

  test('una tarea de limpieza mía y activa entra en la lista', () {
    expect(perteneceAMiLista(_tarea(13), _yo), isTrue);
    expect(perteneceAMiLista(_tarea(14), _yo), isTrue);
    expect(
      hechaEnPlazo(_tarea(13).copyWith(fueRealizado: 13), DateTime.now()),
      isTrue,
    );
  });

  group('«Mis tareas»', () {
    Object? extraRecibido;
    String? rutaAbierta;

    Future<void> montar(WidgetTester t, List<BitTareaRutiEntity> datos) async {
      if (!dotenv.isInitialized) dotenv.testLoad(fileInput: '');
      t.view.physicalSize = const Size(1000, 900);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      extraRecibido = null;
      rutaAbierta = null;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder:
                (_, __) => const Scaffold(body: MisTareasRutinariasScreen()),
          ),
          for (final ruta in [
            '/dashboard/tacTareas/Limpieza',
            '/dashboard/tacTareas/RevisionLimpieza',
          ])
            GoRoute(
              path: ruta,
              builder: (_, s) {
                rutaAbierta = ruta;
                extraRecibido = s.extra;
                return const Scaffold(body: Text('PANTALLA DESTINO'));
              },
            ),
        ],
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            userProvider.overrideWith(
              (ref) => UserStateNotifier.sinStorage(
                LoginEntity.fromJson({
                  'tipoUsuario': 'ROLE_ADM',
                  'codUsuario': 34,
                  'codEmpleado': _yo,
                }),
              ),
            ),
            bitTareaRutiProvider.overrideWith((ref) => _NotifierFalso(datos)),
            puedeProgramarAMiEquipoProvider.overrideWith((ref) async => false),
          ],
          child: MaterialApp.router(
            theme: AppTheme().getTheme(),
            routerConfig: router,
            builder:
                (context, child) => ResponsiveBreakpoints.builder(
                  child: child!,
                  breakpoints: ResponsiveUtilsBosque.breakpoints,
                ),
          ),
        ),
      );
      await esperar(t);
    }

    for (final (idATR, etiqueta, ruta) in [
      (13, 'Limpieza de predios', '/dashboard/tacTareas/Limpieza'),
      (14, 'Revisión de limpieza', '/dashboard/tacTareas/RevisionLimpieza'),
    ]) {
      testWidgets('idATR $idATR muestra su botón y abre $ruta con el extra', (
        t,
      ) async {
        final fecha = DateTime.now();
        await montar(t, [_tarea(idATR, id: 500 + idATR, fecha: fecha)]);

        expect(find.text(etiqueta), findsWidgets);
        expect(find.text('No aplica'), findsNothing);

        await t.tap(find.text(etiqueta).first);
        await esperar(t);

        expect(rutaAbierta, ruta);
        final extra = extraRecibido as Map;
        expect(extra['idBitTarea'], 500 + idATR);
        expect(extra['fecha'], fecha);
        expect(extra['nombreTarea'], isNotEmpty);
      });
    }
  });

  group('Revisión desde la tarea', () {
    late LimpiezaFalsa repo;
    setUp(() => repo = LimpiezaFalsa());

    Future<void> montar(
      WidgetTester t, {
      DateTime? fecha,
      int? idBitTarea,
      double ancho = 1400,
    }) async {
      await montarHex(
        t,
        LimpiezaRevisionScreen(fecha: fecha, idBitTarea: idBitTarea),
        ancho: ancho,
        overrides: [
          limpiezaRepoProvider.overrideWithValue(repo),
          listaSucursalesProvider.overrideWith((ref) async => []),
        ],
      );
      await esperar(t);
    }

    testWidgets('abre en el mes anterior a la fecha de la tarea', (t) async {
      await montar(t, fecha: DateTime(2026, 4, 3));
      expect(repo.ultimoResumen, (anio: 2026, mes: 3));
      expect(find.text('Marzo'), findsOneWidget);
    });

    testWidgets('con la tarea de enero revisa diciembre del año anterior', (
      t,
    ) async {
      await montar(t, fecha: DateTime(2026, 1, 5));
      expect(repo.ultimoResumen, (anio: 2025, mes: 12));
    });

    testWidgets('sin fecha abre en el mes anterior a hoy', (t) async {
      await montar(t);
      final previo = DateTime(DateTime.now().year, DateTime.now().month - 1);
      expect(repo.ultimoResumen, (anio: previo.year, mes: previo.month));
    });

    testWidgets('cada revisión viaja con el idBitTarea de la tarea', (t) async {
      await montar(t, fecha: DateTime(2026, 4, 3), idBitTarea: 321);
      await t.tap(find.byTooltip('Revisar').first);
      await esperar(t);
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(repo.revisiones.single.idBitTarea, BigInt.from(321));
    });

    testWidgets('sin tarea no manda idBitTarea', (t) async {
      await montar(t);
      await t.tap(find.byTooltip('Revisar').first);
      await esperar(t);
      await t.tap(find.text('Guardar'));
      await esperar(t);
      expect(repo.revisiones.single.idBitTarea, isNull);
    });
  });

  group('flecha de volver', () {
    testWidgets('sin pila no hay flecha; con push sí, y vuelve', (t) async {
      if (!dotenv.isInitialized) dotenv.testLoad(fileInput: '');
      t.view.physicalSize = const Size(1000, 900);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final repo = LimpiezaFalsa();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder:
                (c, _) => Scaffold(
                  body: TextButton(
                    onPressed: () => c.push('/limpieza'),
                    child: const Text('IR'),
                  ),
                ),
          ),
          GoRoute(
            path: '/limpieza',
            builder: (_, __) => const LimpiezaScreen(),
          ),
        ],
        initialLocation: '/limpieza',
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [limpiezaRepoProvider.overrideWithValue(repo)],
          child: MaterialApp.router(
            theme: AppTheme().getTheme(),
            routerConfig: router,
          ),
        ),
      );
      await esperar(t);
      expect(find.byTooltip('Volver'), findsNothing);

      router.go('/');
      await esperar(t);
      await t.tap(find.text('IR'));
      await esperar(t);
      expect(find.byTooltip('Volver'), findsOneWidget);

      await t.tap(find.byTooltip('Volver'));
      await esperar(t);
      expect(find.text('IR'), findsOneWidget);
    });
  });
}
