import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/state/empresas_sucursales_provider.dart';
import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/domain/entities/empresa_entity.dart';
import 'package:bosque_flutter/domain/entities/sucursal_entity.dart';
import 'package:bosque_flutter/presentation/screens/limpieza/limpieza_config_screen.dart';

import 'fakes/arnes_hex.dart';
import 'fakes/repositorio_limpieza.dart';

/// Configuración de limpieza: las tres pestañas sin desbordes y el alta de un predio.
void main() {
  setUpAll(cargarFuentesHex);

  late LimpiezaFalsa repo;
  setUp(() => repo = LimpiezaFalsa());

  final sucursal = SucursalEntity(
    codSucursal: 3,
    nombre: 'Sucursal La Paz',
    codEmpresa: 1,
    codCiudad: 1,
    audUsuarioI: 1,
    empresa: EmpresaEntity(
      codEmpresa: 1,
      nombre: 'Esppapel',
      codPadre: 0,
      sigla: 'ESP',
      audUsuario: 1,
    ),
    nombreCiudad: 'La Paz',
    codSucursalPlanilla: 0,
    nombrePlanilla: '',
    nombreEmpresa: 'Esppapel',
  );

  Future<void> montar(
    WidgetTester t, {
    double ancho = 1400,
    double letra = 1,
  }) async {
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await montarHex(
      t,
      const LimpiezaConfigScreen(),
      ancho: ancho,
      overrides: [
        limpiezaRepoProvider.overrideWithValue(repo),
        listaSucursalesProvider.overrideWith((ref) async => [sucursal]),
      ],
    );
    await esperar(t);
  }

  for (final ancho in [390.0, 600.0, 800.0, 1400.0]) {
    testWidgets(
      'las tres pestañas sin desborde a ${ancho.toInt()} px y letra 160 %',
      (t) async {
        await montar(t, ancho: ancho, letra: 1.6);
        expect(find.text('Predio Central'), findsWidgets);
        for (final pestana in ['Elementos', 'Asignación']) {
          await t.tap(find.text(pestana));
          await esperar(t);
          expect(t.takeException(), isNull, reason: pestana);
        }
        expect(find.text('Gradas'), findsWidgets);
      },
    );
  }

  testWidgets('crear un predio pide nombre y sucursal y guarda', (t) async {
    await montar(t, ancho: 1400);
    await t.tap(find.text('Nuevo predio'));
    await esperar(t);
    await t.tap(find.text('Guardar'));
    await t.pump();
    expect(find.text('Obligatorio'), findsOneWidget);
    expect(repo.prediosGuardados, isEmpty);

    await t.enterText(find.byType(TextField), 'Predio Este');
    // Primero la empresa; recién entonces se habilita la sucursal.
    await t.tap(find.byType(DropdownButtonFormField<int?>).first);
    await esperar(t);
    await t.tap(find.text('Esppapel').last);
    await esperar(t);
    await t.tap(find.byType(DropdownButtonFormField<int?>).last);
    await esperar(t);
    await t.tap(find.text('Sucursal La Paz').last);
    await esperar(t);
    await t.tap(find.text('Guardar'));
    await esperar(t);

    final p = repo.prediosGuardados.single;
    expect(p.nombre, 'Predio Este');
    expect(p.codSucursal, BigInt.from(3));
    expect(p.idPredio, isNull);
  });
}
