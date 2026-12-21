/// Botón «Precios por tonelada» de la pestaña Grupos SAP: baja el Excel del reporte
/// (disponible de SAP, costo promedio por tonelada y listas 1 a 12). Los datos los arma
/// la base (`p_list_grupoFamiliaSap` 'R'); la app solo pide el archivo y lo guarda.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/presentation/widgets/precios/generacion_propuesta.dart';
import 'package:bosque_flutter/presentation/widgets/precios/pdf_precios.dart';

class BotonReporteTonelada extends ConsumerWidget {
  const BotonReporteTonelada({super.key, required this.compacto});

  final bool compacto;

  Future<void> _bajar(
    BuildContext context,
    WidgetRef ref, {
    required bool soloConDisponible,
  }) async {
    final cerrarEspera = mostrarEsperaDePrecios(
      context,
      'Armando el reporte con los datos de SAP… puede tardar unos minutos.',
    );
    try {
      final archivo = await ref
          .read(preciosRepositoryProvider)
          .reportePreciosPorTonelada(soloConDisponible: soloConDisponible);
      cerrarEspera();
      if (!context.mounted) return;

      final hoy = DateTime.now();
      final nombre =
          'PreciosPorTonelada-${hoy.year}'
          '${hoy.month.toString().padLeft(2, '0')}'
          '${hoy.day.toString().padLeft(2, '0')}.xlsx';
      final guardado = await guardarXlsx(archivo, nombre);
      if (!context.mounted) return;
      if (guardado) avisar(context, 'Se descargó $nombre.');
    } catch (e) {
      cerrarEspera();
      if (!context.mounted) return;
      avisar(context, textoParaUsuario(e), esError: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<bool>(
      tooltip: 'Excel de precios por tonelada',
      onSelected: (solo) => _bajar(context, ref, soloConDisponible: solo),
      itemBuilder:
          (_) => const [
            PopupMenuItem(value: true, child: Text('Solo artículos con stock')),
            PopupMenuItem(value: false, child: Text('Todos los artículos')),
          ],
      child:
          compacto
              ? const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.table_view_outlined),
              )
              : IgnorePointer(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.table_view_outlined, size: 18),
                  label: const Text('Precios por tonelada'),
                ),
              ),
    );
  }
}
