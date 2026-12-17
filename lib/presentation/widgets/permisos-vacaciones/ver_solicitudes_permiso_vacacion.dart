import 'package:bosque_flutter/core/state/permisos_vacacion_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/cerrar_ruta.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/solicitud_permiso_entity.dart';
import 'package:bosque_flutter/presentation/screens/ficha-trabajador/empleado_informacion_screen.dart';
import 'package:bosque_flutter/presentation/widgets/permisos-vacaciones/solicitud_permiso_vacacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bosque_flutter/presentation/widgets/permisos-vacaciones/solicitud_permiso_card.dart';

/// Panel del dashboard con las solicitudes pendientes de aprobar.
/// El SP decide qué ve un jefe y qué ve RRHH.
class SolicitudesPendientesWidget extends ConsumerWidget {
  const SolicitudesPendientesWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    if (user == null) return const SizedBox.shrink();

    final codUsuario = user.codUsuario;
    final pendientesAsync = ref.watch(
      solicitudesPendientesProvider(codUsuario),
    );
    final cs = Theme.of(context).colorScheme;
    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    return pendientesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
      data: (lista) {
        // El SP manda una fila bandera cuando el usuario no aprueba a nadie:
        // entonces el panel no se muestra.
        if (lista.isNotEmpty && lista.first.nombreEmpleado == 'SIN_PERMISOS') {
          return const SizedBox.shrink();
        }

        // Radio y sombra iguales a los de «Próximos permisos», que se muestra
        // al lado en pantallas anchas: los dos paneles tienen que verse
        // parejos.
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color:
                esOscuro
                    ? cs.surfaceContainerHighest
                    : cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Recarga con la lista quieta: una barra fina arriba, no un
              // spinner que borre lo que se está leyendo.
              SizedBox(
                height: 2,
                child:
                    pendientesAsync.isRefreshing
                        ? const LinearProgressIndicator(minHeight: 2)
                        : null,
              ),
              _cabecera(
                context,
                ref,
                lista.length,
                // El SQL pone el paso de RRHH cuando ya hay una firma.
                lista
                    .where((s) => (s.pasoActual ?? '').contains('RRHH'))
                    .length,
                codUsuario,
              ),
              const SizedBox(height: Esp.s),
              if (lista.isEmpty)
                _vacio(context)
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 440),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                      Esp.m,
                      Esp.xs,
                      Esp.m,
                      Esp.l,
                    ),
                    itemCount: lista.length,
                    separatorBuilder: (_, __) => const SizedBox(height: Esp.m),
                    itemBuilder:
                        (ctx, i) => _SolicitudCard(
                          key: ValueKey(lista[i].codSolicitud),
                          item: lista[i],
                          codUsuario: codUsuario,
                          actorCodEmpleado: user.codEmpleado,
                          onAccionCompletada:
                              () => ref.invalidate(
                                solicitudesPendientesProvider(codUsuario),
                              ),
                        ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _cabecera(
    BuildContext context,
    WidgetRef ref,
    int cantidad,
    int conAutorizacion,
    int codUsuario,
  ) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(Esp.s),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(Esquina.media),
            ),
            child: Icon(
              Icons.pending_actions_rounded,
              color: cs.onPrimaryContainer,
              size: 20,
            ),
          ),
          const SizedBox(width: Esp.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Solicitudes de vacación pendientes',
                  style: t.titleMedium?.copyWith(fontWeight: Peso.titulo),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text:
                        cantidad == 0
                            ? 'Sin pendientes'
                            : '$cantidad por revisar',
                    style: TextStyle(
                      color: cantidad == 0 ? cs.onSurfaceVariant : cs.primary,
                      fontWeight: cantidad == 0 ? null : Peso.titulo,
                    ),
                    children: [
                      // Cuántas ya tienen una autorización: las de la franja.
                      if (conAutorizacion > 0)
                        TextSpan(
                          text:
                              conAutorizacion == 1
                                  ? ' · 1 con autorización previa'
                                  : ' · $conAutorizacion con autorización previa',
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontWeight: Peso.normal,
                          ),
                        ),
                    ],
                  ),
                  style: t.bodySmall?.copyWith(fontFeatures: cifrasTabulares),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            color: cs.onSurfaceVariant,
            tooltip: 'Actualizar solicitudes',
            onPressed:
                () => ref.invalidate(solicitudesPendientesProvider(codUsuario)),
          ),
        ],
      ),
    );
  }

  Widget _vacio(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Esp.l, Esp.xs, Esp.l, Esp.xl),
      child: Row(
        children: [
          Icon(Icons.task_alt_rounded, color: cs.primary, size: 20),
          const SizedBox(width: Esp.m),
          Expanded(
            child: Text(
              'Estás al día: no hay solicitudes esperando tu revisión.',
              style: context.apagado(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tarjeta con acciones: modificar, rechazar y aprobar
// ─────────────────────────────────────────────────────────────────────────────

enum _Accion { aprobando, rechazando }

class _SolicitudCard extends ConsumerStatefulWidget {
  final SolicitudPermisoEntity item;
  final int codUsuario;
  final int actorCodEmpleado;
  final VoidCallback onAccionCompletada;

  const _SolicitudCard({
    super.key,
    required this.item,
    required this.codUsuario,
    required this.actorCodEmpleado,
    required this.onAccionCompletada,
  });

  @override
  ConsumerState<_SolicitudCard> createState() => _SolicitudCardState();
}

class _SolicitudCardState extends ConsumerState<_SolicitudCard> {
  /// Qué se está enviando. Mientras viaja, las tres acciones quedan
  /// deshabilitadas: aprobar y rechazar a la vez dejaría dos firmas.
  _Accion? _accion;

  bool get _ocupado => _accion != null;
  SolicitudPermisoEntity get _item => widget.item;

  String get _nombre {
    final n = (_item.nombreEmpleado ?? '').trim();
    return n.isEmpty ? 'Empleado sin nombre' : n;
  }

  /// «03/08/2026 al 10/08/2026 · 5.0 días», con los textos del SQL.
  String get _resumen => [
    _item.fechasTxt,
    _item.diasSolicitadosTxt,
  ].map((s) => (s ?? '').trim()).where((s) => s.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    return SolicitudPermisoCard(
      item: _item,
      showEmployeeInfo: true,
      onVerEmpleado: _verFicha,
      actionButtons: _acciones(context),
    );
  }

  /// Atajo a la ficha del empleado, en la pestaña Permisos: ver su historial
  /// antes de decidir. Quién puede ver la ficha lo decide el backend
  /// (verDatosXJerarquia); si no corresponde, la ficha muestra su error.
  Future<void> _verFicha() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (_) => InfoEmpleadoScreen(
              codEmpleado: _item.codEmpleado,
              abrirEnPermisos: true,
            ),
      ),
    );
    // Desde la ficha se puede anular o modificar: al volver, la bandeja se
    // refresca para no mostrar algo que ya cambió.
    if (!mounted) return;
    widget.onAccionCompletada();
  }

  Widget _acciones(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rechazando = _accion == _Accion.rechazando;

    final rechazar = OutlinedButton.icon(
      onPressed: _ocupado ? null : _rechazar,
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.error,
        side: BorderSide(color: _ocupado ? cs.outlineVariant : cs.error),
      ),
      icon:
          rechazando
              ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.error,
                ),
              )
              : const Icon(Icons.close_rounded, size: 18),
      label: Text(
        rechazando ? 'Rechazando…' : 'Rechazar',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    final aprobar = BotonAccion(
      etiqueta: 'Aprobar',
      etiquetaOcupado: 'Aprobando…',
      icono: Icons.check_rounded,
      ocupado: _accion == _Accion.aprobando,
      onPressed: _ocupado ? null : _aprobar,
    );

    // Con borde y en tono neutro: se ve como botón, pero queda por debajo de
    // las dos decisiones (Rechazar en rojo, Aprobar relleno).
    final modificar = OutlinedButton.icon(
      onPressed: _ocupado ? null : _modificar,
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.onSurface,
        side: BorderSide(color: _ocupado ? cs.outlineVariant : cs.outline),
      ),
      icon: const Icon(Icons.edit_calendar_outlined, size: 18),
      label: const Text('Modificar'),
    );

    return LayoutBuilder(
      builder: (context, cajon) {
        // Angosto (teléfono): las dos decisiones ocupan el ancho, cada una
        // con su mitad, y «Modificar» —que no decide— va debajo.
        if (cajon.maxWidth < 400) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: rechazar),
                  const SizedBox(width: Esp.s),
                  Expanded(child: aprobar),
                ],
              ),
              const SizedBox(height: Esp.s),
              modificar,
            ],
          );
        }
        return Row(
          children: [
            modificar,
            const Spacer(),
            rechazar,
            const SizedBox(width: Esp.s),
            aprobar,
          ],
        );
      },
    );
  }

  void _modificar() {
    SolicitudPermisoForm.mostrar(
      context,
      codEmpleado: _item.codEmpleado,
      codRelEmplEmpr: _item.codRelEmplEmpr,
      audUsuarioI: widget.codUsuario,
      actorCodEmpleado: widget.actorCodEmpleado,
      solicitudAEditar: _item,
    );
  }

  Future<void> _aprobar() async {
    // El detalle no adelanta si la firma cierra la solicitud o la deja
    // esperando a RRHH: eso lo decide el SP según quién pide y quién firma, y
    // su respuesta se muestra en el aviso.
    final ok = await confirmar(
      context,
      titulo: 'Aprobar solicitud',
      detalle: [
        _nombre,
        if (_resumen.isNotEmpty) _resumen,
        '',
        'Tu firma queda registrada en la solicitud.',
      ].join('\n'),
      textoConfirmar: 'Aprobar',
    );
    if (!ok || !mounted) return;

    setState(() => _accion = _Accion.aprobando);
    await ref
        .read(accionSolicitudProvider.notifier)
        .aprobar(
          codSolicitud: _item.codSolicitud!,
          audUsuarioI: widget.codUsuario,
          onSuccess: _alTerminar,
          onError: _alFallar,
        );
  }

  Future<void> _rechazar() async {
    final motivo = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoRechazo(nombre: _nombre, resumen: _resumen),
    );
    if (motivo == null || !mounted) return;

    setState(() => _accion = _Accion.rechazando);
    await ref
        .read(accionSolicitudProvider.notifier)
        .rechazar(
          codSolicitud: _item.codSolicitud!,
          audUsuarioI: widget.codUsuario,
          motivo: motivo,
          onSuccess: _alTerminar,
          onError: _alFallar,
        );
  }

  /// El mensaje es el del SP («Solicitud aprobada exitosamente.», «Aprobación
  /// registrada. Esperando autorización de RRHH.»): dice qué pasó de verdad.
  void _alTerminar(String mensaje) {
    if (!mounted) return;
    setState(() => _accion = null);
    avisar(context, mensaje.trim().isEmpty ? 'Listo' : mensaje.trim());
    widget.onAccionCompletada();
  }

  void _alFallar(String error) {
    if (!mounted) return;
    setState(() => _accion = null);
    avisar(context, textoParaUsuario(error), esError: true);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Diálogo de rechazo: pide el motivo, que después ve el empleado
// ─────────────────────────────────────────────────────────────────────────────

class _DialogoRechazo extends StatefulWidget {
  const _DialogoRechazo({required this.nombre, required this.resumen});

  final String nombre;
  final String resumen;

  @override
  State<_DialogoRechazo> createState() => _DialogoRechazoState();
}

class _DialogoRechazoState extends State<_DialogoRechazo> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!(_form.currentState?.validate() ?? false)) return;
    cerrarRuta(context, _motivo.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.block_rounded, color: cs.error),
      title: const Text('Rechazar solicitud'),
      // Scrollea: en un teléfono con el teclado abierto el hueco es chico.
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.nombre, style: context.tituloSeccion()),
                if (widget.resumen.isNotEmpty)
                  Text(widget.resumen, style: context.apagado()),
                const SizedBox(height: Esp.l),
                TextFormField(
                  controller: _motivo,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Motivo del rechazo',
                    hintText: 'Ej.: las fechas se cruzan con otro permiso',
                    helperText: 'El empleado verá este motivo.',
                    border: OutlineInputBorder(),
                  ),
                  validator:
                      (v) =>
                          (v ?? '').trim().isEmpty
                              ? 'Escribe el motivo del rechazo.'
                              : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => cerrarRuta(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          onPressed: _confirmar,
          child: const Text('Rechazar solicitud'),
        ),
      ],
    );
  }
}
