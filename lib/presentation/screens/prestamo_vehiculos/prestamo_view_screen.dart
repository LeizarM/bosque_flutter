import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/entrega_prestamo_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/historial_prestamos_vista.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/recepcion_prestamo_dialog.dart';

/// Gestión de los responsables: aprobar o rechazar, entregar el coche y recibirlo.
/// Lo que ve cada uno depende de sus permisos (aprobar y entregar son distintos).
class PrestamoViewScreen extends ConsumerStatefulWidget {
  const PrestamoViewScreen({super.key});

  @override
  ConsumerState<PrestamoViewScreen> createState() => _PrestamoViewScreenState();
}

/// El backend manda la fecha como ISO o como milisegundos; en cualquier caso, dd/MM/yyyy.
String _fecha(String crudo) {
  final f =
      DateTime.tryParse(crudo) ??
      (int.tryParse(crudo) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
            int.parse(crudo),
            isUtc: true,
          ));
  return f == null ? (crudo.isEmpty ? '--' : crudo) : fechaCorta(f);
}

class _PrestamoViewScreenState extends ConsumerState<PrestamoViewScreen> {
  String _estado = 'TODOS';
  bool _verHistorial = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  void _cargar() {
    final user = ref.read(userProvider);
    ref.invalidate(permisosPrestamoProvider);
    if (user == null) return;
    ref
        .read(solicitudesPrestamosNotifierProvider.notifier)
        .cargarSolicitudesPrestamos(user.codSucursal, user.codEmpleado);
  }

