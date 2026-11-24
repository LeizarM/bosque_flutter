import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_config.dart';

/// Configuración de limpieza (`tacTareas/LimpiezaConfig`): predios, elementos
/// y qué elementos tiene cada predio y desde cuándo.
class LimpiezaConfigScreen extends StatelessWidget {
  const LimpiezaConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, c) {
            final compacto = Aire.de(c.maxWidth) == Aire.justo;
            return Column(
              children: [
                EncabezadoLimpieza(
                  icono: Icons.tune_rounded,
                  titulo: 'Configuración de limpieza',
                  compacto: compacto,
                ),
                const TabBar(
                  tabs: [
                    Tab(text: 'Predios'),
                    Tab(text: 'Elementos'),
                    Tab(text: 'Asignación'),
                  ],
                ),
                const Divider(height: 1),
                Expanded(
                  child: TabBarView(
                    children: [
                      PestanaPredios(compacto: compacto),
                      PestanaElementos(compacto: compacto),
                      PestanaAsignacion(compacto: compacto),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
