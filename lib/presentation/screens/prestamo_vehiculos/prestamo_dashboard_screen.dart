import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart'
    as prestamo;
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/estado_vehiculos_screen.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/solicitud_vehiculos_screen.dart';

/// Pedir un vehículo: qué coches hay libres, las solicitudes propias y el alta.
/// Teléfono: pestañas abajo y botón flotante. Escritorio: selector arriba y el
/// botón en la misma barra.
class PrestamoDashboardScreen extends ConsumerStatefulWidget {
  const PrestamoDashboardScreen({super.key});

  @override
  ConsumerState<PrestamoDashboardScreen> createState() =>
      _PrestamoDashboardScreenState();
}

class _PrestamoDashboardScreenState
    extends ConsumerState<PrestamoDashboardScreen> {
  int _indice = 0;

  Future<void> _recargar() async {
    ref.invalidate(prestamo.cochesDisponiblesProvider);
    ref.invalidate(prestamo.tipoSolicitudesProvider);
    final codEmpleado = await ref.read(userProvider.notifier).getCodEmpleado();
    if (!mounted) return;
    await ref
        .read(prestamo.solicitudesNotifierProvider.notifier)
        .cargarSolicitudesEmpleado(codEmpleado);
  }

  Future<void> _nuevaSolicitud() async {
    final guardada = await showDialog<bool>(
      context: context,
      builder: (_) => const NuevaSolicitudDialog(),
    );
    if (guardada != true || !mounted) return;
    mostrarAviso(context, 'Solicitud enviada: queda pendiente de aprobación.');
    setState(() => _indice = 1);
    _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final chico = Aire.de(constraints.maxWidth).esChico;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Gestión de Vehículos',
              style: ResponsiveUtilsBosque.getTitleStyle(context),
            ),
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualizar',
                onPressed: _recargar,
              ),
            ],
          ),
          body: Column(
            children: [
              if (!chico)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.l, 0),
                  // Wrap: con letra grande el botón baja de renglón en vez de salirse.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Esp.m,
                    runSpacing: Esp.s,
                    children: [
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: 0,
                            icon: Icon(Icons.directions_car_outlined),
                            label: Text('Estado de vehículos'),
                          ),
                          ButtonSegment(
                            value: 1,
                            icon: Icon(Icons.assignment_outlined),
                            label: Text('Mis solicitudes'),
                          ),
                        ],
                        selected: {_indice},
                        onSelectionChanged:
                            (s) => setState(() => _indice = s.first),
                      ),
                      FilledButton.icon(
                        onPressed: _nuevaSolicitud,
                        icon: const Icon(Icons.add),
                        label: const Text('Nueva solicitud'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child:
                    _indice == 0
                        ? const EstadoVehiculosScreen()
                        : const SolicitudVehiculosScreen(),
              ),
            ],
          ),
          bottomNavigationBar:
              chico
                  ? NavigationBar(
                    selectedIndex: _indice,
                    onDestinationSelected: (i) => setState(() => _indice = i),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.directions_car_outlined),
                        selectedIcon: Icon(Icons.directions_car),
                        label: 'Vehículos',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.assignment_outlined),
                        selectedIcon: Icon(Icons.assignment),
                        label: 'Mis solicitudes',
                      ),
                    ],
                  )
                  : null,
          floatingActionButton:
              chico
                  ? FloatingActionButton.extended(
                    onPressed: _nuevaSolicitud,
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva solicitud'),
                  )
                  : null,
        );
      },
    );
  }
}

/// Formulario de alta. Los coches no disponibles se ven con su motivo pero no se
/// pueden elegir; igual el backend vuelve a validar y rechaza con el motivo.
class NuevaSolicitudDialog extends ConsumerStatefulWidget {
  const NuevaSolicitudDialog({super.key});

  @override
  ConsumerState<NuevaSolicitudDialog> createState() =>
      _NuevaSolicitudDialogState();
}