  /// Confirma, ejecuta y cuenta cómo salió. Si falla se vuelve a cargar: lo más
  /// común es que otro cambió el estado (o el coche) mientras tanto.
  Future<void> _ejecutar(AccionPrestamo accion, PrestamoChoferEntity s) async {
    final notifier = ref.read(solicitudesPrestamosNotifierProvider.notifier);
    final String exito;
    final bool ok;

    switch (accion) {
      case AccionPrestamo.aprobar:
        if (!await confirmar(
          context,
          titulo: 'Aprobar solicitud',
          detalle:
              '¿Aprobar la solicitud #${s.idSolicitud} de ${s.solicitante} para ${s.coche}?',
          textoConfirmar: 'Aprobar',
        )) {
          return;
        }
        ok = await notifier.aprobarSolicitud(s.idSolicitud);
        exito = 'Solicitud #${s.idSolicitud} aprobada';
      case AccionPrestamo.rechazar:
        if (!await confirmar(
          context,
          titulo: 'Rechazar solicitud',
          detalle:
              '¿Rechazar la solicitud #${s.idSolicitud} de ${s.solicitante}? No se puede deshacer.',
          textoConfirmar: 'Rechazar',
          destructiva: true,
        )) {
          return;
        }
        ok = await notifier.rechazarSolicitud(s.idSolicitud);
        exito = 'Solicitud #${s.idSolicitud} rechazada';
      case AccionPrestamo.cancelar:
        if (!await confirmar(
          context,
          titulo: 'Cancelar solicitud aprobada',
          detalle:
              '¿Cancelar la solicitud #${s.idSolicitud} de ${s.solicitante}? '
              'Ya estaba aprobada y aún no se entregó el coche; al cancelarla '
              '${s.coche} vuelve a quedar libre. No se puede deshacer.',
          textoConfirmar: 'Cancelar solicitud',
          textoCancelar: 'Volver',
          destructiva: true,
        )) {
          return;
        }
        ok = await notifier.rechazarSolicitud(s.idSolicitud);
        exito = 'Solicitud #${s.idSolicitud} cancelada: el coche vuelve a estar libre';
      case AccionPrestamo.entregar:
        if (s.requiereChofer == 1) await notifier.cargarChoferes();
        if (!mounted) return;
        final datos = await showDialog<Map<String, dynamic>>(
          context: context,
          builder: (_) => EntregaPrestamoDialog(solicitud: s),
        );
        if (datos == null) return;
        ok = await notifier.registrarEntregaPrestamo(datos);
        exito = 'Entrega registrada';
      case AccionPrestamo.recibir:
        final datos = await showDialog<Map<String, dynamic>>(
          context: context,
          builder: (_) => RecepcionPrestamoDialog(solicitud: s),
        );
        if (datos == null) return;
        ok = await notifier.registrarRecepcionPrestamo(datos);
        exito = 'Devolución registrada: el vehículo vuelve a estar disponible';
    }

    if (!mounted) return;
    if (ok) {
      mostrarAviso(context, exito);
    } else {
      mostrarAviso(
        context,
        ref.read(solicitudesPrestamosNotifierProvider).errorMessage ??
            'No se pudo completar la operación.',
        tono: TonoAviso.error,
      );
    }
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gestión de Préstamos de Vehículos',
          style: ResponsiveUtilsBosque.getTitleStyle(context),
        ),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _cargar,
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  /// Alterna entre lo que hay por gestionar y el historial entre fechas (solo para responsables).
  Widget _cuerpo() {
    final permisos = ref.watch(permisosPrestamoProvider).valueOrNull;
    final user = ref.watch(userProvider);
    final esResponsable =
        permisos == null || permisos.puedeAprobar || permisos.puedeEntregar;
    if (!esResponsable || user == null) return _gestion();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Esp.m, Esp.m, Esp.m, 0),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.assignment_outlined),
                label: Text('Por gestionar'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.history),
                label: Text('Historial'),
              ),
            ],
            selected: {_verHistorial},
            onSelectionChanged: (s) => setState(() => _verHistorial = s.first),
          ),
        ),
        Expanded(
          child:
              _verHistorial
                  ? HistorialPrestamosVista(codSucursal: user.codSucursal)
                  : _gestion(),
        ),
      ],
    );
  }

  Widget _gestion() {
    final state = ref.watch(solicitudesPrestamosNotifierProvider);
    final permisos = ref.watch(permisosPrestamoProvider).valueOrNull;

    if (permisos != null && !permisos.puedeAprobar && !permisos.puedeEntregar) {
      return const MensajeVacio(
        icono: Icons.lock_outline,
        titulo: 'No eres responsable de préstamos',
        detalle:
            'Solo gestionan solicitudes quienes están registrados para aprobar o entregar vehículos. Pide al administrador que te agregue.',
      );
    }
    if (state.status == FetchStatus.initial ||
        state.status == FetchStatus.loading) {
      return const EsqueletoLista();
    }
    if (state.status == FetchStatus.error) {
      return MensajeError(error: state.errorMessage, onReintentar: _cargar);
    }

    final todas = state.solicitudesPrestamos;
    final visibles =
        _estado == 'TODOS'
            ? todas
            : todas.where((s) => s.estadoDisponibilidad == _estado).toList();

    return Column(
      children: [
        PanelFiltros(
          resumen:
              '${visibles.length} de ${todas.length} solicitudes · ${_estado == 'TODOS' ? 'todos los estados' : etiquetasFiltroEstado[_estado] ?? _estado}',
          children: [
            Wrap(
              spacing: Esp.s,
              runSpacing: Esp.xs,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _estado == 'TODOS',
                  onSelected: (_) => setState(() => _estado = 'TODOS'),
                ),
                for (final e in etiquetasFiltroEstado.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _estado == e.key,
                    onSelected: (_) => setState(() => _estado = e.key),
                  ),
              ],
            ),
          ],
        ),
        Expanded(
          child:
              visibles.isEmpty
                  ? MensajeVacio(
                    icono: Icons.assignment_turned_in_outlined,
                    titulo:
                        todas.isEmpty
                            ? 'No hay solicitudes por gestionar'
                            : 'Ninguna solicitud con este estado',
                    detalle:
                        todas.isEmpty
                            ? 'Las solicitudes de vehículos de tu sucursal aparecen aquí cuando alguien las pide.'
                            : 'Cambia el filtro para ver las demás.',
                  )
                  : ListaPrestamo<PrestamoChoferEntity>(
                    items: visibles,
                    columnas: const [
                      ColumnaPrestamo('N.º', ancho: 56, soloAmplio: true),
                      ColumnaPrestamo('Fecha', flex: 2, soloAmplio: true),
                      ColumnaPrestamo('Solicitante', flex: 3),
                      ColumnaPrestamo('Vehículo', flex: 3),
                      ColumnaPrestamo('Motivo', flex: 3, soloAmplio: true),
                      ColumnaPrestamo('Estado', flex: 4),
                      ColumnaPrestamo('Chofer', ancho: 64, soloAmplio: true),
                      ColumnaPrestamo('Acciones', ancho: 112),
                    ],
                    celdas:
                        (s) => [
                          CeldaTexto('${s.idSolicitud}'),
                          CeldaTexto(_fecha(s.fechaSolicitud)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CeldaTexto(s.solicitante),
                              CeldaTexto(s.cargo, apagado: true, maxLines: 1),
                              if (s.registradoPor.isNotEmpty)
                                CeldaTexto(
                                  'Registrada por ${s.registradoPor}',
                                  apagado: true,
                                  maxLines: 1,
                                ),
                            ],
                          ),
                          CeldaTexto(s.coche),
                          CeldaTexto(s.motivo),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Etiqueta(
                                texto: s.estadoDisponibilidad,
                                tono: tonoDeEstadoPrestamo(s.estadoDisponibilidad),
                              ),
                              if (s.motivoCoche.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: Esp.xs),
                                  child: CeldaTexto(s.motivoCoche, apagado: true),
                                ),
                            ],
                          ),
                          CeldaTexto(s.requiereChofer == 1 ? 'Sí' : 'No'),
                          Wrap(
                            alignment: WrapAlignment.end,
                            children: [
                              for (final a in accionesDe(s))
                                IconButton(
                                  tooltip: a.texto,
                                  icon: Icon(a.icono),
                                  color:
                                      (a == AccionPrestamo.rechazar ||
                                              a == AccionPrestamo.cancelar)
                                          ? Theme.of(context).colorScheme.error
                                          : null,
                                  onPressed: () => _ejecutar(a, s),
                                ),
                            ],
                          ),
                        ],
                    tarjeta: _tarjeta,
                  ),
        ),
      ],
    );
  }

  Widget _tarjeta(PrestamoChoferEntity s) {
    final acciones = accionesDe(s);
    final cs = Theme.of(context).colorScheme;
    return TarjetaPrestamo(
      titulo: 'Solicitud #${s.idSolicitud} · ${s.coche}',
      etiqueta: Etiqueta(
        texto: s.estadoDisponibilidad,
        tono: tonoDeEstadoPrestamo(s.estadoDisponibilidad),
      ),
      datos: [
        ('Solicitante', s.solicitante),
        ('Cargo', s.cargo),
        if (s.registradoPor.isNotEmpty) ('Registrada por', s.registradoPor),
        ('Fecha', _fecha(s.fechaSolicitud)),
        ('Motivo', s.motivo),
        ('Chofer', s.requiereChofer == 1 ? 'Sí' : 'No'),
      ],
      nota:
          s.motivoCoche.isEmpty
              ? null
              : NotaDelDato(tono: TonoNota.error, texto: s.motivoCoche),
      acciones:
          acciones.isEmpty
              ? null
              : Wrap(
                spacing: Esp.s,
                runSpacing: Esp.s,
                children: [
                  for (final a in acciones)
                    (a == AccionPrestamo.rechazar ||
                            a == AccionPrestamo.cancelar)
                        ? OutlinedButton.icon(
                          onPressed: () => _ejecutar(a, s),
                          icon: Icon(a.icono),
                          label: Text(a.texto),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: cs.error,
                          ),
                        )
                        : FilledButton.icon(
                          onPressed: () => _ejecutar(a, s),
                          icon: Icon(a.icono),
                          label: Text(a.texto),
                        ),
                ],
              ),
    );
  }
}
