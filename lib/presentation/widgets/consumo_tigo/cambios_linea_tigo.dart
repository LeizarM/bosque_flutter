import 'dart:async';

import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/cerrar_ruta.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/domain/entities/cambio_tigo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/form_cambios_linea_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cambios de titular de las líneas corporativas: la lista de números y el
/// historial de cambios (pendientes y aplicados) por período.
///
/// Colores: todos del tema. El tipo de titular y el estado del cambio van con
/// `Etiqueta` (ver `piezas_tigo.dart`), que garantiza contraste con las nueve
/// semillas y en oscuro.
class CambiosLineaScreen extends ConsumerStatefulWidget {
  final String periodoCobrado;
  const CambiosLineaScreen({super.key, required this.periodoCobrado});

  @override
  ConsumerState<CambiosLineaScreen> createState() => _CambiosLineaScreenState();
}

class _CambiosLineaScreenState extends ConsumerState<CambiosLineaScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _buscadorController = TextEditingController();
  final TextEditingController _buscadorCambiosController =
      TextEditingController();
  Timer? _debounce;
  Timer? _debounceCambios;
  String? _tipoSocioFiltro; // null=TODOS, 'EMPLEADO', 'EXTERNO', 'SIN ASIGNAR'
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(cambiosTigoProvider.notifier);
      notifier.cargarNumerosAsignados();
      notifier.cargarPeriodos(widget.periodoCobrado);
    });
  }

  @override
  void dispose() {
    _buscadorController.dispose();
    _buscadorCambiosController.dispose();
    _debounce?.cancel();
    _debounceCambios?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  CambiosTigoNotifier get _notifier => ref.read(cambiosTigoProvider.notifier);

  Future<int> _getCodUsuario() =>
      ref.read(userProvider.notifier).getCodUsuario();

  // Búsquedas con debounce: el SP filtra y setSearch* vuelve a la página 1.
  void _onSearchChanged(String valor) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => _notifier.setSearch(valor),
    );
  }

  void _onSearchCambiosChanged(String valor) {
    _debounceCambios?.cancel();
    _debounceCambios = Timer(
      const Duration(milliseconds: 500),
      () => _notifier.setSearchCambios(valor),
    );
  }

  void _cambiarTipoSocio(String? valor) {
    setState(() => _tipoSocioFiltro = valor);
    _notifier.setTipoSocio(valor);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cambiosTigoProvider);

    // El historial viene paginado y filtrado por estado, así que contar 'P'
    // en la lista solo es el total real si cabe en una página y el filtro no
    // excluye a los pendientes. Si no, no se muestra un número que mienta.
    final cuentaPendientesFiable =
        state.estadoFiltro != 'A' &&
        (state.cambiosRegistrados.isEmpty ||
            state.cambiosRegistrados.first.totalPaginas <= 1);
    final pendientes =
        cuentaPendientesFiable
            ? state.cambiosRegistrados.where((c) => c.estado == 'P').length
            : 0;

    // Mensajes del SP. ref.listen y no un postFrameCallback en build (que se
    // registraba en cada rebuild), y mostrarAviso y no SnackBar: el error de
    // guardar llega con el formulario abierto y el SnackBar quedaba detrás.
    // Un aviso a la vez: gana el error, después la advertencia, después el éxito.
    ref.listen<CambiosTigoState>(cambiosTigoProvider, (_, next) {
      final (String? texto, TonoAviso tono) =
          next.mensajeError != null
              ? (textoParaUsuario(next.mensajeError), TonoAviso.error)
              : next.mensajeAdvertencia != null
              ? (next.mensajeAdvertencia, TonoAviso.aviso)
              : (next.mensajeExito, TonoAviso.exito);
      if (texto == null) return;
      mostrarAviso(context, texto, tono: tono);
      _notifier.limpiarMensajes();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cambios de líneas corporativas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refrescar',
            onPressed: () {
              _notifier.cargarNumerosAsignados();
              _notifier.cargarCambiosRegistrados();
              // El reporte se vuelve a pedir la próxima vez que se abra.
              if (state.periodoCobrado != null) {
                ref.invalidate(
                  rptCambioLineaTigoProvider(state.periodoCobrado!),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Reporte de cambios del período (PDF)',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed:
                state.periodoCobrado == null
                    ? null
                    : () async {
                      ref.invalidate(
                        rptCambioLineaTigoProvider(state.periodoCobrado!),
                      );
                      await mostrarReportePdf(
                        context: context,
                        filename: 'RptCambios_${state.periodoCobrado}.pdf',
                        downloadFunction:
                            () => ref.read(
                              rptCambioLineaTigoProvider(
                                state.periodoCobrado!,
                              ).future,
                            ),
                      );
                    },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            const Tab(icon: Icon(Icons.phone_android), text: 'Números'),
            Tab(
              icon: const Icon(Icons.history),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Cambios'),
                  if (pendientes > 0) ...[
                    const SizedBox(width: Esp.s),
                    // Badge del tema: con semilla roja o en oscuro un naranja
                    // fijo no se leía.
                    Badge(label: Text('$pendientes')),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_tabNumeros(state), _tabCambios(state, pendientes)],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // PESTAÑA 1: NÚMEROS
  // ═══════════════════════════════════════════════════════════════════

  Widget _tabNumeros(CambiosTigoState state) {
    final hayFilas =
        !state.cargandoNumeros && state.numerosAsignados.isNotEmpty;
    final filtrando =
        (state.search?.isNotEmpty ?? false) || state.tipoSocioFiltro != null;

    return TablaTigo<CambiosTigoEntity>(
      items: state.numerosAsignados,
      cargando: state.cargandoNumeros,
      error: state.errorNumeros,
      onReintentar: _notifier.cargarNumerosAsignados,
      vacio:
          filtrando
              ? const MensajeVacio(
                icono: Icons.search_off,
                titulo: 'Ningún número coincide con el filtro',
                detalle:
                    'Prueba con otro nombre o teléfono, o elige "Todos" en el tipo.',
              )
              : const MensajeVacio(
                icono: Icons.phone_android,
                titulo: 'No hay líneas corporativas registradas',
                detalle:
                    'Las líneas aparecen aquí cuando se carga una factura Tigo.',
              ),
      buscador: _buscadorController,
      pistaBusqueda: 'Buscar por nombre o teléfono',
      onBuscar: _onSearchChanged,
      filtros: [
        // SegmentedButton y no cuatro FilterChip con colores fijos: es una
        // elección única y el tema ya sabe dibujarla.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String?>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: null, label: Text('Todos')),
              ButtonSegment(value: 'EMPLEADO', label: Text('Empleados')),
              ButtonSegment(value: 'EXTERNO', label: Text('Externos')),
              ButtonSegment(value: 'SIN ASIGNAR', label: Text('Sin asignar')),
            ],
            selected: {_tipoSocioFiltro},
            onSelectionChanged: (s) => _cambiarTipoSocio(s.first),
          ),
        ),
      ],
      pagina: hayFilas ? state.paginaNumeros : null,
      totalPaginas: hayFilas ? state.numerosAsignados.first.totalPaginas : null,
      primeraFila: hayFilas ? state.numerosAsignados.first.fila : null,
      ultimaFila: hayFilas ? state.numerosAsignados.last.fila : null,
      onPagina: _notifier.setPaginaNumeros,
      tamanoPagina: state.tamanoPaginaNumeros,
      onTamanoPagina: _notifier.setTamanoPaginaNumeros,
      columnas: [
        ColumnaTigo(
          etiqueta: '#',
          ancho: 48,
          alineacion: Alignment.centerRight,
          celda: (e) => numeroDeFila(context, e.fila),
        ),
        ColumnaTigo(
          etiqueta: 'Tipo',
          flex: 2,
          celda: (e) => etiquetaTipoSocio(e.tipoSocio),
        ),
        ColumnaTigo(
          etiqueta: 'Nombre',
          flex: 4,
          celda:
              (e) => Text(
                e.nombreCompleto.trim(),
                style: const TextStyle(fontWeight: Peso.titulo),
              ),
        ),
        ColumnaTigo(
          etiqueta: 'Teléfono',
          flex: 2,
          celda: (e) => Text(e.telefono, style: context.numero()),
        ),
        ColumnaTigo(
          etiqueta: 'Descripción',
          flex: 3,
          celda:
              (e) =>
                  e.descripcion.isNotEmpty
                      ? Text(e.descripcion)
                      : Text('—', style: context.apagado()),
        ),
        ColumnaTigo(
          etiqueta: 'Cambio',
          flex: 3,
          celda:
              (e) =>
                  e.estado == 'P'
                      ? etiquetaEstadoCambio('P', periodo: e.periodoCobrado)
                      : const Text('—'),
        ),
        ColumnaTigo(
          etiqueta: '',
          ancho: 104,
          alineacion: Alignment.centerRight,
          celda: _accionesNumero,
        ),
      ],
      tarjeta:
          (e) => TarjetaTigo(
            destacada: e.estado == 'P',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.nombreCompleto.trim(),
                        style: context.tituloSeccion(),
                      ),
                      const SizedBox(height: Esp.xs),
                      Text(e.telefono, style: context.numero()),
                      if (e.descripcion.isNotEmpty) ...[
                        const SizedBox(height: Esp.xs),
                        Text(e.descripcion, style: context.apagado()),
                      ],
                      const SizedBox(height: Esp.s),
                      Wrap(
                        spacing: Esp.s,
                        runSpacing: Esp.xs,
                        children: [
                          etiquetaTipoSocio(e.tipoSocio),
                          if (e.estado == 'P')
                            etiquetaEstadoCambio(
                              'P',
                              periodo: e.periodoCobrado,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _accionesNumero(e),
              ],
            ),
          ),
    );
  }

  /// Solo la línea externa tiene descripción propia (tTigoSocios); la del
  /// corporativo principal sale del nombre del empleado.
  Widget _accionesNumero(CambiosTigoEntity e) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (e.tipoSocio == 'EXTERNO' && e.codCuenta != 0)
          IconButton(
            tooltip: 'Editar descripción',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => _editarDescripcionLinea(context, e),
          ),
        _botonCambiar(e),
      ],
    );
  }

  Widget _botonCambiar(CambiosTigoEntity e) {
    final sinAsignar = e.tipoSocio == 'SIN ASIGNAR';
    return IconButton(
      tooltip: sinAsignar ? 'Asignar número' : 'Cambiar titular',
      icon: Icon(sinAsignar ? Icons.person_add_alt : Icons.swap_horiz),
      color: Theme.of(context).colorScheme.primary,
      onPressed: () => _mostrarFormulario(context, item: e),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // PESTAÑA 2: HISTORIAL DE CAMBIOS
  // ═══════════════════════════════════════════════════════════════════

  /// [pendientes] solo es > 0 cuando la cuenta es fiable (ver build).
  Widget _tabCambios(CambiosTigoState state, int pendientes) {
    final tabla = _tablaCambios(state);
    if (pendientes == 0) return tabla;
    // Lo que más se malinterpreta: un pendiente todavía no movió la línea.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.l),
          child: NotaDelDato(
            tono: TonoNota.aviso,
            texto:
                pendientes == 1
                    ? 'Hay 1 cambio pendiente: la línea sigue con su titular '
                        'actual hasta que pulses "Aplicar cambios".'
                    : 'Hay $pendientes cambios pendientes: las líneas siguen '
                        'con su titular actual hasta que pulses "Aplicar cambios".',
          ),
        ),
        Expanded(child: tabla),
      ],
    );
  }

  Widget _tablaCambios(CambiosTigoState state) {
    final hayFilas =
        !state.cargandoCambios && state.cambiosRegistrados.isNotEmpty;
    final filtrando =
        (state.searchCambios?.isNotEmpty ?? false) ||
        state.estadoFiltro != null;
    final puedeEliminar = tienePermisoDeBoton(ref, 'btnEliminarCambioTigo');

    return TablaTigo<CambiosTigoEntity>(
      items: state.cambiosRegistrados,
      cargando: state.cargandoCambios,
      error: state.errorCambios,
      onReintentar: _notifier.cargarCambiosRegistrados,
      vacio:
          filtrando
              ? const MensajeVacio(
                icono: Icons.search_off,
                titulo: 'Ningún cambio coincide con el filtro',
                detalle:
                    'Prueba con otra búsqueda o elige "Todos" en el estado.',
              )
              : MensajeVacio(
                icono: Icons.history,
                titulo: 'No hay cambios de línea',
                detalle:
                    (state.periodoCobrado == null ||
                            state.periodoCobrado == 'TODOS')
                        ? 'Regístralos desde la pestaña Números con "Cambiar titular".'
                        : 'No hay cambios en ${state.periodoCobrado}. Regístralos desde la pestaña Números o elige otro período.',
              ),
      buscador: _buscadorCambiosController,
      pistaBusqueda: 'Buscar por destino o teléfono',
      onBuscar: _onSearchCambiosChanged,
      filtros: [
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String>(
            value:
                state.periodosDisponibles.contains(state.periodoCobrado)
                    ? state.periodoCobrado
                    : (state.periodosDisponibles.isNotEmpty
                        ? state.periodosDisponibles.first
                        : null),
            isDense: true,
            decoration: _decoracionFiltro('Período'),
            items: [
              for (final p in state.periodosDisponibles)
                DropdownMenuItem(value: p, child: Text(p)),
            ],
            onChanged: (p) {
              if (p != null) _notifier.setPeriodoCobrado(p);
            },
          ),
        ),
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String?>(
            value: state.estadoFiltro,
            isDense: true,
            decoration: _decoracionFiltro('Estado'),
            items: const [
              DropdownMenuItem(value: null, child: Text('Todos')),
              DropdownMenuItem(value: 'P', child: Text('Pendiente')),
              DropdownMenuItem(value: 'A', child: Text('Aplicado')),
            ],
            onChanged: _notifier.setEstadoFiltro,
          ),
        ),
        if (tienePermisoDeBoton(ref, 'btnAplicarCambiosTigo'))
          BotonAccion(
            etiqueta: 'Aplicar cambios',
            etiquetaOcupado: 'Aplicando...',
            icono: Icons.playlist_add_check,
            ocupado: state.aplicando,
            onPressed: () => _confirmarAplicarCambios(context),
          ),
      ],
      pagina: hayFilas ? state.paginaCambios : null,
      totalPaginas:
          hayFilas ? state.cambiosRegistrados.first.totalPaginas : null,
      primeraFila: hayFilas ? state.cambiosRegistrados.first.fila : null,
      ultimaFila: hayFilas ? state.cambiosRegistrados.last.fila : null,
      onPagina: _notifier.setPaginaCambios,
      tamanoPagina: state.tamanoPaginaCambios,
      onTamanoPagina: _notifier.setTamanoPaginaCambios,
      columnas: [
        ColumnaTigo(
          etiqueta: '#',
          ancho: 48,
          alineacion: Alignment.centerRight,
          celda: (e) => numeroDeFila(context, e.fila),
        ),
        // La línea primero: es de lo que trata la fila.
        ColumnaTigo(
          etiqueta: 'Línea',
          flex: 2,
          celda: (e) => Text(e.telefono, style: context.numero(fuerte: true)),
        ),
        ColumnaTigo(
          etiqueta: 'Cambio de titular',
          flex: 7,
          celda:
              (e) => CambioDeTitular(
                origen: e.nombreOrigen,
                destino: e.nombreCompleto,
              ),
        ),
        ColumnaTigo(
          etiqueta: 'Motivo',
          flex: 4,
          celda:
              (e) =>
                  e.descripcion.isEmpty
                      ? Text('—', style: context.apagado())
                      : Tooltip(
                        message: e.descripcion,
                        child: Text(
                          e.descripcion,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
        ),
        ColumnaTigo(
          etiqueta: 'Período',
          flex: 2,
          celda: (e) => Text(e.periodoCobrado, style: context.numero()),
        ),
        ColumnaTigo(
          etiqueta: 'Estado',
          flex: 2,
          celda: (e) => etiquetaEstadoCambio(e.estado),
        ),
        ColumnaTigo(
          etiqueta: '',
          ancho: 104,
          alineacion: Alignment.centerRight,
          celda: (e) => _accionesCambio(e, puedeEliminar),
        ),
      ],
      tarjeta:
          (e) => TarjetaTigo(
            destacada: e.estado == 'P',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: e.telefono,
                              style: context.numero(fuerte: true),
                            ),
                            TextSpan(
                              text: '  ·  ${e.periodoCobrado}',
                              style: context.apagado(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Esp.s),
                      CambioDeTitular(
                        origen: e.nombreOrigen,
                        destino: e.nombreCompleto,
                        enTarjeta: true,
                      ),
                      if (e.descripcion.isNotEmpty) ...[
                        const SizedBox(height: Esp.xs),
                        Text(
                          'Motivo: ${e.descripcion}',
                          style: context.apagado(),
                        ),
                      ],
                      const SizedBox(height: Esp.s),
                      etiquetaEstadoCambio(e.estado),
                    ],
                  ),
                ),
                _accionesCambio(e, puedeEliminar),
              ],
            ),
          ),
    );
  }

  InputDecoration _decoracionFiltro(String etiqueta) => InputDecoration(
    labelText: etiqueta,
    isDense: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Esquina.chica),
    ),
  );

  /// Un cambio pendiente se edita entero o se borra. Del aplicado solo se
  /// corrige el motivo (la línea ya se movió); el SP impone esa regla.
  Widget _accionesCambio(CambiosTigoEntity e, bool puedeEliminar) {
    if (e.estado != 'P') {
      return IconButton(
        tooltip: 'Editar motivo',
        icon: const Icon(Icons.edit_note_outlined, size: 20),
        onPressed: () => _editarMotivo(context, e),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Editar cambio',
          icon: const Icon(Icons.edit_outlined, size: 20),
          onPressed: () => _mostrarFormulario(context, cambio: e),
        ),
        if (puedeEliminar)
          IconButton(
            tooltip: 'Eliminar cambio',
            icon: Icon(
              Icons.delete_outline,
              size: 20,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _confirmarEliminar(context, e),
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // ACCIONES
  // ═══════════════════════════════════════════════════════════════════

  void _mostrarFormulario(
    BuildContext context, {
    CambiosTigoEntity? item,
    CambiosTigoEntity? cambio,
  }) {
    final periodoState = ref.read(cambiosTigoProvider).periodoCobrado;
    showDialog(
      context: context,
      builder:
          (ctx) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Esquina.media),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: Esp.l,
              vertical: Esp.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
              child: SingleChildScrollView(
                child: FormularioCambioLinea(
                  // El período del filtro; si es 'TODOS', el de la factura.
                  periodoCobrado:
                      (periodoState == null || periodoState == 'TODOS')
                          ? widget.periodoCobrado
                          : periodoState,
                  origenItem: item,
                  cambioEditar: cambio,
                  onSave: (entity) async {
                    final audUsuario = await _getCodUsuario();
                    final ok =
                        item?.tipoSocio == 'SIN ASIGNAR'
                            // Asignación inmediata, sin pendiente.
                            ? await _notifier.asignarNumeroSinAsignar(
                              entity,
                              audUsuario,
                            )
                            : await _notifier.registrarCambio(
                              entity,
                              audUsuario,
                            );
                    // Pop directo: ya se guardó, no hay que pasar por la
                    // guardia de salida del formulario.
                    if (ok && ctx.mounted) cerrarRuta(ctx, true);
                  },
                  // maybePop: pasa por la guardia y pregunta si hay cambios.
                  onCancel: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.of(ctx).maybePop();
                  },
                ),
              ),
            ),
          ),
    );
  }

  Future<void> _editarMotivo(
    BuildContext context,
    CambiosTigoEntity cambio,
  ) async {
    final audUsuario = await _getCodUsuario();
    if (!context.mounted) return;
    await showDialog<bool>(
      context: context,
      builder:
          (_) => _DialogoTexto(
            titulo: 'Motivo del cambio',
            contexto:
                '${cambio.telefono} · ${cambio.periodoCobrado} · '
                'pasó a ${cambio.nombreCompleto.trim()}',
            etiqueta: 'Motivo',
            pista: 'Ej: Retiro, cambio de sucursal…',
            inicial: cambio.descripcion,
            maximo: 100,
            textoBoton: 'Guardar motivo',
            onGuardar:
                (motivo) =>
                    _notifier.actualizarMotivo(cambio, motivo, audUsuario),
          ),
    );
  }

  Future<void> _editarDescripcionLinea(
    BuildContext context,
    CambiosTigoEntity linea,
  ) async {
    final audUsuario = await _getCodUsuario();
    if (!context.mounted) return;
    await showDialog<bool>(
      context: context,
      builder:
          (_) => _DialogoTexto(
            titulo: 'Descripción en factura',
            contexto: '${linea.telefono} · ${linea.nombreCompleto.trim()}',
            etiqueta: 'Descripción',
            pista: 'Ej: LIBRE, ARQUITECTA PAOLA TORRICO…',
            ayuda:
                'Quién usa la línea. Se aplica a la factura del período '
                'en curso; los períodos ya ejecutados no cambian.',
            inicial: linea.descripcion,
            maximo: 50,
            textoBoton: 'Guardar descripción',
            onGuardar:
                (texto) =>
                    _notifier.editarDescripcionLinea(linea, texto, audUsuario),
          ),
    );
  }

  Future<void> _confirmarEliminar(
    BuildContext context,
    CambiosTigoEntity cambio,
  ) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar cambio pendiente',
      detalle:
          'La línea ${cambio.telefono} ya no pasará a '
          '${cambio.nombreCompleto.trim()} en ${cambio.periodoCobrado}: '
          'sigue con su titular actual.',
      textoConfirmar: 'Eliminar cambio',
      destructiva: true,
    );
    if (!ok) return;
    final audUsuario = await _getCodUsuario();
    if (!mounted) return;
    await _notifier.eliminarCambio(cambio.codCambio, audUsuario);
  }

  Future<void> _confirmarAplicarCambios(BuildContext context) async {
    final periodoActivo = ref.read(cambiosTigoProvider).periodoCobrado;
    if (periodoActivo == null || periodoActivo == 'TODOS') {
      mostrarAviso(
        context,
        'Elige un período en el filtro para aplicar sus cambios.',
        tono: TonoAviso.aviso,
      );
      return;
    }

    // No se cuentan los pendientes aquí: la lista en pantalla es una página y
    // puede estar filtrada por estado, así que el número sería falso (y con el
    // filtro en "Aplicado" bloqueaba aplicar aunque hubiera pendientes). El SP
    // aplica todos los del período y devuelve cuántos fueron.
    final ok = await confirmar(
      context,
      titulo: 'Aplicar cambios de $periodoActivo',
      detalle:
          'Se aplicarán todos los cambios pendientes del período '
          '$periodoActivo: los titulares de esas líneas corporativas se '
          'actualizan y los cambios pasan a "Aplicado".',
      textoConfirmar: 'Aplicar cambios',
    );
    if (!ok) return;

    final audUsuario = await _getCodUsuario();
    if (!mounted) return;
    await _notifier.aplicarCambios(periodoActivo, audUsuario);
  }
}

