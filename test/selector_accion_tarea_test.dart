import 'package:bosque_flutter/core/state/accion_tarea_rutinaria_provider.dart';
import 'package:bosque_flutter/data/repositories/accion_tarea_rutinaria_impl.dart';
import 'package:bosque_flutter/domain/entities/accion_tarea_rutinaria_entity.dart';
import 'package:bosque_flutter/presentation/widgets/tareas-rutinarias/selector_accion_tarea.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio vacío: construir el real inicializa Dio, que el test no tiene.
class _RepoFalso extends Fake implements AccionTareaRutinariaImpl {}

/// Notificador con acciones fijas: no llama al backend.
class _AccionesFijas extends AccionTareaRutinariaNotifier {
  _AccionesFijas() : super(_RepoFalso()) {
    state = AccionTareaRutinariaState(
      items: [
        AccionTareaRutinariaEntity(idATR: 1, descripcionAccion: '- Ninguna -', estado: 1, audUsuario: 0),
        AccionTareaRutinariaEntity(idATR: 13, descripcionAccion: 'Realizar limpieza de predios', estado: 1, audUsuario: 0),
        AccionTareaRutinariaEntity(idATR: 99, descripcionAccion: 'Acción dada de baja', estado: 0, audUsuario: 0),
      ],
    );
  }

  @override
  Future<void> cargar() async {}
}

Widget _montar({int? valor, bool habilitado = true, ValueChanged<int?>? onChanged}) {
  return ProviderScope(
    overrides: [accionTareaRutinariaProvider.overrideWith((ref) => _AccionesFijas())],
    child: MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SelectorAccionTarea(
            valor: valor,
            habilitado: habilitado,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('ofrece solo acciones activas y sin la «Ninguna»', (tester) async {
    await tester.pumpWidget(_montar());
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();

    expect(find.text('Realizar limpieza de predios'), findsOneWidget);
    expect(find.text('- Ninguna -'), findsNothing);
    expect(find.text('Acción dada de baja'), findsNothing);
  });

  testWidgets('elegir una acción avisa su idATR', (tester) async {
    int? elegido;
    await tester.pumpWidget(_montar(onChanged: (v) => elegido = v));
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Realizar limpieza de predios').last);
    await tester.pumpAndSettle();

    expect(elegido, 13);
  });

  testWidgets('deshabilitado no abre el menú y avisa el motivo', (tester) async {
    await tester.pumpWidget(_montar(valor: 13, habilitado: false));
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();

    expect(find.textContaining('no se cambia desde aquí'), findsOneWidget);
    expect(find.text('Sin acción'), findsNothing);
  });
}
