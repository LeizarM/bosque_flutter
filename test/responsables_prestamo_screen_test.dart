import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/responsables_prestamo_provider.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:bosque_flutter/presentation/screens/prestamo_vehiculos/responsables_prestamo_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// La lista de responsables del préstamo: tabla en ancho, tarjetas en móvil, y solo un
/// aprobador ve las acciones de editar. Se sustituyen los providers, no se llama al backend.
const _aprobador = ResponsablePrestamoEntity(
  idResp: 1,
  codEmpleado: 172,
  nombreCompleto: 'Ana Aprobadora',
  puedeAprobar: true,
  puedeEntregar: true,
);
const _chofer = ResponsablePrestamoEntity(
  idResp: 2,
  codEmpleado: 27,
  nombreCompleto: 'Carlos Chofer',
  puedeAprobar: false,
  puedeEntregar: true,
);

Future<void> _abrir(
  WidgetTester tester, {
  required double ancho,
  List<ResponsablePrestamoEntity> lista = const [_aprobador, _chofer],
  bool puedeAprobar = true,
  double letra = 1.0,
}) async {
  tester.view.physicalSize = Size(ancho, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        responsablesPrestamoProvider.overrideWith((ref) async => lista),
        permisosPrestamoProvider.overrideWith(
          (ref) async => ResponsablePrestamoEntity(
            idResp: 0,
            codEmpleado: 172,
            nombreCompleto: '',
            puedeAprobar: puedeAprobar,
            puedeEntregar: false,
          ),
        ),
      ],
      child: MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(letra)),
              child: child!,
            ),
        home: const ResponsablesPrestamoScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('en ancho: tabla con permisos y acciones para un aprobador', (
    tester,
  ) async {
    await _abrir(tester, ancho: 1400);

    expect(find.text('Ana Aprobadora'), findsOneWidget);
    expect(find.text('Carlos Chofer'), findsOneWidget);
    expect(find.text('Empleado'), findsOneWidget); // cabecera de la tabla
    expect(find.text('Aprueba'), findsOneWidget);
    expect(find.text('Entrega y recibe'), findsNWidgets(2));
    expect(find.byTooltip('Cambiar permisos'), findsNWidgets(2));
    expect(find.text('Agregar responsable'), findsOneWidget);
  });

  testWidgets('en móvil: tarjetas con menú, sin cabecera de tabla', (
    tester,
  ) async {
    await _abrir(tester, ancho: 390);

    expect(find.text('Empleado'), findsNothing);
    expect(find.byType(PopupMenuButton<String>), findsNWidgets(2));
    expect(find.text('Carlos Chofer'), findsOneWidget);
  });

  testWidgets('quien no aprueba ve la lista pero no puede editarla', (
    tester,
  ) async {
    await _abrir(tester, ancho: 1400, puedeAprobar: false);

    expect(find.text('Carlos Chofer'), findsOneWidget);
    expect(find.byTooltip('Cambiar permisos'), findsNothing);
    expect(find.text('Agregar responsable'), findsNothing);
    expect(find.textContaining('Solo un aprobador'), findsOneWidget);
  });

  testWidgets('sin responsables explica qué falta', (tester) async {
    await _abrir(tester, ancho: 800, lista: const []);

    expect(find.text('No hay responsables'), findsOneWidget);
  });

  for (final ancho in [390.0, 600.0, 800.0, 1400.0]) {
    testWidgets('sin overflow a ${ancho.toInt()} px con la letra al 160 %', (
      tester,
    ) async {
      await _abrir(tester, ancho: ancho, letra: 1.6);

      expect(tester.takeException(), isNull);
      expect(find.text('Ana Aprobadora'), findsOneWidget);
    });
  }
}
