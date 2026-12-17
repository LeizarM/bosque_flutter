import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/presentation/widgets/tickets/ttk_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('La lista de números disponibles genera un PDF', () async {
    final bytes = await ttkPdfNumerosDisponibles([
      for (var n = 2; n <= 83; n += 3) n,
    ], nombreEvento: 'Evento de prueba');
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