/// Edita un solo texto corto: el motivo de un cambio aplicado o la
/// descripción en factura de una línea externa.
class _DialogoTexto extends StatefulWidget {
  final String titulo;

  /// De qué línea/cambio se trata (teléfono, período, titular).
  final String contexto;
  final String etiqueta;
  final String pista;
  final String? ayuda;
  final String inicial;

  /// Igual a la columna del SP, para que no se trunque.
  final int maximo;
  final String textoBoton;
  final Future<bool> Function(String texto) onGuardar;

  const _DialogoTexto({
    required this.titulo,
    required this.contexto,
    required this.etiqueta,
    required this.pista,
    this.ayuda,
    required this.inicial,
    required this.maximo,
    required this.textoBoton,
    required this.onGuardar,
  });

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final TextEditingController _motivo = TextEditingController(
    text: widget.inicial,
  );
  bool _guardando = false;

  bool get _hayCambios => _motivo.text.trim() != widget.inicial.trim();

  @override
  void initState() {
    super.initState();
    _motivo.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    setState(() => _guardando = true);
    final ok = await widget.onGuardar(_motivo.text.trim());
    if (!mounted) return;
    setState(() => _guardando = false);
    // El resultado (éxito o error del SP) lo avisa la pantalla.
    if (ok) cerrarRuta(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return GuardiaDeSalida(
      hayCambios: _hayCambios && !_guardando,
      child: AlertDialog(
        title: Text(widget.titulo),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.contexto, style: context.apagado()),
                const SizedBox(height: Esp.l),
                TextField(
                  controller: _motivo,
                  autofocus: true,
                  maxLength: widget.maximo,
                  enabled: !_guardando,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r"[\p{L}\d\s\-.,/()']", unicode: true),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: widget.etiqueta,
                    hintText: widget.pista,
                    helperText: widget.ayuda,
                    helperMaxLines: 3,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Esquina.chica),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed:
                _guardando ? null : () => Navigator.of(context).maybePop(),
            child: const Text('Cancelar'),
          ),
          BotonAccion(
            etiqueta: widget.textoBoton,
            etiquetaOcupado: 'Guardando...',
            icono: Icons.save_outlined,
            ocupado: _guardando,
            onPressed: _hayCambios ? _guardar : null,
          ),
        ],
      ),
    );
  }
}
