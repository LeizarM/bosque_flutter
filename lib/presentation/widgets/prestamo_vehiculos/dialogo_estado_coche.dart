import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';

enum ModoCoche { entrega, recepcion }

/// Las 5 zonas del coche, en el orden de las claves 1..5 que usa el backend.
const zonasCoche = ['Laterales', 'Interior', 'Delantera', 'Trasera', 'Capote'];

/// Entrega y recepción son el mismo formulario: kilometraje, combustible y la
/// condición de cada zona del coche. En la recepción las 5 zonas son obligatorias:
/// quien recibe el vehículo verifica su estado. Devuelve el mapa que consume
/// `registerPrestamo` (los `*Aux` van como "1,2,3").
class DialogoEstadoCoche extends ConsumerStatefulWidget {
  const DialogoEstadoCoche({
    super.key,
    required this.modo,
    required this.solicitud,
  });

  final ModoCoche modo;
  final PrestamoChoferEntity solicitud;

  @override
  ConsumerState<DialogoEstadoCoche> createState() => _DialogoEstadoCocheState();
}

class _DialogoEstadoCocheState extends ConsumerState<DialogoEstadoCoche> {
  final _form = GlobalKey<FormState>();
  final _km = TextEditingController();
  double _combustible = 0;
  int? _chofer;

  /// Condiciones elegidas por zona (ids de tpre_estado).
  final List<Set<int>> _zonas = List.generate(5, (_) => <int>{});

  bool get _esRecepcion => widget.modo == ModoCoche.recepcion;
  bool get _pideChofer =>
      !_esRecepcion && widget.solicitud.requiereChofer == 1;

  List<String> get _faltantes => [
    for (var i = 0; i < _zonas.length; i++)
      if (_zonas[i].isEmpty) zonasCoche[i],
  ];

  /// Solo la recepción obliga a verificar las 5 zonas.
  bool get _puedeConfirmar => !_esRecepcion || _faltantes.isEmpty;

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  void _alternar(int zona, int idEst, bool elegido) => setState(() {
    elegido ? _zonas[zona].add(idEst) : _zonas[zona].remove(idEst);
  });

