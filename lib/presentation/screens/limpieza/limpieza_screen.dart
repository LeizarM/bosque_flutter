import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_marcacion.dart';

/// Limpieza de hoy (`tacTareas/Limpieza`): el empleado marca qué limpió en
/// cada predio de su sucursal.
class LimpiezaScreen extends ConsumerStatefulWidget {
  const LimpiezaScreen({super.key, this.nombreTarea});

  /// Nombre de la tarea desde la que se abrió; null si se entra sin tarea.
  final String? nombreTarea;

  @override
  ConsumerState<LimpiezaScreen> createState() => _LimpiezaScreenState();
}

class _LimpiezaScreenState extends ConsumerState<LimpiezaScreen> {
  BigInt? _elegido;

  String get _hoy {
    final d = DateTime.now();
    return fechaCorta(fechaIso(d));
  }

  @override
  Widget build(BuildContext context) {
    final predios = ref.watch(misPrediosProvider);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          // El ancho del cajón y no el de la ventana: el menú lateral se come su parte.
          final compacto = Aire.de(c.maxWidth) == Aire.justo;
          return Column(
            children: [
              EncabezadoLimpieza(
                icono: Icons.cleaning_services_rounded,
                titulo: '${widget.nombreTarea ?? 'Limpieza de hoy'} · $_hoy',
                compacto: compacto,
                acciones: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () => ref.invalidate(misPrediosProvider),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: predios.when(
                  loading: () => const EsqueletoLista(),
                  error:
                      (e, _) => MensajeError(
                        error: e,
                        onReintentar: () => ref.invalidate(misPrediosProvider),
                      ),
                  data: (lista) {
                    if (lista.isEmpty) {
                      return const VacioLimpieza(
                        texto: 'No tienes predios para limpiar hoy.',
                      );
                    }
                    return compacto
                        ? _Movil(predios: lista)
                        : _Ancho(
                          predios: lista,
                          elegido: _elegido ?? lista.first.idPredio,
                          ancho: c.maxWidth,
                          onElegir: (id) => setState(() => _elegido = id),
                        );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Movil extends StatelessWidget {
  const _Movil({required this.predios});

  final List<PredioEntity> predios;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Esp.m),
      children: [
        for (var i = 0; i < predios.length; i++)
          TarjetaPredioMovil(
            key: ValueKey(predios[i].idPredio),
            predio: predios[i],
            abierto: i == 0,
          ),
      ],
    );
  }
}

class _Ancho extends StatelessWidget {
  const _Ancho({
    required this.predios,
    required this.elegido,
    required this.ancho,
    required this.onElegir,
  });

  final List<PredioEntity> predios;
  final BigInt? elegido;
  final double ancho;
  final ValueChanged<BigInt?> onElegir;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final actual = predios.firstWhere(
      (p) => p.idPredio == elegido,
      orElse: () => predios.first,
    );
    final detalle = ListView(
      padding: const EdgeInsets.all(Esp.xl),
      children: [
        Text(actual.nombre, style: Theme.of(context).textTheme.titleMedium),
        if (actual.nombreSucursal.isNotEmpty)
          Text(actual.nombreSucursal, style: context.apagado()),
        const SizedBox(height: Esp.m),
        ElementosPredio(
          key: ValueKey(actual.idPredio),
          predio: actual,
          compacto: false,
        ),
      ],
    );
    // Un solo predio: no hace falta la columna de selección.
    if (predios.length == 1) return detalle;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: ancho < 800 ? 220 : 300,
          child: ListView.separated(
            padding: const EdgeInsets.all(Esp.m),
            itemCount: predios.length,
            separatorBuilder: (_, __) => const SizedBox(height: Esp.xs),
            itemBuilder:
                (_, i) => ItemPredioLista(
                  predio: predios[i],
                  elegido: predios[i].idPredio == actual.idPredio,
                  onTap: () => onElegir(predios[i].idPredio),
                ),
          ),
        ),
        VerticalDivider(width: 1, color: cs.outlineVariant),
        Expanded(child: detalle),
      ],
    );
  }
}
