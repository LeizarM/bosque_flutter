import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/presentation/screens/limpieza/limpieza_screen.dart';

import 'fakes/arnes_hex.dart';
import 'fakes/repositorio_limpieza.dart';

/// «Limpieza de hoy»: tarjetas con interruptor en móvil, tabla con casillas
/// en ancho, el rechazo del servidor a la vista y sin desbordes a 160 % de letra.
void main() {
  setUpAll(cargarFuentesHex);

  late LimpiezaFalsa repo;
  setUp(() => repo = LimpiezaFalsa());

  Future<void> montar(
    WidgetTester t, {
    double ancho = 1400,
    double letra = 1.0,
  }) async {
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await montarHex(
      t,
      const LimpiezaScreen(),
      ancho: ancho,
      overrides: [limpiezaRepoProvider.overrideWithValue(repo)],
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
        expect(find.textContaining('Gradas'), findsWidgets);
      });
    }
  }

  testWidgets('móvil: tarjetas con interruptor, sin tabla ni casillas', (
    t,
  ) async {
    await montar(t, ancho: 390);
    expect(find.byType(Switch), findsNWidgets(3));
    expect(find.byType(Checkbox), findsNothing);
    expect(find.text('ELEMENTO'), findsNothing);
    // El segundo predio está plegado: el acordeón no lo abre solo.
    expect(find.text('Predio Norte'), findsOneWidget);
    expect(find.text('0 de 3 limpiados'), findsNWidgets(2));
  });

  testWidgets(
    'ancho: lista de predios y tabla con casillas, sin interruptores',
    (t) async {
      await montar(t, ancho: 1400);
      expect(find.byType(Checkbox), findsNWidgets(3));
      expect(find.byType(Switch), findsNothing);
      expect(find.text('ELEMENTO'), findsOneWidget);
      expect(find.text('Predio Norte'), findsOneWidget);
    },
  );

  testWidgets('móvil: tocar el interruptor marca y sube el avance', (t) async {
    await montar(t, ancho: 390);
    await t.tap(find.byType(Switch).first);
    await esperar(t);

    expect(repo.marcas, hasLength(1));
    expect(repo.marcas.first.limpiado, isTrue);
    expect(repo.marcas.first.idPredio, BigInt.one);
    expect(find.text('1 de 3 limpiados'), findsOneWidget);
  });

  testWidgets('ancho: la casilla marca y desmarca', (t) async {
    await montar(t, ancho: 1400);
    await t.tap(find.byType(Checkbox).first);
    await esperar(t);
    expect(find.text('1 de 3 limpiados'), findsOneWidget);

    await t.tap(find.byType(Checkbox).first);
    await esperar(t);
    expect(repo.marcas.map((m) => m.limpiado), [true, false]);
    expect(find.text('0 de 3 limpiados'), findsNWidgets(2));
  });

  testWidgets('ancho: elegir otro predio muestra sus elementos', (t) async {
    await montar(t, ancho: 1400);
    await t.tap(find.text('Predio Norte'));
    await esperar(t);
    await t.tap(find.byType(Checkbox).first);
    await esperar(t);
    expect(repo.marcas.single.idPredio, BigInt.two);
  });

  testWidgets('la observación viaja con la marca', (t) async {
    await montar(t, ancho: 1400);
    await t.tap(find.byTooltip('Observación').first);
    await esperar(t);
    await t.enterText(find.byType(TextField), 'Falta jabón');
    await t.tap(find.text('Guardar'));
    await esperar(t);

    expect(repo.marcas.single.obs, 'Falta jabón');
    expect(repo.marcas.single.limpiado, isFalse);
  });

  testWidgets('un 400 (feriado) se muestra y no deja marca falsa', (t) async {
    repo.rechazo = 'Hoy es feriado: no corresponde limpiar.';
    await montar(t, ancho: 390);
    await t.tap(find.byType(Switch).first);
    await esperar(t);

    expect(find.textContaining('feriado'), findsOneWidget);
    expect(repo.marcas, isEmpty);
    expect(find.text('0 de 3 limpiados'), findsNWidgets(2));
  });
}
