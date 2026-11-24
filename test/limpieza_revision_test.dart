import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/state/empresas_sucursales_provider.dart';
import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/domain/entities/empresa_entity.dart';
import 'package:bosque_flutter/domain/entities/sucursal_entity.dart';
import 'package:bosque_flutter/presentation/screens/limpieza/limpieza_revision_screen.dart';

import 'fakes/arnes_hex.dart';
import 'fakes/repositorio_limpieza.dart';

/// «Revisión de limpieza»: tarjetas en móvil, tabla en ancho, revisar,
/// eliminar y detalle; y sin desbordes a 160 % de letra.
void main() {
  setUpAll(cargarFuentesHex);

  late LimpiezaFalsa repo;
  setUp(() => repo = LimpiezaFalsa());

  final empresa = EmpresaEntity(
    codEmpresa: 1,
    nombre: 'Esppapel',
    codPadre: 0,
    sigla: 'ESP',
    audUsuario: 1,
  );
  final sucursales = [
    for (final (cod, nombre) in [
      (3, 'Sucursal La Paz'),
      (4, 'Sucursal El Alto'),
    ])
      SucursalEntity(
        codSucursal: cod,
        nombre: nombre,
        codEmpresa: 1,
        codCiudad: 1,
        audUsuarioI: 1,
        empresa: empresa,
        nombreCiudad: 'La Paz',
        codSucursalPlanilla: 0,
        nombrePlanilla: '',
      ),
  ];

  Future<void> montar(
    WidgetTester t, {
    double ancho = 1400,
    double letra = 1.0,
  }) async {
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await montarHex(
      t,
      const LimpiezaRevisionScreen(),
      ancho: ancho,
      overrides: [
        limpiezaRepoProvider.overrideWithValue(repo),
        listaSucursalesProvider.overrideWith((ref) async => sucursales),
      ],
    );
    await esperar(t);
  }

  for (final ancho in [390.0, 600.0, 800.0, 1400.0]) {
    for (final letra in [1.0, 1.6]) {
      testWidgets('sin desborde a ${ancho.toInt()} px, letra $letra', (
        t,
      ) async {
        await montar(t, ancho: ancho, letra: letra);
        expect(t.takeException(), isNull);
        expect(find.text('Predio Central'), findsWidgets);
        expect(find.text('Predio Sur'), findsWidgets);
      });
    }
  }

  testWidgets('móvil: tarjetas con porcentaje, sin encabezados de tabla', (
    t,
  ) async {
    await montar(t, ancho: 390);
    expect(find.text('ESPERADOS'), findsNothing);
    expect(find.text('77 %'), findsOneWidget); // 20 de 26
    expect(find.text('20 de 26 limpiezas'), findsOneWidget);
    expect(find.text('Revisar'), findsNWidgets(3));
  });

  testWidgets('ancho: tabla con esperados, cumplidos y porcentaje', (t) async {
    await montar(t, ancho: 1400);
    expect(find.text('ESPERADOS'), findsOneWidget);
    expect(find.text('CUMPLIDOS'), findsOneWidget);
    expect(find.text('77 %'), findsOneWidget);
    expect(find.text('100 %'), findsOneWidget);
    expect(find.byTooltip('Revisar'), findsNWidgets(3));
    expect(find.text('Revisar'), findsNothing);
  });

  testWidgets('el estado se dice con palabra e icono, no solo con color', (
    t,
  ) async {
    await montar(t, ancho: 1400);
    for (final texto in ['Pendiente', 'Aprobado', 'Observado']) {
      // Una vez en el resumen y otra en la fila.
      expect(find.text(texto), findsNWidgets(2));
    }
    expect(find.byIcon(Icons.check_circle_outline), findsWidgets);
  });

  testWidgets(
    'ancho: revisar como observado guarda estado 2 con la observación',
    (t) async {
      await montar(t, ancho: 1400);
      await t.tap(find.byTooltip('Revisar').first);
      await esperar(t);
      await t.tap(find.widgetWithText(ListTile, 'Observado'));
      await t.pump();
      await t.enterText(find.byType(TextField), 'Faltó el baño');
      await t.tap(find.text('Guardar'));
      await esperar(t);

      expect(repo.revisiones, hasLength(1));
      final r = repo.revisiones.single;
      expect(r.idPredio, BigInt.one);
      expect(r.estado, 2);
      expect(r.obs, 'Faltó el baño');
      expect(r.idRevision, isNull);
    },
  );

  testWidgets('móvil: revisar abre una hoja y guarda aprobado', (t) async {
    await montar(t, ancho: 390);
    await t.tap(find.text('Revisar').first);
    await esperar(t);
    await t.tap(find.text('Guardar'));
    await esperar(t);

    expect(repo.revisiones.single.estado, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('eliminar revisión pide confirmación', (t) async {
    await montar(t, ancho: 1400);
    await t.tap(find.byTooltip('Eliminar revisión').at(1));
    await esperar(t);
    expect(find.text('Eliminar revisión'), findsOneWidget);
    expect(repo.revisionesEliminadas, isEmpty);

    await t.tap(find.text('Eliminar'));
    await esperar(t);
    expect(repo.revisionesEliminadas, [BigInt.from(5)]);
  });

  testWidgets('sin revisión no se puede eliminar', (t) async {
    await montar(t, ancho: 1400);
    final boton = t.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.delete_outline_rounded).first,
    );
    expect(boton.onPressed, isNull);
  });

  testWidgets('detalle del predio: limpiezas del mes y sus elementos', (
    t,
  ) async {
    await montar(t, ancho: 1400);
    await t.tap(find.byTooltip('Ver detalle').first);
    await esperar(t);
    expect(find.text('05/10/2026'), findsOneWidget);

    await t.tap(find.text('05/10/2026'));
    await esperar(t);
    expect(find.text('Gradas'), findsOneWidget);
    expect(find.text('Oficinas'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
