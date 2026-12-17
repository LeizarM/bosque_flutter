import 'package:bosque_flutter/core/state/permisos_vacacion_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bosque_flutter/domain/entities/solicitud_permiso_entity.dart';
import 'package:intl/intl.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:bosque_flutter/domain/entities/tipo_permiso_vacacion_entity.dart';
import 'package:bosque_flutter/presentation/widgets/permisos-vacaciones/custom_range_picker_dialog.dart';

class SolicitudPermisoForm extends ConsumerStatefulWidget {
  final int codEmpleado;
  final int codRelEmplEmpr;
  final int audUsuarioI;
  final int actorCodEmpleado;
  final SolicitudPermisoEntity? solicitudAEditar;

  const SolicitudPermisoForm({
    super.key,
    required this.codEmpleado,
    required this.codRelEmplEmpr,
    required this.audUsuarioI,
    required this.actorCodEmpleado,
    this.solicitudAEditar,
  });

  /// Método estático de ayuda para invocar el modal fácilmente desde cualquier pantalla
  static void mostrar(
    BuildContext context, {
    required int codEmpleado,
    required int codRelEmplEmpr,
    required int audUsuarioI,
    required int actorCodEmpleado,
    SolicitudPermisoEntity? solicitudAEditar,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      useSafeArea: true,
      builder:
          (_) => SolicitudPermisoForm(
            codEmpleado: codEmpleado,
            codRelEmplEmpr: codRelEmplEmpr,
            audUsuarioI: audUsuarioI,
            actorCodEmpleado: actorCodEmpleado,
            solicitudAEditar: solicitudAEditar,
          ),
    );
  }

  @override
  ConsumerState<SolicitudPermisoForm> createState() =>
      _SolicitudPermisoFormState();
}

class _SolicitudPermisoFormState extends ConsumerState<SolicitudPermisoForm> {
  final _formKey = GlobalKey<FormState>();
  final _motivoController = TextEditingController();
  final _motivoFocusNode = FocusNode();
  final _scrollController = ScrollController();
  String? _motivoError;

  static final _motivoRegex = RegExp(
    r'^[a-zA-Z0-9áéíóúüñÁÉÍÓÚÜÑ\s.,()\-/:#]+$',
  );

  String _tipoPermiso = 'vac'; // Valor por defecto

  // ── Previsualización On-The-Fly ──
  SolicitudPermisoEntity? _previewResult;
  bool _isLoadingPreview = false;

  // Rango de fechas
  DateTime _fechaDesde = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  DateTime _fechaHasta = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  // Rango de horas (strings fijos cada 30 min)
  String _horaInicio = '08:00';
  String _horaFin = '16:30';

  // 🌟 Horarios permitidos dinámicos en base al horario real del primer día
  List<String> _horariosPermitidos = [
    '08:00',
    '08:30',
    '09:00',
    '09:30',
    '10:00',
    '10:30',
    '11:00',
    '11:30',
    '12:00',
    '12:30',
    '13:00',
    '13:30',
    '14:00',
    '14:30',
    '15:00',
    '15:30',
    '16:00',
    '16:30',
    '17:00',
    '17:30',
    '18:00',
    '18:30',
    '19:00',
  ];

  // Variables para tope dinámico (por defecto a las 19:00 si falla)
  String _topeIngresoActual = '';
  String _topeSalidaActual = '19:00';
  bool _preservarHorasEdicion = false;

