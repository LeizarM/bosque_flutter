import 'dart:async';
import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/cambio_tigo_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FormularioCambioLinea extends ConsumerStatefulWidget {
  final String periodoCobrado;
  final CambiosTigoEntity? origenItem;
  final CambiosTigoEntity? cambioEditar;
  final Function(CambiosTigoEntity) onSave;
  final VoidCallback onCancel;

  const FormularioCambioLinea({
    super.key,
    required this.periodoCobrado,
    this.origenItem,
    this.cambioEditar,
    required this.onSave,
    required this.onCancel,
  });

  @override
  ConsumerState<FormularioCambioLinea> createState() =>
      _FormularioCambioLineaState();
}

class _FormularioCambioLineaState extends ConsumerState<FormularioCambioLinea> {
  final _formKey = GlobalKey<FormState>();

  final _telefonoController = TextEditingController();

  /// Motivo del cambio: se queda en tTigoCambiosLinea.
  final _descripcionController = TextEditingController();

  /// Descripción de la línea en factura: el SP la lleva a tTigoSocios cuando
  /// el destino es externo. Vacía = se conserva la actual.
  final _descripcionLineaController = TextEditingController();
  final _buscadorDestinoController = TextEditingController();
  final _nuevoExternoController = TextEditingController();

  String? _periodoSeleccionado;

  CambiosTigoEntity? _destinoSeleccionado;
  Timer? _debounceDestino;
  bool _isEditing = false;
  bool _modoNuevoExterno = false;

  /// Se intentó guardar sin elegir destino.
  bool _faltaDestino = false;

  // ── FIX Bug 1: guardar tipoSocio del ORIGEN por separado ──
  // En modo edición el cambioEditar.tipoSocio es del destino, no del origen.
  // Necesitamos saber el tipo de origen para enviar codTelefono o codCuenta.
  late String _tipoSocioOrigen;
  late int _codTelefonoOrigen;
  late int _codCuentaOrigen;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.cambioEditar != null;

    if (_isEditing) {
      final c = widget.cambioEditar!;
      _periodoSeleccionado = c.periodoCobrado;
      _telefonoController.text = c.telefono;
      _descripcionController.text = c.descripcion;
      _descripcionLineaController.text = c.descripcionLinea;

      // FIX Bug 1: en edición, detectar tipo de origen por codTelefono/codCuenta
      // Si tiene codTelefono → origen era EMPLEADO
      // Si tiene codCuenta   → origen era EXTERNO
      _codTelefonoOrigen = c.codTelefono;
      _codCuentaOrigen = c.codCuenta;
      _tipoSocioOrigen = c.codTelefono != 0 ? 'EMPLEADO' : 'EXTERNO';
    } else {
      // Intentamos usar el parametro o sino dejamos null para que sea asignado por defecto luego
      _periodoSeleccionado =
          widget.periodoCobrado.isNotEmpty && widget.periodoCobrado != 'TODOS'
              ? widget.periodoCobrado
              : null;
      if (widget.origenItem != null) {
        _telefonoController.text = widget.origenItem!.telefono;
      }
      // En modo nuevo, el origen viene de origenItem
      _tipoSocioOrigen = widget.origenItem?.tipoSocio ?? '';
      _codTelefonoOrigen = widget.origenItem?.codTelefono ?? 0;
      _codCuentaOrigen = widget.origenItem?.codCuenta ?? 0;
    }

