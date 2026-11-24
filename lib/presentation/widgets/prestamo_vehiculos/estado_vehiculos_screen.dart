import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';

/// Qué coches se pueden pedir ahora y por qué no los otros (prestado, en ruta, inactivo).
/// Es el cuerpo de una pestaña: no trae Scaffold ni barra propia.
class EstadoVehiculosScreen extends ConsumerStatefulWidget {
  const EstadoVehiculosScreen({super.key});

  @override
  ConsumerState<EstadoVehiculosScreen> createState() =>
      _EstadoVehiculosScreenState();
}

enum _FiltroDisponibilidad {
  todos('Todos'),
  libres('Disponibles'),
  ocupados('No disponibles');

  const _FiltroDisponibilidad(this.texto);
  final String texto;
}

/// "Ciudad - Marca Clase; PLACA" → (sucursal, vehículo).
(String, String) _partesCoche(String coche) {
  final i = coche.indexOf(' - ');
  return i < 0 ? ('', coche) : (coche.substring(0, i), coche.substring(i + 3));
}

class _EstadoVehiculosScreenState extends ConsumerState<EstadoVehiculosScreen> {
  _FiltroDisponibilidad _disponibilidad = _FiltroDisponibilidad.todos;
  String _sucursal = 'TODAS';

  @override
  void initState() {
    super.initState();
    // Lo libre cambia con las rutas: al abrir la pestaña se pide de nuevo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(cochesDisponiblesProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final coches = ref.watch(cochesDisponiblesProvider);
    return coches.when(
      loading: () => const EsqueletoLista(),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar: () => ref.invalidate(cochesDisponiblesProvider),
          ),
      data: _contenido,
    );
  }

  Widget _contenido(List<SolicitudChoferEntity> todos) {
    final sucursales = <String>{for (final c in todos) _partesCoche(c.coche).$1}
      ..remove('');
    final sucursalActiva = sucursales.contains(_sucursal) ? _sucursal : 'TODAS';

    final visibles =
        todos.where((c) {
          final okEstado = switch (_disponibilidad) {
            _FiltroDisponibilidad.todos => true,
            _FiltroDisponibilidad.libres => c.disponible == 1,
            _FiltroDisponibilidad.ocupados => c.disponible != 1,
          };
          return okEstado &&
              (sucursalActiva == 'TODAS' ||
                  _partesCoche(c.coche).$1 == sucursalActiva);
        }).toList();

    final libres = todos.where((c) => c.disponible == 1).length;

    return Column(
      children: [
        PanelFiltros(
          resumen:
              '${visibles.length} de ${todos.length} vehículos · $libres disponibles',
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final f in _FiltroDisponibilidad.values)
                  ChoiceChip(
                    label: Text(f.texto),
                    selected: _disponibilidad == f,
                    onSelected: (_) => setState(() => _disponibilidad = f),
                  ),
              ],
            ),
            SizedBox(
              width: 260,
              child: DropdownButtonFormField<String>(
                value: sucursalActiva,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Sucursal',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: 'TODAS', child: Text('Todas')),
                  for (final s in (sucursales.toList()..sort()))
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _sucursal = v ?? 'TODAS'),
              ),
            ),
          ],
        ),
        Expanded(
          child:
              visibles.isEmpty
                  ? MensajeVacio(
                    icono: Icons.directions_car_outlined,
                    titulo: 'No hay vehículos para mostrar',
                    detalle:
                        todos.isEmpty
                            ? 'No hay vehículos activos registrados. Avisa al administrador.'
                            : 'Ningún vehículo coincide con los filtros. Cambia el filtro para ver los demás.',
                  )
                  : ListaPrestamo<SolicitudChoferEntity>(
                    items: visibles,
                    columnas: const [
                      ColumnaPrestamo('Sucursal', flex: 2),
                      ColumnaPrestamo('Vehículo', flex: 4),
                      ColumnaPrestamo('Estado', flex: 3),
                      ColumnaPrestamo('Lo usa', flex: 4),
                    ],
                    celdas:
                        (c) => [
                          CeldaTexto(_partesCoche(c.coche).$1),
                          CeldaTexto(_partesCoche(c.coche).$2),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _etiqueta(c),
                          ),
                          CeldaTexto(
                            c.usuarioCoche.isEmpty ? '--' : c.usuarioCoche,
                          ),
                        ],
                    tarjeta:
                        (c) => TarjetaPrestamo(
                          titulo: _partesCoche(c.coche).$2,
                          etiqueta: _etiqueta(c),
                          datos: [
                            ('Sucursal', _partesCoche(c.coche).$1),
                            if (c.usuarioCoche.isNotEmpty)
                              ('Lo usa', c.usuarioCoche),
                          ],
                        ),
                  ),
        ),
      ],
    );
  }

  Widget _etiqueta(SolicitudChoferEntity c) => Etiqueta(
    texto: _textoEstado(c),
    tono: c.disponible == 1 ? TonoEtiqueta.exito : TonoEtiqueta.error,
  );
}

/// Dice por qué no está disponible: el SP arma el motivo con «En ruta de entregas…»,
/// «Prestado, pendiente de devolucion…» o «Reservado, solicitud aprobada…».
String _textoEstado(SolicitudChoferEntity c) {
  if (c.disponible == 1) return 'Disponible';
  if (c.motivoCoche.startsWith('En ruta')) return 'En ruta';
  if (c.motivoCoche.startsWith('Prestado')) return 'Prestado';
  if (c.motivoCoche.startsWith('Reservado')) return 'Reservado';
  return 'No disponible';
}
