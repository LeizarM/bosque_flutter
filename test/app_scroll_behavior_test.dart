import 'package:bosque_flutter/core/theme/app_scroll_behavior.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lista lateral con primary:false y pagina con Scrollbar fija no revientan al redimensionar', (t) async {
    Future<void> tam(double w) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      await t.pumpAndSettle();
    }
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(MaterialApp(
      scrollBehavior: const AppScrollBehavior(),
      home: Builder(builder: (c) {
        final chico = MediaQuery.sizeOf(c).width < 800;
        return Scaffold(
          drawer: chico ? Drawer(child: ListView(primary: false, children: [for (var i = 0; i < 50; i++) Text('m$i')])) : null,
          body: Row(children: [
            if (!chico) SizedBox(width: 250, child: ListView(primary: false, children: [for (var i = 0; i < 50; i++) Text('m$i')])),
            Expanded(child: Scrollbar(thumbVisibility: true, child: SingleChildScrollView(child: Column(children: [for (var i = 0; i < 80; i++) Text('f$i')])))),
          ]),
        );
      }),
    ));
    await tam(1200);
    await tam(500);
    await tam(1200);
    await tam(300);
    expect(t.takeException(), isNull);
  });
}