class _NuevaSolicitudDialogState extends ConsumerState<NuevaSolicitudDialog> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  final DateTime _fecha = DateTime.now();
  bool _requiereChofer = false;
  int? _tipo;
  SolicitudChoferEntity? _coche;
  String? _errorCoche;

  /// El tipo elegido se pide a nombre de un gerente: un encargado registra por él.
  bool _tipoParaGerente = false;
  ResponsablePrestamoEntity? _gerente;
  String? _errorGerente;

  String _cargo = '';
  int _codEmpleado = 0;
  int _codUsuario = 0;
  int _codSucursal = 0;
  bool _cargandoUsuario = true;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  Future<void> _cargarUsuario() async {
    final user = ref.read(userProvider.notifier);
    try {
      final cargo = await user.getCargo();
      final codEmpleado = await user.getCodEmpleado();
      final codUsuario = await user.getCodUsuario();
      final codSucursal = await user.getCodSucursal();
      if (!mounted) return;
      setState(() {
        _cargo = cargo.isEmpty ? 'Sin cargo asignado' : cargo;
        _codEmpleado = codEmpleado;
        _codUsuario = codUsuario;
        _codSucursal = codSucursal;
        _cargandoUsuario = false;
      });
    } catch (e) {
      console('Error cargando datos del usuario: $e');
      if (!mounted) return;
      setState(() => _cargandoUsuario = false);
      mostrarAviso(
        context,
        'No se pudieron leer tus datos. Cierra y vuelve a abrir la solicitud.',
        tono: TonoAviso.error,
      );
    }
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final valido = _form.currentState?.validate() ?? false;
    final sinGerente = _tipoParaGerente && _gerente == null;
    setState(() {
      _errorCoche = _coche == null ? 'Elige un coche disponible' : null;
      _errorGerente = sinGerente ? 'Elige el gerente a cuyo nombre sale' : null;
    });
    if (!valido || _coche == null || sinGerente) return;

    // A nombre de un gerente: el solicitante es él; quien registra lo pone el servidor (el token).
    final aNombreDe = _tipoParaGerente ? _gerente : null;
    final solicitud = SolicitudChoferEntity(
      idSolicitud: 0,
      fechaSolicitud: _fecha,
      motivo: _motivo.text.trim(),
      codEmpSoli: aNombreDe?.codEmpleado ?? _codEmpleado,
      cargo: aNombreDe?.cargo ?? _cargo,
      estado: 1,
      idCocheSol: _coche!.idCocheSol,
      idES: _tipo!,
      requiereChofer: _requiereChofer ? 1 : 0,
      audUsuario: _codUsuario,
      fechaSolicitudCad: fechaCorta(_fecha),
      estadoCad: 'PENDIENTE',
      codSucursal: _codSucursal,
      coche: _coche!.coche,
    );

    final guardada =
        await ref
            .read(prestamo.registroSolicitudProvider.notifier)
            .registrarSolicitud(solicitud);
    if (!mounted) return;
    if (guardada) {
      Navigator.of(context).pop(true);
      return;
    }

    // Lo más común: otro tomó el coche mientras tanto. Se explica y se refresca la lista.
    final error = ref.read(prestamo.registroSolicitudProvider).error;
    mostrarAviso(context, textoParaUsuario(error), tono: TonoAviso.error);
    ref.invalidate(prestamo.cochesDisponiblesProvider);
    setState(() => _coche = null);
  }

  @override
  Widget build(BuildContext context) {
    final tipos = ref.watch(prestamo.tipoSolicitudesProvider);
    final coches = ref.watch(prestamo.cochesDisponiblesProvider);
    final guardando = ref.watch(prestamo.registroSolicitudProvider).isLoading;
    final cs = Theme.of(context).colorScheme;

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
                  Icon(Icons.directions_car_outlined, color: cs.primary),
                  const SizedBox(width: Esp.m),
                  Expanded(
                    child: Text(
                      'Nueva solicitud',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
            if (_cargandoUsuario)
              const Padding(
                padding: EdgeInsets.all(Esp.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: Esp.xl),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DatoPrestamo('Fecha', fechaCorta(_fecha)),
                        DatoPrestamo(
                          'Cargo',
                          _tipoParaGerente && _gerente != null
                              ? _gerente!.cargo
                              : _cargo,
                        ),
                        const SizedBox(height: Esp.m),
                        tipos.when(
                          loading: () => const LinearProgressIndicator(),
                          error:
                              (e, _) => MensajeError(
                                error: e,
                                compacto: true,
                                onReintentar:
                                    () => ref.invalidate(
                                      prestamo.tipoSolicitudesProvider,
                                    ),
                              ),
                          data:
                              (lista) => DropdownButtonFormField<int>(
                                value: _tipo,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de solicitud',
                                  border: OutlineInputBorder(),
                                ),
                                items: [
                                  for (final t in lista)
                                    DropdownMenuItem(
                                      value: t.idES,
                                      child: Text(t.descripcion),
                                    ),
                                ],
                                onChanged:
                                    (v) => setState(() {
                                      _tipo = v;
                                      _tipoParaGerente = lista.any(
                                        (t) => t.idES == v && t.paraGerente == 1,
                                      );
                                      if (!_tipoParaGerente) {
                                        _gerente = null;
                                        _errorGerente = null;
                                      }
                                    }),
                                validator:
                                    (v) =>
                                        v == null
                                            ? 'Seleccione un tipo de solicitud'
                                            : null,
                              ),
                        ),
                        if (_tipoParaGerente) ...[
                          const SizedBox(height: Esp.m),
                          _SelectorGerente(
                            elegido: _gerente,
                            error: _errorGerente,
                            onElegir:
                                (g) => setState(() {
                                  _gerente = g;
                                  _errorGerente = null;
                                }),
                          ),
                        ],
                        const SizedBox(height: Esp.l),
                        TextFormField(
                          controller: _motivo,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            labelText: 'Motivo',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          validator:
                              (v) =>
                                  (v ?? '').trim().isEmpty
                                      ? 'Ingrese el motivo de la solicitud'
                                      : null,
                        ),
                        const SizedBox(height: Esp.s),
                        Text('Vehículo', style: context.tituloSeccion()),
                        const SizedBox(height: Esp.s),
                        coches.when(
                          loading: () => const LinearProgressIndicator(),
                          error:
                              (e, _) => MensajeError(
                                error: e,
                                compacto: true,
                                onReintentar:
                                    () => ref.invalidate(
                                      prestamo.cochesDisponiblesProvider,
                                    ),
                              ),
                          data:
                              (lista) => _ListaCoches(
                                coches: lista,
                                elegido: _coche?.idCocheSol,
                                error: _errorCoche,
                                onElegir:
                                    (c) => setState(() {
                                      _coche = c;
                                      _errorCoche = null;
                                    }),
                              ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('¿Requiere chofer?'),
                          value: _requiereChofer,
                          onChanged: (v) => setState(() => _requiereChofer = v),
                        ),
                        const SizedBox(height: Esp.s),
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
                      onPressed:
                          guardando ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: (guardando || _cargandoUsuario) ? null : _guardar,
                      child:
                          guardando
                              ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                              : const Text('Guardar solicitud'),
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

/// Los coches con su disponibilidad: los libres se eligen, los demás explican por qué no.
class _ListaCoches extends StatelessWidget {
  const _ListaCoches({
    required this.coches,
    required this.elegido,
    required this.error,
    required this.onElegir,
  });

  final List<SolicitudChoferEntity> coches;
  final int? elegido;
  final String? error;
  final ValueChanged<SolicitudChoferEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final libres = coches.where((c) => c.disponible == 1).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (libres == 0)
          const NotaDelDato(
            tono: TonoNota.aviso,
            texto:
                'Ahora no hay vehículos disponibles. Vuelven a estar libres cuando se devuelven o el chofer finaliza su ruta.',
          ),
        const SizedBox(height: Esp.s),
        Container(
          constraints: const BoxConstraints(maxHeight: 260),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Esquina.chica),
            border: Border.all(color: error == null ? cs.outlineVariant : cs.error),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final c in coches)
                ListTile(
                  enabled: c.disponible == 1,
                  selected: elegido == c.idCocheSol,
                  leading: Icon(
                    elegido == c.idCocheSol
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(c.coche),
                  subtitle:
                      c.disponible == 1
                          ? null
                          : Text(
                            c.motivoCoche,
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                  trailing:
                      c.disponible == 1
                          ? null
                          : const Etiqueta(
                            texto: 'No disponible',
                            tono: TonoEtiqueta.error,
                          ),
                  onTap: c.disponible == 1 ? () => onElegir(c) : null,
                ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs, left: Esp.m),
            child: Text(
              error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.error),
            ),
          ),
      ],
    );
  }
}

