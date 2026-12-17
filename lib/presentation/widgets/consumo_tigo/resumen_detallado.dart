import 'dart:async';
import 'dart:typed_data';

import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/tigo_ejecutado_entity.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/tigo_tree_config.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

/// Detalle de una factura Tigo por empleado y línea, con los reportes y la
/// ejecución del período.
///
/// Colores: todos del tema. El rojo queda para lo que es un problema de
/// verdad (líneas "sin asignar"); "ejecutado" es un estado normal y va como
/// etiqueta de éxito, no en rojo como antes.
class ResumenDetalladoScreen extends ConsumerStatefulWidget {
  final String periodoCobrado;
  const ResumenDetalladoScreen({super.key, required this.periodoCobrado});

  @override
  ConsumerState<ResumenDetalladoScreen> createState() =>
      _ResumenDetalladoScreenState();
}

class _ResumenDetalladoScreenState
    extends ConsumerState<ResumenDetalladoScreen> {
  final TextEditingController _buscadorController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // Si la factura ya figura como ejecutada, se muestra el árbol ejecutado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final facturas = ref.read(facturasTigoProvider).asData?.value ?? [];
      final isEjecutado = facturas.any(
        (f) =>
            f.periodoCobrado == widget.periodoCobrado &&
            f.estado?.toUpperCase() == 'EJECUTADO',
      );
      if (isEjecutado) {
        ref
            .read(resumenDetalladoProvider(widget.periodoCobrado).notifier)
            .setMostrarEjecutado(true);
      }
    });
  }

  @override
  void dispose() {
    _buscadorController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════
  // REPORTES
  // ═══════════════════════════════════════════════════════════════════

  List<_ReporteItem> get _reportes => [
    _ReporteItem(
      label: 'Reporte general',
      icon: Icons.picture_as_pdf_outlined,
      permissionName: 'btnReporteGeneralTigo',
      pdfName: 'RptConsumoTigo',
      getFuture: () {
        ref.invalidate(jasperPdfFacturasTigoProvider(widget.periodoCobrado));
        return ref.read(
          jasperPdfFacturasTigoProvider(widget.periodoCobrado).future,
        );
      },
    ),
    _ReporteItem(
      label: 'Líneas corporativas',
      icon: Icons.description_outlined,
      permissionName: 'btnReporteCambiosTigo',
      pdfName: 'RptCambiosTigo',
      getFuture: () {
        ref.invalidate(rptCambiosTigo(widget.periodoCobrado));
        return ref.read(rptCambiosTigo(widget.periodoCobrado).future);
      },
    ),
    _ReporteItem(
      label: 'Corporativos del personal',
      icon: Icons.people_outline,
      permissionName: 'btnRptCorporativosPersonal',
      pdfName: 'RptCorporativosPersonal',
      getFuture: () {
        ref.invalidate(rptCorporativosPersonal(widget.periodoCobrado));
        return ref.read(rptCorporativosPersonal(widget.periodoCobrado).future);
      },
    ),
  ];

  /// Solo los reportes que el usuario tiene permitidos (para no ofrecer un
  /// menú con opciones que no puede usar).
  List<_ReporteItem> get _reportesPermitidos => [
    for (final r in _reportes)
      if (r.permissionName == null ||
          tienePermisoDeBoton(ref, r.permissionName!))
        r,
  ];

  Future<void> _abrirReporte(_ReporteItem item) async {
    try {
      final bytes = await item.getFuture();
      // Directo al diálogo de impresión del navegador (decisión del usuario:
      // el visor de Bosque termina abriendo el mismo diálogo al imprimir).
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: '${item.pdfName}_${widget.periodoCobrado}',
      );
    } catch (e) {
      if (!mounted) return;
      avisar(
        context,
        'No se pudo abrir "${item.label}": ${textoParaUsuario(e)}',
        esError: true,
      );
    }
  }

  void _mostrarMenuReportesMobile() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder:
          (hoja) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Esp.xl, 0, Esp.xl, Esp.s),
                  child: Text('Reportes', style: context.tituloSeccion()),
                ),
                for (final item in _reportesPermitidos)
                  ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.label),
                    onTap: () {
                      Navigator.pop(hoja);
                      _abrirReporte(item);
                    },
                  ),
                const SizedBox(height: Esp.s),
              ],
            ),
          ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // EJECUCIÓN DEL PERÍODO
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _ejecutarProceso(ResumenDetalladoNotifier notifier) async {
    // Irreversible: genera los anticipos de lo que paga cada empleado y deja
    // el período como EJECUTADO (ver ejecutarPeriodo en el provider).
    final ok = await confirmar(
      context,
      titulo: 'Ejecutar el período ${widget.periodoCobrado}',
      detalle:
          'Se generan los anticipos con el monto que paga cada empleado y el '
          'período queda ejecutado. No se puede volver a ejecutar ni deshacer.',
      textoConfirmar: 'Ejecutar período',
      destructiva: true,
    );
    if (!ok) return;
    final audUsuario = await ref.read(userProvider.notifier).getCodUsuario();
    if (!mounted) return;
    await notifier.ejecutarPeriodo(widget.periodoCobrado, audUsuario);
    ref.invalidate(facturasTigoProvider);
  }

  // ═══════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(resumenDetalladoProvider(widget.periodoCobrado));
    final notifier = ref.read(
      resumenDetalladoProvider(widget.periodoCobrado).notifier,
    );

    // Resultado de ejecutar: el mensaje del SP tal cual, con el aviso de la app.
    ref.listen<ResumenDetalladoState>(
      resumenDetalladoProvider(widget.periodoCobrado),
      (previous, next) {
        if (next.mensajeError != null) {
          mostrarAviso(
            context,
            textoParaUsuario(next.mensajeError),
            tono: TonoAviso.error,
          );
          notifier.limpiarMensajes();
        } else if (next.mensajeExito != null) {
          mostrarAviso(context, next.mensajeExito!);
          notifier.limpiarMensajes();
        }
      },
    );

    // Observar SOLO el árbol necesario (evita doble llamada HTTP)
    final clave = (
      state.empresaFiltro,
      widget.periodoCobrado,
      state.buscadorTexto,
    );
    final asyncArbolData =
        state.mostrarEjecutado
            ? ref.watch(obtenerTigoEjecutado(clave))
            : ref.watch(tigoArbolDetallado(clave));
    final empresasAsync = ref.watch(tigoListarEmpresasProvider);

    // ¿Ya está ejecutado? Lo dice la lista de facturas.
    final yaEjecutado = ref
        .watch(facturasTigoProvider)
        .maybeWhen(
          data:
              (facturas) => facturas.any(
                (f) =>
                    f.periodoCobrado == widget.periodoCobrado &&
                    f.estado?.toUpperCase() == 'EJECUTADO',
              ),
          orElse: () => false,
        );
    final puedeEjecutar = tienePermisoDeBoton(ref, 'btnEjecutarTigo');
    // Cada reporte tiene su permiso; sin ninguno, no se ofrece un menú vacío.
    final hayReportes = _reportesPermitidos.isNotEmpty;

    // Ya ejecutado no se ofrece un botón apagado: la etiqueta "Ejecutado" de la
    // cabecera ya lo dice, y un botón gris parecía una acción rota.
    final botonEjecutar =
        (!puedeEjecutar || yaEjecutado)
            ? null
            : BotonAccion(
              etiqueta: yaEjecutado ? 'Período ejecutado' : 'Ejecutar período',
              etiquetaOcupado: 'Ejecutando...',
              icono: yaEjecutado ? Icons.check : Icons.play_arrow,
              ocupado: state.ejecutando,
              onPressed:
                  (yaEjecutado || state.ejecutando)
                      ? null
                      : () => _ejecutarProceso(notifier),
            );

    return Scaffold(
      appBar: AppBar(
        title: Text('Factura Tigo ${widget.periodoCobrado}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refrescar',
            onPressed: () {
              _recargarArbol(state);
              ref.invalidate(tigoListarEmpresasProvider);
            },
          ),
        ],
      ),
      // Tarjetas o tabla según el ancho del CAJÓN (LayoutBuilder), no de la
      // ventana: dentro del dashboard el sidebar se come su parte. Los
      // ref.watch/ref.listen quedan arriba, en build, y no dentro del builder.
      body: LayoutBuilder(
        builder: (context, cajon) {
          final esChico = Aire.de(cajon.maxWidth).esChico;
          final cabecera = _cabecera(
            state: state,
            notifier: notifier,
            asyncArbolData: asyncArbolData,
            empresasAsync: empresasAsync,
            yaEjecutado: yaEjecutado,
            esChico: esChico,
          );
          final buscador = _buscador(notifier);
          final resumen = _resumenMontos(
            asyncArbolData.valueOrNull,
            filtrado:
                state.buscadorTexto.trim().isNotEmpty ||
                (state.empresaFiltro != null &&
                    state.empresaFiltro != 'TODAS LAS EMPRESAS'),
            esChico: esChico,
          );
          final arbol = asyncArbolData.when(
            loading: () => EsqueletoLista(altoFila: esChico ? 96 : 48),
            error:
                (err, _) => MensajeError(
                  error: err,
                  onReintentar: () => _recargarArbol(state),
                ),
            data:
                (lista) =>
                    esChico
                        ? (lista.isEmpty
                            ? _vacioArbol(state)
                            : ListView.separated(
                              padding: const EdgeInsets.only(bottom: Esp.xxl),
                              itemCount: lista.length,
                              separatorBuilder:
                                  (_, __) => const SizedBox(height: Esp.s),
                              itemBuilder: (_, i) => _nodoMovil(lista[i]),
                            ))
                        : ArbolTigo<TigoEjecutadoEntity>(
                          items: lista,
                          id: (e) => e.codEmpleado.toString(),
                          hijos: (e) => e.items,
                          esProblema: TigoTreeConfig.esSinAsignar,
                          vacio: _vacioArbol(state),
                          // Si todas las líneas dicen EJECUTADO, la columna
                          // repetía lo mismo en cada fila: solo se muestra
                          // cuando hay alguna distinta.
                          columnas: TigoTreeConfig.getColumns(
                            mostrarEstado:
                                state.mostrarEjecutado &&
                                _hayEstadoDistinto(lista),
                          ),
                        ),
          );

          if (esChico) {
            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(Esp.m),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        cabecera,
                        const SizedBox(height: Esp.m),
                        resumen,
                        const SizedBox(height: Esp.m),
                        buscador,
                        const SizedBox(height: Esp.m),
                        Expanded(child: arbol),
                      ],
                    ),
                  ),
                ),
                // Acciones abajo, al alcance del pulgar. Sin reportes
                // permitidos ni botón de ejecutar, la barra no se muestra.
                if (hayReportes || botonEjecutar != null)
                  Material(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(Esp.s),
                        child: Row(
                          children: [
                            if (hayReportes)
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.assessment_outlined),
                                  label: const Text('Reportes'),
                                  onPressed: _mostrarMenuReportesMobile,
                                ),
                              ),
                            if (hayReportes && botonEjecutar != null)
                              const SizedBox(width: Esp.s),
                            if (botonEjecutar != null)
                              Expanded(child: botonEjecutar),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(Esp.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cabecera,
                const SizedBox(height: Esp.m),
                resumen,
                const SizedBox(height: Esp.m),
                Wrap(
                  spacing: Esp.m,
                  runSpacing: Esp.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(width: 360, child: buscador),
                    if (hayReportes) _menuReportes(),
                    if (botonEjecutar != null) botonEjecutar,
                  ],
                ),
                const SizedBox(height: Esp.m),
                Expanded(child: arbol),
              ],
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // PIEZAS DE LA PANTALLA
  // ═══════════════════════════════════════════════════════════════════

  /// ¿Alguna línea con un estado que no sea EJECUTADO?
  bool _hayEstadoDistinto(List<TigoEjecutadoEntity> lista) => lista.any(
    (p) =>
        p.estado.toUpperCase() != 'EJECUTADO' ||
        p.items.any((h) => h.estado.toUpperCase() != 'EJECUTADO'),
  );

  /// Lo primero que se quiere saber al abrir una factura: cuánto es, cuánto
  /// pone la empresa y cuánto se descuenta a los empleados. Se suma lo que
  /// está en pantalla (cada padre ya trae el total de sus líneas); si hay
  /// búsqueda o empresa elegida, lo dice para que no se lea como el total.
  Widget _resumenMontos(
    List<TigoEjecutadoEntity>? lista, {
    required bool filtrado,
    required bool esChico,
  }) {
    // Mientras carga se reserva el alto, así la tabla no salta.
    if (lista == null || lista.isEmpty) {
      return SizedBox(height: esChico ? 0 : 56);
    }
    // El backend agrega al final la fila resumen "ZZZ TOTAL" (codEmpleado
    // 9999, ver TigoController.obtenerArbolDetallado): sumarla duplicaba todo.
    lista = [
      for (final e in lista)
        if (e.codEmpleado != 9999 &&
            !e.nombreCompleto.trim().toUpperCase().startsWith('ZZZ TOTAL'))
          e,
    ];
    final cs = Theme.of(context).colorScheme;
    final total = lista.fold<double>(0, (s, e) => s + e.totalCobradoXCuenta);
    final empresa = lista.fold<double>(
      0,
      (s, e) => s + e.montoCubiertoXEmpresa,
    );
    final empleado = lista.fold<double>(0, (s, e) => s + e.montoEmpleado);
    final lineas = lista.fold<int>(
      0,
      (s, e) => s + (e.items.isEmpty ? 1 : e.items.length),
    );
    final sinAsignar = lista.where(TigoTreeConfig.esSinAsignar).length;

    Widget cifra(String etiqueta, String valor, {bool fuerte = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Esp.m,
            vertical: Esp.s,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etiqueta, style: context.apagado()),
              const SizedBox(height: Esp.xs),
              Text(
                valor,
                style:
                    fuerte
                        ? context.tituloSeccion()?.copyWith(
                          fontFeatures: cifrasTabulares,
                          fontWeight: Peso.dato,
                        )
                        : context.numero(),
              ),
            ],
          ),
        );

    return Material(
      color: cs.surfaceContainerLow,
      shape: contornoSuperficie(cs),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Esp.xs),
        child: Wrap(
          spacing: esChico ? 0 : Esp.l,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            cifra(
              filtrado ? 'Total (filtro)' : 'Total factura',
              FormatoMoneda.bs(total),
              fuerte: true,
            ),
            cifra('Empresa paga', FormatoMoneda.bs(empresa)),
            cifra('Empleados pagan', FormatoMoneda.bs(empleado), fuerte: true),
            cifra('Líneas', FormatoMoneda.entero.format(lineas)),
            if (sinAsignar > 0)
              Padding(
                padding: const EdgeInsets.all(Esp.s),
                child: Etiqueta(
                  texto:
                      sinAsignar == 1
                          ? '1 línea sin asignar'
                          : '$sinAsignar líneas sin asignar',
                  tono: TonoEtiqueta.error,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Período, estado y filtro de empresa. Wrap y no Row+Spacer: en anchos
  /// medios no entran en una línea y el combo baja a la siguiente.
  Widget _cabecera({
    required ResumenDetalladoState state,
    required ResumenDetalladoNotifier notifier,
    required AsyncValue<List<TigoEjecutadoEntity>> asyncArbolData,
    required AsyncValue<List<String>> empresasAsync,
    required bool yaEjecutado,
    required bool esChico,
  }) {
    final estado =
        state.mostrarEjecutado
            ? asyncArbolData.asData?.value.firstOrNull?.estado
            : null;
    final ejecutado = yaEjecutado || estado?.toUpperCase() == 'EJECUTADO';

    return Wrap(
      spacing: Esp.l,
      runSpacing: Esp.s,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Período ', style: context.apagado()),
            Text(
              widget.periodoCobrado,
              style: context.tituloSeccion()?.copyWith(
                fontFeatures: cifrasTabulares,
              ),
            ),
            const SizedBox(width: Esp.m),
            Etiqueta(
              texto:
                  ejecutado
                      ? 'Ejecutado'
                      : (estado?.isNotEmpty == true ? estado! : 'Sin ejecutar'),
              tono: ejecutado ? TonoEtiqueta.exito : TonoEtiqueta.neutro,
            ),
          ],
        ),
        empresasAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (err, _) => _errorEmpresas(err),
          data:
              (empresas) =>
                  empresas.isEmpty
                      ? const SizedBox.shrink()
                      : SizedBox(
                        width: esChico ? double.infinity : 260,
                        child: DropdownButtonFormField<String>(
                          value:
                              empresas.contains(state.empresaFiltro)
                                  ? state.empresaFiltro
                                  : null,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: 'Empresa',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                Esquina.chica,
                              ),
                            ),
                          ),
                          items: [
                            for (final e in empresas)
                              DropdownMenuItem(
                                value: e,
                                child: Text(e, overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: notifier.setEmpresa,
                        ),
                      ),
        ),
      ],
    );
  }

  Widget _buscador(ResumenDetalladoNotifier notifier) => TextField(
    controller: _buscadorController,
    decoration: InputDecoration(
      hintText: 'Buscar por nombre o teléfono',
      prefixIcon: const Icon(Icons.search),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
    ),
    onChanged: (val) {
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 500),
        () => notifier.setBuscador(val),
      );
    },
  );

  /// PopupMenuButton y no MenuAnchor, igual que Reportes de Planillas: abre
  /// como ruta con barrera, así un clic en cualquier otra parte lo cierra (el
  /// MenuAnchor quedaba abierto encima de la tabla).
  Widget _menuReportes() {
    final items = _reportesPermitidos;
    return PopupMenuButton<_ReporteItem>(
      tooltip: 'Reportes del período',
      position: PopupMenuPosition.under,
      offset: const Offset(0, Esp.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      onSelected: _abrirReporte,
      itemBuilder:
          (_) => [
            for (final item in items)
              PopupMenuItem<_ReporteItem>(
                value: item,
                child: Row(
                  children: [
                    Icon(item.icon, size: 20),
                    const SizedBox(width: Esp.m),
                    Text(item.label),
                  ],
                ),
              ),
          ],
      // IgnorePointer: el clic lo recibe el PopupMenuButton, no el botón.
      child: IgnorePointer(
        child: OutlinedButton.icon(
          icon: const Icon(Icons.assessment_outlined),
          label: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Reportes'),
              SizedBox(width: Esp.xs),
              Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
          onPressed: () {},
        ),
      ),
    );
  }

  /// Un empleado (con sus líneas desplegables) o una línea suelta, en tarjeta.
  /// "Sin asignar" va con la familia de error: una línea sin titular es un
  /// problema que hay que resolver en Cambios de línea.
  Widget _nodoMovil(TigoEjecutadoEntity nodo, {int nivel = 0}) {
    final cs = Theme.of(context).colorScheme;
    final sinAsignar = TigoTreeConfig.esSinAsignar(nodo);
    final fondo =
        sinAsignar
            ? cs.errorContainer
            : (nivel > 0 ? cs.surfaceContainerLow : cs.surface);
    final letra = sinAsignar ? cs.onErrorContainer : cs.onSurface;
    final estado = TigoTreeConfig.buildEstadoWidget(nodo);

    final detalle = DefaultTextStyle.merge(
      style: TextStyle(color: letra),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (nodo.corporativo?.isNotEmpty == true)
            Text(nodo.corporativo!, style: context.numero(color: letra)),
          if (nodo.items.isEmpty && nodo.descripcion.isNotEmpty)
            Text(nodo.descripcion, style: context.apagado()),
          if (nodo.empresa?.isNotEmpty == true)
            Text(nodo.empresa!, style: context.apagado()),
          if (estado != null) ...[const SizedBox(height: Esp.xs), estado],
          TigoTreeConfig.buildMontosRow(nodo),
        ],
      ),
    );

    final titulo = Row(
      children: [
        if (sinAsignar) ...[
          Icon(Icons.warning_amber_rounded, size: 18, color: letra),
          const SizedBox(width: Esp.xs),
        ],
        Expanded(
          child: Text(
            TigoTreeConfig.nombreLimpio(nodo),
            style: context.tituloSeccion()?.copyWith(color: letra),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(left: nivel > 0 ? Esp.l : 0),
      child: Material(
        color: fondo,
        shape: contornoSuperficie(cs),
        clipBehavior: Clip.antiAlias,
        child:
            nodo.items.isEmpty
                ? Padding(
                  padding: const EdgeInsets.all(Esp.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [titulo, const SizedBox(height: Esp.xs), detalle],
                  ),
                )
                : ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  iconColor: letra,
                  collapsedIconColor: letra,
                  tilePadding: const EdgeInsets.symmetric(horizontal: Esp.m),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    0,
                    0,
                    Esp.s,
                    Esp.s,
                  ),
                  title: titulo,
                  subtitle: detalle,
                  children: [
                    for (final hijo in nodo.items) ...[
                      const SizedBox(height: Esp.s),
                      _nodoMovil(hijo, nivel: nivel + 1),
                    ],
                  ],
                ),
      ),
    );
  }

  /// El combo de empresas falló: se dice en su lugar (antes desaparecía sin
  /// aviso y el filtro simplemente no estaba). Ancho fijo porque va en un Wrap.
  Widget _errorEmpresas(Object err) => SizedBox(
    width: 320,
    child: MensajeError(
      error: err,
      compacto: true,
      onReintentar: () => ref.invalidate(tigoListarEmpresasProvider),
    ),
  );

  /// Vuelve a pedir el árbol que se está mirando (ejecutado o preview).
  void _recargarArbol(ResumenDetalladoState state) {
    final clave = (
      state.empresaFiltro,
      widget.periodoCobrado,
      state.buscadorTexto,
    );
    ref.invalidate(tigoArbolDetallado(clave));
    ref.invalidate(obtenerTigoEjecutado(clave));
  }

  /// Distingue "el período no tiene líneas" de "el filtro no deja ninguna".
  Widget _vacioArbol(ResumenDetalladoState state) {
    final filtraEmpresa =
        state.empresaFiltro != null &&
        state.empresaFiltro != 'TODAS LAS EMPRESAS';
    final busca = state.buscadorTexto.trim().isNotEmpty;
    if (busca || filtraEmpresa) {
      return MensajeVacio(
        icono: Icons.search_off,
        titulo: 'Ninguna línea coincide',
        detalle:
            busca
                ? 'Nada coincide con "${state.buscadorTexto.trim()}"'
                    '${filtraEmpresa ? ' en ${state.empresaFiltro}' : ''}. '
                    'Prueba con otro nombre o teléfono.'
                : '${state.empresaFiltro} no tiene líneas en este período. '
                    'Elige otra empresa.',
      );
    }
    return MensajeVacio(
      icono: Icons.receipt_long_outlined,
      titulo: 'El período ${widget.periodoCobrado} no tiene líneas',
      detalle:
          'La factura no trajo consumos para este período. Revisa que se haya subido el Excel correcto.',
    );
  }
}

class _ReporteItem {
  final String label;
  final IconData icon;
  final String? permissionName; // null = lo ve cualquiera (hoy todos piden uno)
  final String pdfName;
  final Future<Uint8List> Function() getFuture;

  const _ReporteItem({
    required this.label,
    required this.icon,
    this.permissionName,
    required this.pdfName,
    required this.getFuture,
  });
}