  void _confirmar() {
    if (!(_form.currentState?.validate() ?? false) || !_puedeConfirmar) return;
    final user = ref.read(userProvider);
    final s = widget.solicitud;
    final km = double.parse(_km.text.replaceAll(',', '.'));
    String aux(int zona) => (_zonas[zona].toList()..sort()).join(',');

    Navigator.of(context).pop(
      _esRecepcion
          ? {
            'idPrestamo': s.idPrestamo,
            'kilometrajeRecepcion': km,
            'nivelCombustibleRecepcion': _combustible.round(),
            'estadoLateralRecepcionAux': aux(0),
            'estadoInteriorRecepcionAux': aux(1),
            'estadoDelanteraRecepcionAux': aux(2),
            'estadoTraseraRecepcionAux': aux(3),
            'estadoCapoteRecepcionAux': aux(4),
            'audUsuario': user?.codUsuario ?? 0,
          }
          : {
            'idPrestamo': 0,
            'idCoche': s.idCoche,
            'idSolicitud': s.idSolicitud,
            'codSucursal': user?.codSucursal ?? 0,
            'codEmpChoferSolicitado': _pideChofer ? _chofer : 0,
            'codEmpEntregadoPor': user?.codEmpleado ?? 0,
            'kilometrajeEntrega': km,
            'nivelCombustibleEntrega': _combustible.round(),
            'estadoLateralesEntregaAux': aux(0),
            'estadoInteriorEntregaAux': aux(1),
            'estadoDelanteraEntregaAux': aux(2),
            'estadoTraseraEntregaAux': aux(3),
            'estadoCapoteEntregaAux': aux(4),
            'audUsuario': user?.codUsuario ?? 0,
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.solicitud;
    final estados = ref.watch(estadosPrestamoProvider);
    final faltantes = _faltantes;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.l),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Esp.xl, Esp.l, Esp.xl, Esp.s),
              child: Row(
                children: [
                  Icon(
                    _esRecepcion
                        ? Icons.assignment_return_outlined
                        : Icons.key_outlined,
                    color: cs.primary,
                  ),
                  const SizedBox(width: Esp.m),
                  Expanded(
                    child: Text(
                      _esRecepcion
                          ? 'Registrar devolución'
                          : 'Registrar entrega',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Esp.xl),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DatoPrestamo('Solicitante', s.solicitante),
                      DatoPrestamo('Vehículo', s.coche),
                      DatoPrestamo('Motivo', s.motivo),
                      if (_esRecepcion)
                        const NotaDelDato(
                          texto:
                              'Quien recibe el vehículo verifica su estado: elige la condición de cada zona antes de registrar la devolución.',
                        ),
                      const SizedBox(height: Esp.l),
                      TextFormField(
                        controller: _km,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText:
                              _esRecepcion
                                  ? 'Kilometraje de recepción'
                                  : 'Kilometraje de entrega',
                          helperText:
                              _esRecepcion
                                  ? 'No puede ser menor al de la entrega.'
                                  : null,
                          suffixText: 'km',
                          prefixIcon: const Icon(Icons.speed),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final km = double.tryParse(
                            (v ?? '').replaceAll(',', '.'),
                          );
                          return km == null || km <= 0
                              ? 'Ingrese un kilometraje mayor a 0'
                              : null;
                        },
                      ),
                      if (_pideChofer) ...[
                        const SizedBox(height: Esp.l),
                        _SelectorChofer(
                          valor: _chofer,
                          onCambio: (v) => setState(() => _chofer = v),
                        ),
                      ],
                      const SizedBox(height: Esp.l),
                      Text(
                        'Nivel de combustible: ${_combustible.round()} %',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Slider(
                        value: _combustible,
                        max: 100,
                        divisions: 20,
                        label: '${_combustible.round()} %',
                        onChanged: (v) => setState(() => _combustible = v),
                      ),
                      const SizedBox(height: Esp.s),
                      Text(
                        'Estado del vehículo',
                        style: context.tituloSeccion(),
                      ),
                      const SizedBox(height: Esp.s),
                      estados.when(
                        loading:
                            () => const Padding(
                              padding: EdgeInsets.all(Esp.l),
                              child: LinearProgressIndicator(),
                            ),
                        error:
                            (e, _) => MensajeError(
                              error: e,
                              compacto: true,
                              onReintentar:
                                  () => ref.invalidate(estadosPrestamoProvider),
                            ),
                        data:
                            (lista) => Column(
                              children: [
                                for (var z = 0; z < zonasCoche.length; z++)
                                  _ZonaCoche(
                                    titulo: zonasCoche[z],
                                    obligatoria: _esRecepcion,
                                    elegidas: _zonas[z],
                                    opciones: [
                                      for (final e in lista) (e.idEst, e.estado),
                                    ],
                                    onCambio:
                                        (id, v) => _alternar(z, id, v),
                                  ),
                              ],
                            ),
                      ),
                      if (_esRecepcion && faltantes.isNotEmpty)
                        NotaDelDato(
                          tono: TonoNota.aviso,
                          texto: 'Falta verificar: ${faltantes.join(', ')}.',
                        ),
                      const SizedBox(height: Esp.l),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Esp.xl, Esp.s, Esp.xl, Esp.l),
              child: Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: Esp.s,
                  runSpacing: Esp.s,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton.icon(
                      onPressed: _puedeConfirmar ? _confirmar : null,
                      icon: const Icon(Icons.check),
                      label: Text(
                        _esRecepcion ? 'Registrar devolución' : 'Registrar entrega',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una zona del coche con todas sus condiciones posibles como fichas.
class _ZonaCoche extends StatelessWidget {
  const _ZonaCoche({
    required this.titulo,
    required this.obligatoria,
    required this.elegidas,
    required this.opciones,
    required this.onCambio,
  });

  final String titulo;
  final bool obligatoria;
  final Set<int> elegidas;
  final List<(int, String)> opciones;
  final void Function(int idEst, bool elegido) onCambio;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final falta = obligatoria && elegidas.isEmpty;
    return Card(
      margin: const EdgeInsets.only(bottom: Esp.s),
      elevation: 0,
      shape: contornoSuperficie(cs, color: falta ? cs.error : null),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              falta ? '$titulo · elige al menos una condición' : titulo,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: falta ? cs.error : null,
              ),
            ),
            const SizedBox(height: Esp.s),
            Wrap(
              spacing: Esp.s,
              runSpacing: Esp.xs,
              children: [
                for (final (id, texto) in opciones)
                  FilterChip(
                    label: Text(texto),
                    selected: elegidas.contains(id),
                    onSelected: (v) => onCambio(id, v),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorChofer extends ConsumerWidget {
  const _SelectorChofer({required this.valor, required this.onCambio});
  final int? valor;
  final ValueChanged<int?> onCambio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(solicitudesPrestamosNotifierProvider);
    return DropdownButtonFormField<int>(
      value: valor,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Chofer asignado',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final c in state.choferes)
          DropdownMenuItem<int>(
            value: c.codEmpleado,
            child: Text('${c.nombreCompleto}', overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged:
          state.choferesStatus == FetchStatus.loading ? null : onCambio,
      validator: (v) => v == null ? 'Seleccione un chofer' : null,
    );
  }
}