/// «A nombre de»: los gerentes vigentes. La solicitud sale a nombre del gerente y queda
/// registrada por quien la pide (un encargado); el servidor valida ambas cosas.
class _SelectorGerente extends ConsumerWidget {
  const _SelectorGerente({
    required this.elegido,
    required this.error,
    required this.onElegir,
  });

  final ResponsablePrestamoEntity? elegido;
  final String? error;
  final ValueChanged<ResponsablePrestamoEntity?> onElegir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gerentes = ref.watch(prestamo.gerentesPrestamoProvider);
    return gerentes.when(
      loading: () => const LinearProgressIndicator(),
      error:
          (e, _) => MensajeError(
            error: e,
            compacto: true,
            onReintentar: () => ref.invalidate(prestamo.gerentesPrestamoProvider),
          ),
      data: (lista) {
        if (lista.isEmpty) {
          return const NotaDelDato(
            tono: TonoNota.aviso,
            texto: 'No hay gerentes vigentes para elegir. Avisa al administrador.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ComboBuscable<int>(
              etiqueta: 'Gerente (la solicitud sale a su nombre)',
              valor: elegido?.codEmpleado,
              opciones: [
                for (final g in lista)
                  DropdownMenuEntry(
                    value: g.codEmpleado,
                    label: '${g.nombreCompleto} · ${g.cargo}',
                  ),
              ],
              onElegir:
                  (id) => onElegir(
                    id == null
                        ? null
                        : lista.firstWhere((g) => g.codEmpleado == id),
                  ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: Esp.xs, left: Esp.m),
                child: Text(
                  error!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            if (elegido != null)
              NotaDelDato(
                texto:
                    'La solicitud saldrá a nombre de ${elegido!.nombreCompleto}. '
                    'La registras tú, y tú o el gerente pueden devolver el coche.',
              ),
          ],
        );
      },
    );
  }
}
