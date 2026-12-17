import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/domain/entities/historial_prestamo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/historial_prestamos_vista.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _fila = HistorialPrestamoEntity(
  idSolicitud: 16,
  fechaSolicitud: '11/12/2026',
  solicitante: 'MARIA ANEIVA',
  cargo: 'GERENTE',
  coche: 'Volkswagen Camion ; 3063-AES',
  motivo: 'TRASLADO',
  estado: 'Devuelto',
  fechaEntrega: '11/12/2026 09:48',
  fechaDevolucion: '11/12/2026 12:11',
  kilometrajeEntrega: 1000,
  kilometrajeRecepcion: 1023,
  entregadoPor: 'EDGAR',
  registradoPor: '',
);

Future<void> _montar(WidgetTester t, double ancho, List<HistorialPrestamoEntity> datos) async {
  t.view.physicalSize = Size(ancho, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        historialPrestamosProvider.overrideWith((ref, f) async => datos),
      ],
      child: const MaterialApp(
        home: Scaffold(body: HistorialPrestamosVista(codSucursal: 1)),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('kmRecorridos solo existe si ya se devolvió', () {
    expect(_fila.kmRecorridos, 23);
  });

  for (final ancho in [390.0, 1400.0]) {
    testWidgets('muestra el préstamo devuelto a $ancho px', (t) async {
      await _montar(t, ancho, [_fila]);
      expect(find.text('Devuelto'), findsOneWidget);
      expect(find.textContaining('3063-AES'), findsWidgets);
      expect(sinExcepciones(t), isTrue);
    });
  }

  testWidgets('sin datos explica qué hacer', (t) async {
    await _montar(t, 1400, []);
    expect(find.text('Sin préstamos en este rango'), findsOneWidget);
  });
}

bool sinExcepciones(WidgetTester t) => t.takeException() == null;