  List<String> _generarHorariosPermitidos(String hrIngreso, String hrSalida) {
    try {
      final tIni = hrIngreso.split(':');
      final tFin = hrSalida.split(':');
      DateTime current = DateTime(
        2000,
        1,
        1,
        int.parse(tIni[0]),
        int.parse(tIni[1]),
      );
      final end = DateTime(2000, 1, 1, int.parse(tFin[0]), int.parse(tFin[1]));

      final List<String> result = [];
      while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
        result.add(DateFormat('HH:mm').format(current));
        current = current.add(const Duration(minutes: 30));
      }

      // Guardar el tope real formateado
      final hrSalidaFmt = DateFormat('HH:mm').format(end);

      // Schedules con inicio en minutos "impares" (ej: 07:45) generan una grilla
      // que nunca coincide con el fin real (ej: 16:30). El último item puede ser
      // 16:15 (si el paso siguiente sobrepasa el fin) o puede quedar correcto.
      // Para garantizar que hrSalida siempre esté en la lista como último item:
      if (result.isNotEmpty && result.last != hrSalidaFmt) {
        // Si el último item supera el tope real, lo reemplazamos
        // Si quedó corto (no debería pasar con el while), lo añadimos
        result.last.compareTo(hrSalidaFmt) > 0
            ? result[result.length - 1] = hrSalidaFmt
            : result.add(hrSalidaFmt);
      }

      return result.isNotEmpty ? result : ['08:00', '17:30'];
    } catch (e) {
      return ['08:00', '17:30'];
    }
  }

  void _actualizarHoraFin(String nuevaHoraInicio) {
    setState(() {
      _horaInicio = nuevaHoraInicio;

      final hhMmIni = nuevaHoraInicio.split(':');
      final iniDateTime = DateTime(
        2000,
        1,
        1,
        int.parse(hhMmIni[0]),
        int.parse(hhMmIni[1]),
      );

      // Añadimos 8 horas y 30 minutos por defecto (jornada de 8h + 30m de almuerzo)
      DateTime finDateTime = iniDateTime.add(
        const Duration(hours: 8, minutes: 30),
      );

      // Si la hora de fin supera la salida real, la limitamos a la salida real
      final tTope = _topeSalidaActual.split(':');
      final topeDateTime = DateTime(
        2000,
        1,
        1,
        int.parse(tTope[0]),
        int.parse(tTope[1]),
      );

      if (finDateTime.isAfter(topeDateTime)) {
        finDateTime = topeDateTime;
      }

      String formattedFin = DateFormat('HH:mm').format(finDateTime);
      if (_horariosPermitidos.contains(formattedFin)) {
        _horaFin = formattedFin;
      } else {
        _horaFin = _topeSalidaActual;
      }
    });
    _calcularOnTheFly();
  }

  void _calcularOnTheFly() async {
    if (!mounted) return;
    setState(() {
      _isLoadingPreview = true;
    });
    try {
      final hhMmIni = _horaInicio.split(':');
      final hhMmFin = _horaFin.split(':');
      final desde = DateTime(
        _fechaDesde.year,
        _fechaDesde.month,
        _fechaDesde.day,
        int.parse(hhMmIni[0]),
        int.parse(hhMmIni[1]),
      );
      final hasta = DateTime(
        _fechaHasta.year,
        _fechaHasta.month,
        _fechaHasta.day,
        int.parse(hhMmFin[0]),
        int.parse(hhMmFin[1]),
      );

      final filtro = SolicitudPermisoEntity(
        // En edición el SP excluye a la propia solicitud del saldo y mide la
        // regla de imprevista contra su creación, no contra hoy.
        codSolicitud: widget.solicitudAEditar?.codSolicitud,
        codEmpleado: widget.codEmpleado,
        codRelEmplEmpr: widget.codRelEmplEmpr,
        tipoPermiso: _tipoPermiso,
        desde: desde,
        hasta: hasta,
        motivo: '',
        cantidadDias: 0.0,
        estado: 1,
        audUsuarioI: widget.audUsuarioI,
      );

      final result = await ref
          .read(permisosVacacionRepositoryProvider)
          .previsualizarSaldo(filtro);
      if (mounted) {
        setState(() {
          _previewResult = result;
          _isLoadingPreview = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _previewResult = null;
          _isLoadingPreview = false;
        });
        // Mostrar Snackbar de error de previsualización (ej. Horario no generado)
        final errMsg = e.toString().replaceAll("Exception: ", "");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _motivoController.dispose();
    _motivoFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.solicitudAEditar != null) {
      final s = widget.solicitudAEditar!;
      _tipoPermiso = s.tipoPermiso;
      _motivoController.text = s.motivo;
      _fechaDesde = s.desde;
      _fechaHasta = s.hasta;
      _preservarHorasEdicion = true;

      // Formateamos las horas para que coincidan con el Dropdown (HH:mm)
      final formattedInicio = DateFormat('HH:mm').format(s.desde);
      final formattedFin = DateFormat('HH:mm').format(s.hasta);
      if (!_horariosPermitidos.contains(formattedInicio)) {
        _horariosPermitidos = [..._horariosPermitidos, formattedInicio]..sort();
      }
      if (!_horariosPermitidos.contains(formattedFin)) {
        _horariosPermitidos = [..._horariosPermitidos, formattedFin]..sort();
      }
      _horaInicio = formattedInicio;
      _horaFin = formattedFin;
    }

    // Calculamos el saldo on-the-fly al inicio
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calcularOnTheFly();
    });
  }

  // Eliminado: lógica de switch _porHoras

  String? _obtenerErrorMotivo(String val) {
    if (val.trim().isEmpty) {
      return 'El motivo es obligatorio';
    }
    // Permite letras (con tildes y ñ), números, espacios y puntuación básica (. , - ( ) / :)
    if (!_motivoRegex.hasMatch(val)) {
      return 'El motivo contiene caracteres especiales no permitidos';
    }
    return null;
  }

  bool _validarMotivo() {
    final error = _obtenerErrorMotivo(_motivoController.text);
    if (_motivoError != error) {
      setState(() => _motivoError = error);
    }
    return error == null;
  }

  void _enviarSolicitud() {
    final formValido = _formKey.currentState!.validate();
    final motivoValido = _validarMotivo();
    if (!formValido || !motivoValido) return;

    // Ocultar teclado
    FocusScope.of(context).unfocus();

    final hhMmIni = _horaInicio.split(':');
    final hhMmFin = _horaFin.split(':');

    final DateTime fechaDesdeFinal = DateTime(
      _fechaDesde.year,
      _fechaDesde.month,
      _fechaDesde.day,
      int.parse(hhMmIni[0]),
      int.parse(hhMmIni[1]),
    );

    final DateTime fechaHastaFinal = DateTime(
      _fechaHasta.year,
      _fechaHasta.month,
      _fechaHasta.day,
      int.parse(hhMmFin[0]),
      int.parse(hhMmFin[1]),
    );

    final solicitud = SolicitudPermisoEntity(
      codSolicitud: widget.solicitudAEditar?.codSolicitud ?? 0,
      codEmpleado: widget.codEmpleado,
      codRelEmplEmpr: widget.codRelEmplEmpr,
      tipoPermiso: _tipoPermiso,
      desde: fechaDesdeFinal,
      hasta: fechaHastaFinal,
      motivo: _motivoController.text,
      cantidadDias:
          0.0, // Deja en 0, tu backend calculará los decimales (ej. 0.5 o 0.25)
      estado: 1,
      audUsuarioI: widget.audUsuarioI,
    );

    final saldoRestante = _previewResult?.saldoRestante ?? 0.0;
    if (saldoRestante < 0) {
      final saldoFaltanteTexto = (_previewResult?.saldoRestanteTxt ?? '0 días')
          .replaceAll('-', '');
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(child: Text('Solicitud de permiso')),
                ],
              ),
              content: Text(
                'Estás solicitando más días de los que tienes disponibles.\n\n'
                'Quedarás con un saldo de -$saldoFaltanteTexto, los cuales se descontarán automáticamente de tus próximas vacaciones cuando te sean asignadas.\n\n'
                '¿Deseas confirmar esta solicitud?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _procesarEnvio(solicitud);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Confirmar y Enviar'),
                ),
              ],
            ),
      );
    } else {
      _procesarEnvio(solicitud);
    }
  }

  void _procesarEnvio(SolicitudPermisoEntity solicitud) {
    ref
        .read(enviarSolicitudPermisoProvider.notifier)
        .ejecutar(
          solicitud,
          onSuccess: (mensaje) {
            // Invalidamos los providers para que se recarguen las listas
            ref.invalidate(misSolicitudesProvider);
            ref.invalidate(solicitudesPendientesProvider);

            Navigator.pop(context); // Cierra el modal
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(mensaje), backgroundColor: Colors.green),
            );
          },
          onError: (error) {
            // Muestra el mensaje de error que viene directo desde SQL
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error), backgroundColor: Colors.red),
            );
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos el estado para deshabilitar el botón si está cargando
    final estadoEnvio = ref.watch(enviarSolicitudPermisoProvider);
    final isLoading = estadoEnvio is AsyncLoading;

    // Obtenemos la lista de feriados
    final asyncFeriados = ref.watch(feriadosProvider(widget.codEmpleado));
    final feriados = asyncFeriados.value ?? [];

    return _PaddingResponsivo(
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Solicitar Permiso / Vacación',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // TABLA DE HORARIOS DINÁMICOS
              Consumer(
                builder: (context, ref, child) {
                  // BAJA POR ENFERMEDAD: los días se cuentan calendario (sin
                  // horarios), por lo que no se consulta ni se muestra el
                  // listado de horarios asignados.
                  if (_tipoPermiso.trim().toLowerCase() == 'baja') {
                    return const SizedBox.shrink();
                  }

                  final asyncHorarios = ref.watch(
                    horarioEmpleadoProvider((
                      codEmpleado: widget.codEmpleado,
                      desde: _fechaDesde,
                      hasta: _fechaHasta,
                    )),
                  );

                  return asyncHorarios.when(
                    data: (horarios) {
                      if (horarios.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '⚠️ Aún no se generó su horario para este periodo.',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }

                      // Actualizar Dropdowns basados en el primer día
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        final hrIniReal =
                            horarios.first.horaIngreso?.substring(0, 5) ??
                            '08:00';
                        final hrFinReal =
                            horarios.last.horaSalida?.substring(0, 5) ??
                            '17:30';
                        if (_topeSalidaActual != hrFinReal ||
                            _topeIngresoActual != hrIniReal) {
                          final nuevosHorarios = _generarHorariosPermitidos(
                            hrIniReal,
                            hrFinReal,
                          );
                          final preservarEdicion = _preservarHorasEdicion;
                          _preservarHorasEdicion = false;

                          if (preservarEdicion) {
                            if (!nuevosHorarios.contains(_horaInicio)) {
                              nuevosHorarios.add(_horaInicio);
                            }
                            if (!nuevosHorarios.contains(_horaFin)) {
                              nuevosHorarios.add(_horaFin);
                            }
                            nuevosHorarios.sort();
                          }

                          setState(() {
                            _topeSalidaActual = hrFinReal;
                            _topeIngresoActual = hrIniReal;
                            _horariosPermitidos = nuevosHorarios;
                            // En creación (o si cambia el horario tras editar fechas)
                            // aplicamos el tope real del empleado; al abrir en edición
                            // conservamos las horas registradas originalmente.
                            if (!preservarEdicion) {
                              _horaInicio = hrIniReal;
                              _horaFin = hrFinReal;
                            }
                          });
                          _calcularOnTheFly();
                        }
                      });

                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primaryContainer.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Horarios asignados:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...horarios.map((h) {
                              final hrIniStr =
                                  h.horaIngreso?.substring(0, 5) ?? 'N/A';
                              final hrFinStr =
                                  h.horaSalida?.substring(0, 5) ?? 'N/A';
                              return Text(
                                '• ${h.nombreHorario} ($hrIniStr - $hrFinStr)',
                                style: const TextStyle(fontSize: 12),
                              );
                            }),
                            // if (horarios.any((h) => h.horaIngreso == null)) ...[
                            //   const SizedBox(height: 8),
                            //   Container(
                            //     padding: const EdgeInsets.all(8),
                            //     decoration: BoxDecoration(
                            //       color: Colors.orange.withOpacity(0.1),
                            //       borderRadius: BorderRadius.circular(4),
                            //       border: Border.all(
                            //         color: Colors.orange.withOpacity(0.5),
                            //       ),
                            //     ),
                            //     child: Row(
                            //       crossAxisAlignment: CrossAxisAlignment.start,
                            //       children: [
                            //         const Icon(
                            //           Icons.warning_amber_rounded,
                            //           color: Colors.orange,
                            //           size: 16,
                            //         ),
                            //         const SizedBox(width: 8),
                            //         Expanded(
                            //           child: Text(
                            //             'No tienes un horario asignado para uno o más días seleccionados.\nTu solicitud será enviada, pero RRHH deberá regularizar tu horario para el cálculo exacto.',
                            //             style: TextStyle(
                            //               fontSize: 11,
                            //               color: Colors.orange.shade700,
                            //               fontWeight: FontWeight.w500,
                            //             ),
                            //           ),
                            //         ),
                            //       ],
                            //     ),
                            //   ),
                            // ],
                          ],
                        ),
                      );
                    },
                    loading:
                        () => const Center(child: CircularProgressIndicator()),
                    error:
                        (e, st) => Text(
                          'Error: $e',
                          style: const TextStyle(color: Colors.red),
                        ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // TIPO DE PERMISO
              CustomDropdown<TipoPermisoVacacionEntity>(
                asyncValue: ref.watch(
                  tiposPermisoProvider((
                    codEmpleado: widget.codEmpleado,
                    codUsuarioLogueado: widget.actorCodEmpleado,
                  )),
                ),
                label: 'Tipo de Permiso',
                currentValue: _tipoPermiso,
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _tipoPermiso = val);
                    _calcularOnTheFly();
                  }
                },
                getName: (e) => e.nombre,
                getCode: (e) => e.codTipos,
              ),
              const SizedBox(height: 16),

              // FECHAS (Rango unificado en un diálogo dialog compactado)
              _buildFechaSelector(
                label: 'Rango de Días',
                texto:
                    '${DateFormat('dd/MM/yyyy').format(_fechaDesde)}  →  ${DateFormat('dd/MM/yyyy').format(_fechaHasta)}',
                onTap: () async {
                  final range = await showCustomRangePickerDialog(
                    context: context,
                    initialStartDate: _fechaDesde,
                    initialEndDate: _fechaHasta,
                    feriados: feriados,
                  );
                  if (range != null && range.isNotEmpty) {
                    setState(() {
                      _fechaDesde = range.first ?? _fechaDesde;
                      _fechaHasta = range.last ?? _fechaHasta;
                    });
                    _calcularOnTheFly();
                  }
                },
              ),
              const SizedBox(height: 16),

              // HORAS (Dropdowns limitados a rangos específicos de 30 mins)
              Row(
                children: [
                  Expanded(
                    child: _buildHoraDropdown(
                      label: 'Hora Inicio',
                      value: _horaInicio,
                      onChanged: (val) {
                        if (val != null) _actualizarHoraFin(val);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildHoraDropdown(
                      label: 'Hora Fin',
                      value: _horaFin,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _horaFin = val);
                          _calcularOnTheFly();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // MOTIVO
              TextField(
                controller: _motivoController,
                focusNode: _motivoFocusNode,
                decoration: InputDecoration(
                  labelText: 'Motivo / Justificación',
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  errorText: _motivoError,
                ),
                maxLines: 2,
                onChanged: (val) {
                  if (_motivoError != null) {
                    final nuevoError = _obtenerErrorMotivo(val);
                    if (nuevoError != _motivoError) {
                      setState(() => _motivoError = nuevoError);
                    }
                  }
                },
              ),
              const SizedBox(height: 16),

              // ── TARJETA DE PREVISUALIZACIÓN DE SALDO ──
              if (_isLoadingPreview)
                const Center(child: CircularProgressIndicator())
              else if (_previewResult != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Previsualización de Días',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Divider(),
                      _buildResumenRow(
                        'Días a solicitar:',
                        _previewResult!.diasSolicitadosTxt ?? '0 días',
                        valueStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_tipoPermiso == 'vac' || _tipoPermiso == 'pva') ...[
                        const SizedBox(height: 4),
                        _buildResumenRow(
                          'Saldo actual:',
                          _previewResult!.saldoActualBaseTxt ?? '0 días',
                          valueStyle: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildResumenRow(
                          'Saldo restante (proyectado):',
                          _previewResult!.saldoRestanteTxt ?? '0 días',
                          valueStyle: TextStyle(
                            fontWeight: FontWeight.bold,
                            color:
                                (_previewResult!.saldoRestante ?? 0.0) < 0
                                    ? Colors.orange[800]
                                    : Colors.green,
                          ),
                        ),
                      ],
                      if ((_previewResult!.saldoRestante ?? 0.0) < 0 &&
                          (_tipoPermiso == 'vac' || _tipoPermiso == 'pva')) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.orange.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: Colors.orange,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Solicitarás vacación de ${(_previewResult!.saldoRestanteTxt ?? "0 días").replaceAll("-", "")}, que se descontarán de tus futuras asignaciones de vacación.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange[800],
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (_tipoPermiso != 'vac' &&
                          _tipoPermiso != 'pva' &&
                          _tipoPermiso != '') ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.blue.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: Colors.blue,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Nota: Este tipo de permiso no descuenta los dias disponibles.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue[800],
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Pedida sin anticipación: no bloquea, sólo avisa. El
                      // texto (y a qué tipos aplica) lo decide el SQL.
                      if (_previewResult!.esImprevista &&
                          (_previewResult!.avisoImprevisto ?? '')
                              .trim()
                              .isNotEmpty) ...[
                        const SizedBox(height: Esp.m),
                        NotaDelDato(
                          texto: _previewResult!.avisoImprevisto!.trim(),
                          tono: TonoNota.aviso,
                          icono: Icons.schedule_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 24),

              // BOTÓN DE ENVÍO
              ElevatedButton(
                onPressed:
                    (isLoading || _isLoadingPreview) ? null : _enviarSolicitud,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child:
                    (isLoading || _isLoadingPreview)
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : Text(
                          widget.solicitudAEditar != null
                              ? 'Modificar solicitud'
                              : 'Enviar Solicitud',
                          style: const TextStyle(fontSize: 16),
                        ),
              ),
              const _MargenTeclado(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHoraDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isDense: true,
      isExpanded: true,
      menuMaxHeight: 250,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.access_time, size: 18),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 34,
          minHeight: 34,
        ),
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      items:
          _horariosPermitidos
              .map(
                (h) => DropdownMenuItem(
                  value: h,
                  child: Text(h, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildResumenRow(String label, String value, {TextStyle? valueStyle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(value, textAlign: TextAlign.end, style: valueStyle),
        ),
      ],
    );
  }

  Widget _buildFechaSelector({
    required String label,
    required String texto,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today, size: 18),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 38,
            minHeight: 38,
          ),
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(texto, style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }
}

/// Calcula el padding horizontal y vertical según el ancho disponible sin
/// depender de `MediaQuery.of(context)`, evitando reconstruir [child] cuando
/// cambia el alto del viewport al abrirse el teclado en web móvil.
class _PaddingResponsivo extends StatelessWidget {
  final Widget child;

  const _PaddingResponsivo({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final double hPadding = w > 800 ? 32.0 : (w > 450 ? 20.0 : 16.0);
        final double vPadding = w > 800 ? 24.0 : (w > 450 ? 16.0 : 12.0);
        return Padding(
          padding: EdgeInsets.only(
            left: hPadding,
            right: hPadding,
            top: vPadding,
          ),
          child: child,
        );
      },
    );
  }
}

/// Aísla la lectura de `viewInsets` en un widget hoja para no reconstruir el
/// formulario entero en cada cuadro de animación del teclado.
class _MargenTeclado extends StatelessWidget {
  const _MargenTeclado();

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: MediaQuery.viewInsetsOf(context).bottom + 20);
  }
}