    _telefonoInicial = _telefonoController.text;
    _descripcionInicial = _descripcionController.text;
    _descripcionLineaInicial = _descripcionLineaController.text;
    _periodoInicial = _periodoSeleccionado;
    // Los campos de texto no hacen setState al escribir; sin esto la guardia
    // de salida no se enteraría de que hay algo que perder.
    for (final c in [
      _telefonoController,
      _descripcionController,
      _descripcionLineaController,
      _nuevoExternoController,
    ]) {
      c.addListener(_revisarCambios);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cambiosTigoProvider.notifier).cargarDestinos();
    });
  }

  late final String _telefonoInicial;
  late final String _descripcionInicial;
  late final String _descripcionLineaInicial;
  late final String? _periodoInicial;
  bool _hayCambios = false;

  /// Asignar un número SIN ASIGNAR no crea un cambio: no hay motivo que
  /// guardar, solo la descripción de la línea.
  bool get _esSinAsignar => widget.origenItem?.tipoSocio == 'SIN ASIGNAR';

  /// La línea puede terminar en tTigoSocios: destino externo, o un empleado
  /// que ya tiene corporativo (quedaría como externo referente).
  bool get _destinoPuedeSerExterno {
    final d = _destinoSeleccionado;
    if (d == null) return false;
    return d.tipoSocio == 'EXTERNO' || d.telefono.isNotEmpty;
  }

  /// ¿Hay algo distinto de lo que se abrió? Decide si cerrar pregunta antes.
  bool _calcularHayCambios() =>
      _destinoSeleccionado != null ||
      _nuevoExternoController.text.trim().isNotEmpty ||
      _telefonoController.text != _telefonoInicial ||
      _descripcionController.text != _descripcionInicial ||
      _descripcionLineaController.text != _descripcionLineaInicial ||
      _periodoSeleccionado != _periodoInicial;

  void _revisarCambios() {
    final ahora = _calcularHayCambios();
    if (ahora != _hayCambios && mounted) setState(() => _hayCambios = ahora);
  }

  @override
  void dispose() {
    _telefonoController.dispose();
    _descripcionController.dispose();
    _descripcionLineaController.dispose();
    _buscadorDestinoController.dispose();
    _nuevoExternoController.dispose();
    _debounceDestino?.cancel();
    super.dispose();
  }

  void _onBuscadorDestinoChanged(String valor) {
    _debounceDestino?.cancel();
    _debounceDestino = Timer(const Duration(milliseconds: 500), () {
      ref.read(cambiosTigoProvider.notifier).cargarDestinos(search: valor);
    });
  }

  void _handleSubmit() {
    FocusScope.of(
      context,
    ).unfocus(); // Ocultar teclado y quitar foco antes de dialog
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_destinoSeleccionado == null) {
      // En un diálogo el SnackBar queda tapado: se avisa junto al buscador.
      setState(() => _faltaDestino = true);
      return;
    }

    final destinoEsEmpleado = _destinoSeleccionado!.tipoSocio == 'EMPLEADO';
    final destinoTieneCorporativo =
        destinoEsEmpleado && _destinoSeleccionado!.telefono.isNotEmpty;

    if (destinoTieneCorporativo) {
      showDialog(
        context: context,
        builder:
            (ctx) => AlertDialog(
              icon: const Icon(Icons.swap_horiz),
              title: const Text('¿Cómo se reasigna la línea?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_destinoSeleccionado!.nombreCompleto.trim()} '
                    'ya tiene el corporativo ${_destinoSeleccionado!.telefono}.',
                  ),
                  const SizedBox(height: Esp.l),
                  _opcionReasignacion(
                    icon: Icons.swap_horiz,
                    titulo: 'Intercambio de corporativo',
                    subtitulo:
                        'El ${_telefonoController.text} pasará a '
                        '${_destinoSeleccionado!.nombreCompleto.trim()} como nuevo corporativo.',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _guardarCambio(tipoSocioDestino: 'EMPLEADO');
                    },
                  ),
                  const SizedBox(height: Esp.s),
                  _opcionReasignacion(
                    icon: Icons.person_outline,
                    titulo: 'Agregar como externo referente',
                    subtitulo:
                        'El ${_telefonoController.text} quedará como número '
                        'adicional referente a ${_destinoSeleccionado!.nombreCompleto.trim()}.',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _guardarCambio(tipoSocioDestino: 'EXTERNO');
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
      );
      return;
    }

    _guardarCambio(tipoSocioDestino: _destinoSeleccionado!.tipoSocio);
  }

  /// Una de las dos maneras de reasignar. Las dos opciones son igual de
  /// válidas, así que van iguales (contorno del tema); antes una era azul y
  /// otra verde, como si una fuera "la buena".
  Widget _opcionReasignacion({
    required IconData icon,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Row(
            children: [
              Icon(icon, color: cs.primary),
              const SizedBox(width: Esp.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: context.tituloSeccion()),
                    const SizedBox(height: Esp.xs),
                    Text(subtitulo, style: context.apagado()),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  void _guardarCambio({required String tipoSocioDestino}) {
    // FIX Bug 1: usar los valores de origen guardados en initState
    // NO usar widget.cambioEditar.tipoSocio porque ese es el tipoSocio del DESTINO
    final entity = CambiosTigoEntity(
      codCambio: _isEditing ? widget.cambioEditar!.codCambio : 0,
      telefono: _telefonoController.text.trim(),
      periodoCobrado: _periodoSeleccionado!,
      codEmpleado: _destinoSeleccionado!.codEmpleado,
      nombreCompleto: _destinoSeleccionado!.nombreCompleto,
      // Motivo: solo existe cuando se registra un cambio.
      descripcion: _esSinAsignar ? '' : _descripcionController.text.trim(),
      // Descripción en factura: solo si la línea termina en tTigoSocios.
      descripcionLinea:
          _destinoPuedeSerExterno &&
                  (tipoSocioDestino == 'EXTERNO' || _esSinAsignar)
              ? _descripcionLineaController.text.trim()
              : '',
      tipoSocio: tipoSocioDestino,
      // FIX: usar los valores guardados del origen, no calcularlos desde tipoSocio
      codCuenta: _tipoSocioOrigen == 'EXTERNO' ? _codCuentaOrigen : 0,
      codTelefono: _tipoSocioOrigen == 'EMPLEADO' ? _codTelefonoOrigen : 0,
    );

    widget.onSave(entity);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveUtilsBosque.isDesktop(context);

    // _destinoSeleccionado y el período cambian con setState: se recalcula
    // aquí; los campos de texto avisan por su listener.
    _hayCambios = _calcularHayCambios();

    // FIX Bug 4: reducir padding en web para que el formulario sea más compacto
    return GuardiaDeSalida(
      hayCambios: _hayCambios,
      child: _cuerpo(context, isDesktop),
    );
  }

  Widget _cuerpo(BuildContext context, bool isDesktop) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 24 : 16,
            vertical: 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context),
              const SizedBox(height: 10),
              _buildForm(context, isDesktop),
              const SizedBox(height: 12),
              _buildButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    // Del tema: editar y registrar no son estados distintos, no llevan color
    // propio (antes naranja y azul).
    return Row(
      children: [
        Icon(
          _isEditing ? Icons.edit_outlined : Icons.swap_horiz,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: Esp.m),
        Expanded(
          child: Text(
            _isEditing ? 'Editar cambio de línea' : 'Registrar cambio de línea',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ],
    );
  }

  Widget _buildForm(BuildContext context, bool isDesktop) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info origen nuevo
          if (widget.origenItem != null) ...[
            _buildInfoOrigen(),
            const SizedBox(height: 8),
          ],
          // Info origen permanente (edición)
          if (_isEditing && widget.cambioEditar!.nombreOrigen.isNotEmpty) ...[
            _buildInfoOrigenPermanente(),
            const SizedBox(height: 8),
          ],

          // FIX Bug 4: en desktop agrupar período + teléfono en una fila
          if (isDesktop)
            Row(
              children: [
                Expanded(child: _buildPeriodoInput()),
                const SizedBox(width: 12),
                Expanded(child: _buildTelefonoInput()),
              ],
            )
          else ...[
            _buildPeriodoInput(),
            const SizedBox(height: 8),
            _buildTelefonoInput(),
          ],

          const SizedBox(height: 8),
          _buildSelectorDestino(),
          if (!_esSinAsignar) ...[
            const SizedBox(height: Esp.s),
            _campoTexto(
              controller: _descripcionController,
              etiqueta: 'Motivo del cambio (opcional)',
              pista: 'Ej: Retiro, cambio de sucursal…',
              icono: Icons.notes_outlined,
              maximo: 100,
            ),
          ],
          if (_destinoPuedeSerExterno) ...[
            const SizedBox(height: Esp.s),
            _campoTexto(
              controller: _descripcionLineaController,
              etiqueta: 'Descripción en factura (opcional)',
              pista: 'Ej: LIBRE, ARQUITECTA PAOLA TORRICO…',
              ayuda:
                  'Quién usa la línea. Si lo dejas vacío se mantiene la actual.',
              icono: Icons.label_outline,
              maximo: 50,
            ),
          ],
        ],
      ),
    );
  }

  /// Recuadro neutro de "de quién es hoy la línea". El tipo va como etiqueta,
  /// no como color del recuadro.
  Widget _recuadroOrigen({
    required String titulo,
    required String nombre,
    Widget? pie,
  }) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cs.surfaceContainerLow,
        shape: contornoSuperficie(cs),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: context.apagado()),
            const SizedBox(height: Esp.xs),
            Text(nombre, style: context.tituloSeccion()),
            if (pie != null) ...[const SizedBox(height: Esp.s), pie],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoOrigen() {
    final origen = widget.origenItem!;
    return _recuadroOrigen(
      titulo: 'Línea de',
      nombre: origen.nombreCompleto.trim(),
      pie: Wrap(
        spacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          etiquetaTipoSocio(origen.tipoSocio),
          Text(origen.telefono, style: context.numero()),
        ],
      ),
    );
  }

  Widget _buildInfoOrigenPermanente() => _recuadroOrigen(
    titulo: 'Titular antes del cambio',
    nombre: widget.cambioEditar!.nombreOrigen,
  );

  Widget _buildPeriodoInput() {
    final periodosAsync = ref.watch(periodosFacturaProvider);

    return periodosAsync.when(
      data: (periodos) {
        // Asignar por defecto el más reciente si no hay nada seleccionado
        if (_periodoSeleccionado == null && periodos.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _periodoSeleccionado = periodos.first);
          });
        }

        return DropdownButtonFormField<String>(
          value:
              (_periodoSeleccionado != null &&
                      periodos.contains(_periodoSeleccionado))
                  ? _periodoSeleccionado
                  : (periodos.isNotEmpty ? periodos.first : null),
          decoration: InputDecoration(
            labelText: 'Período en que se aplica',
            prefixIcon: const Icon(Icons.calendar_month, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Esquina.chica),
            ),
            isDense: true,
          ),
          items: [
            for (final p in periodos)
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: (val) {
            setState(() {
              _periodoSeleccionado = val;
            });
          },
          validator:
              (value) =>
                  value == null || value.isEmpty
                      ? 'Seleccione un período'
                      : null,
        );
      },
      // Del alto de un campo, para que el formulario no salte al llegar.
      loading:
          () => const SizedBox(height: 48, child: LinearProgressIndicator()),
      error:
          (e, _) => MensajeError(
            error: e,
            compacto: true,
            onReintentar: () => ref.invalidate(periodosFacturaProvider),
          ),
    );
  }

  Widget _buildTelefonoInput() {
    return TextFormField(
      controller: _telefonoController,
      readOnly: widget.origenItem != null || _isEditing,
      decoration: InputDecoration(
        labelText: 'Teléfono',
        prefixIcon: const Icon(Icons.phone, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Esquina.chica),
        ),
        // Solo lectura cuando viene de la fila: el relleno del tema lo dice.
        filled: widget.origenItem != null || _isEditing,
        fillColor:
            (widget.origenItem != null || _isEditing)
                ? Theme.of(context).colorScheme.surfaceContainerHighest
                : null,
        isDense: true,
      ),
      keyboardType: TextInputType.number,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'El teléfono es obligatorio.';
        }
        return null;
      },
    );
  }

  Widget _buildSelectorDestino() {
    final state = ref.watch(cambiosTigoProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ══════════════════════════════════════════════════════════════
        // SECCIÓN A: Búsqueda de destinatario existente
        // Solo visible cuando NO estamos registrando un nuevo externo
        // ══════════════════════════════════════════════════════════════
        if (!_modoNuevoExterno) ...[
          if (_destinoSeleccionado != null) ...[
            _buildDestinoSeleccionadoCard(),
            const SizedBox(height: 8),
          ] else ...[
            TextField(
              controller: _buscadorDestinoController,
              decoration: InputDecoration(
                labelText: 'Buscar destinatario existente',
                hintText: 'Nombre o teléfono...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon:
                    state.cargandoDestinos
                        ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                        : (_buscadorDestinoController.text.isNotEmpty
                            ? IconButton(
                              tooltip: 'Borrar búsqueda',
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _buscadorDestinoController.clear();
                                ref
                                    .read(cambiosTigoProvider.notifier)
                                    .cargarDestinos();
                              },
                            )
                            : null),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                isDense: true,
              ),
              onChanged: _onBuscadorDestinoChanged,
            ),
            if (_faltaDestino)
              const NotaDelDato(
                texto:
                    'Elige a quién pasa la línea: búscalo aquí o registra un nuevo externo.',
                tono: TonoNota.error,
              ),
            const SizedBox(height: 8),

            // Lista de resultados
            if (state.destinosDisponibles.isNotEmpty)
              DecoratedBox(
                decoration: ShapeDecoration(
                  shape: contornoSuperficie(
                    Theme.of(context).colorScheme,
                  ).copyWith(
                    borderRadius: BorderRadius.circular(Esquina.chica),
                  ),
                ),
                child: SizedBox(
                  height: 200,
                  child: ListView.separated(
                    itemCount: state.destinosDisponibles.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final destino = state.destinosDisponibles[index];
                      final sinNumero = destino.telefono.isEmpty;
                      return ListTile(
                        dense: true,
                        title: Text(destino.nombreCompleto.trim()),
                        subtitle: Text(
                          sinNumero ? 'Sin corporativo' : destino.telefono,
                          style: context.numero(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: etiquetaTipoSocio(destino.tipoSocio),
                        onTap:
                            () => setState(() {
                              _destinoSeleccionado = destino;
                              _faltaDestino = false;
                            }),
                      );
                    },
                  ),
                ),
              ),

            const SizedBox(height: Esp.m),

            // ── Salida hacia nuevo externo ──────────────────────────────
            Text('¿No está en la lista?', style: context.apagado()),
            const SizedBox(height: Esp.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed:
                    () => setState(() {
                      _modoNuevoExterno = true;
                      _destinoSeleccionado = null; // limpia selección previa
                      _buscadorDestinoController.clear();
                    }),
                icon: const Icon(Icons.person_add_alt, size: 18),
                label: const Text('Registrar nuevo externo'),
              ),
            ),
          ],
        ],

        // ══════════════════════════════════════════════════════════════
        // SECCIÓN B: Formulario de nuevo externo
        // Completamente independiente — sin buscador, sin lista
        // ══════════════════════════════════════════════════════════════
        if (_modoNuevoExterno)
          DecoratedBox(
            decoration: ShapeDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              shape: contornoSuperficie(Theme.of(context).colorScheme),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Esp.m, Esp.xs, Esp.xs, Esp.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Nuevo externo',
                          style: context.tituloSeccion(),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Volver a buscar destinatario',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed:
                            () => setState(() {
                              _modoNuevoExterno = false;
                              _nuevoExternoController.clear();
                            }),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: Esp.s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Autofocus: se abrió para escribir el nombre.
                        TextField(
                          controller: _nuevoExternoController,
                          autofocus: true,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: 'Nombre completo',
                            hintText: 'Ej: JUAN CARLOS MIRANDA',
                            prefixIcon: const Icon(Icons.badge, size: 18),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                Esquina.chica,
                              ),
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: Esp.m),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: _confirmarNuevoExterno,
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Usar este externo'),
                          ),
                        ),
                        if (_faltaDestino)
                          const NotaDelDato(
                            texto:
                                'Confirma el nuevo externo antes de guardar el cambio.',
                            tono: TonoNota.error,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// El destino elegido: un recuadro con el contorno principal (es la
  /// selección) y la forma de quitarlo.
  Widget _buildDestinoSeleccionadoCard() {
    final cs = Theme.of(context).colorScheme;
    final destino = _destinoSeleccionado!;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cs.surfaceContainerLow,
        shape: contornoSuperficie(cs, color: cs.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: Esp.m),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: cs.primary, size: 20),
            const SizedBox(width: Esp.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pasa a', style: context.apagado()),
                  Text(
                    destino.nombreCompleto.trim(),
                    style: context.tituloSeccion(),
                  ),
                  Text(
                    destino.telefono.isNotEmpty
                        ? destino.telefono
                        : 'Nuevo externo, todavía sin corporativo',
                    style: context.apagado(),
                  ),
                ],
              ),
            ),
            // Área táctil de 48 dp: sin padding cero ni BoxConstraints().
            IconButton(
              tooltip: 'Quitar destinatario',
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => setState(() => _destinoSeleccionado = null),
            ),
          ],
        ),
      ),
    );
  }

  /// Texto libre corto. Acepta acentos, ñ, números y signos básicos; el
  /// máximo coincide con la columna del SP para que no se trunque al aplicar.
  Widget _campoTexto({
    required TextEditingController controller,
    required String etiqueta,
    required String pista,
    required IconData icono,
    required int maximo,
    String? ayuda,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maximo,
      decoration: InputDecoration(
        labelText: etiqueta,
        hintText: pista,
        helperText: ayuda,
        helperMaxLines: 2,
        prefixIcon: Icon(icono, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Esquina.chica),
        ),
        isDense: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(r"[\p{L}\d\s\-.,/()']", unicode: true),
        ),
      ],
    );
  }

  Widget _buildButtons(BuildContext context) {
    final state = ref.watch(cambiosTigoProvider);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(onPressed: widget.onCancel, child: const Text('Cancelar')),
        const SizedBox(width: Esp.s),
        Flexible(
          child: BotonAccion(
            etiqueta: _isEditing ? 'Guardar cambios' : 'Registrar cambio',
            etiquetaOcupado: 'Guardando...',
            icono: Icons.save_outlined,
            ocupado: state.guardando,
            onPressed: _handleSubmit,
          ),
        ),
      ],
    );
  }

  void _confirmarNuevoExterno() {
    final nombre = _nuevoExternoController.text.trim();
    if (nombre.isEmpty) {
      // mostrarAviso: un SnackBar quedaría detrás de este diálogo.
      mostrarAviso(
        context,
        'Escribe el nombre del nuevo externo.',
        tono: TonoAviso.aviso,
      );
      return;
    }

    setState(() {
      _destinoSeleccionado = CambiosTigoEntity(
        codCambio: 0,
        codEmpleado: 0,
        codCuenta: 0,
        codTelefono: 0,
        telefono: '',
        tipoSocio: 'EXTERNO',
        nombreCompleto: nombre,
        descripcion: '',
        periodoCobrado: '',
        estado: '',
        nombreOrigen: '',
      );
      //_descripcionController.text = nombre.split(' ').first;
      _modoNuevoExterno = false; // regresa a sección de búsqueda
      _faltaDestino = false;
      _nuevoExternoController.clear();
      _buscadorDestinoController.clear(); // buscador limpio al volver
    });
  }
}
