import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/cerrar_ruta.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/carga_factura_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/factura_tigo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/columnas_excel_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/resumen_detallado.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/cambios_linea_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/chips_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:file_picker/file_picker.dart';
// Solo lo usaba _abrirComparacionEmpresas (comentado).
// import 'package:printing/printing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FacturasEjecutadasView extends ConsumerStatefulWidget {
  const FacturasEjecutadasView({super.key});

  @override
  ConsumerState<FacturasEjecutadasView> createState() =>
      _FacturasEjecutadasViewState();
}

class _FacturasEjecutadasViewState
    extends ConsumerState<FacturasEjecutadasView> {
  Uint8List? bytesFacturas;
  String? fileNameFacturas;
  bool isLoading = false;

  /// null = todavía no se eligió: se muestra la gestión más reciente.
  String? _gestionSeleccionada;
  String? _estadoSeleccionado;

  @override
  Widget build(BuildContext context) {
    final facturasAsync = ref.watch(facturasTigoProvider);
    final puedeSubir = tienePermisoDeBoton(ref, 'btnSubirFacturaTigo');

    // Se mide el CAJÓN (LayoutBuilder) y no la ventana: dentro del dashboard
    // el sidebar se come su parte y MediaQuery miente. Va por fuera del
    // Scaffold porque el AppBar y el FAB también cambian con el ancho.
    return LayoutBuilder(
      builder: (context, cajon) {
        final esChico = Aire.de(cajon.maxWidth).esChico;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Consumo Tigo'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refrescar',
                onPressed: () => ref.invalidate(facturasTigoProvider),
              ),
              // En el teléfono las operaciones secundarias van al menú: como
              // botones ocupaban tres renglones antes de la primera factura.
              if (esChico) _menuOperaciones(),
            ],
          ),
          // La acción principal, al alcance del pulgar.
          floatingActionButton:
              esChico && puedeSubir
                  ? FloatingActionButton.extended(
                    onPressed: () => _mostrarDialogoSubirFactura(context, ref),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Subir factura'),
                  )
                  : null,
          body:
              esChico
                  ? _buildFacturasEjecutadasListMobile(facturasAsync)
                  // Ancho MÁXIMO, no fijo: entre 600 y 960 px antes se
                  // pedían 900 igual.
                  : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Esp.xl,
                      vertical: Esp.l,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: _buildFacturasEjecutadasList(facturasAsync),
                      ),
                    ),
                  ),
        );
      },
    );
  }

  /// Menú ⋮ del teléfono: las mismas operaciones de la barra de escritorio,
  /// con los mismos permisos de botón.
  Widget _menuOperaciones() {
    final opciones = <(String, IconData, VoidCallback)>[
      if (tienePermisoDeBoton(ref, 'btnCambiosLineaTigo'))
        (
          'Cambios de línea',
          Icons.swap_horiz,
          () => _navegarCambiosLinea(context),
        ),
      if (tienePermisoDeBoton(ref, 'btnVistaChipsTigo'))
        (
          'Reposiciones de chip',
          Icons.sim_card_alert_outlined,
          () => _navegarChipsTigo(context),
        ),
      // Comparar empresas (BOSQUE viejo vs web): ya no se usa, la migración
      // de planillas terminó. Ver _abrirComparacionEmpresas.
      // if (tienePermisoDeBoton(ref, 'btnRptComparacionEmpresas'))
      //   (
      //     'Comparar empresas',
      //     Icons.business_center_outlined,
      //     () => _abrirComparacionEmpresas(context),
      //   ),
    ];
    if (opciones.isEmpty) return const SizedBox.shrink();
    // PopupMenuButton: se cierra al tocar fuera (como Reportes en Planillas).
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Más opciones',
      icon: const Icon(Icons.more_vert),
      onSelected: (accion) => accion(),
      itemBuilder:
          (_) => [
            for (final (texto, icono, accion) in opciones)
              PopupMenuItem<VoidCallback>(
                value: accion,
                child: Row(
                  children: [
                    Icon(icono, size: 20),
                    const SizedBox(width: Esp.m),
                    Text(texto),
                  ],
                ),
              ),
          ],
    );
  }

  Future<int> getCodUsuario() async {
    return await ref.read(userProvider.notifier).getCodUsuario();
  }

  void _navegarCambiosLinea(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (_) =>
            // '' = la pantalla elige el período más reciente.
            const CambiosLineaScreen(periodoCobrado: ''),
      ),
    );
  }

  void _navegarChipsTigo(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ChipTigoScreen()));
  }

  // Comparación de empresas BOSQUE viejo vs web (p_list_tTigo_ejecutado R3).
  // Ya no se usa: la migración de planillas terminó. Se deja comentado.
  // Future<void> _abrirComparacionEmpresas(BuildContext context) async {
  //   try {
  //     ref.invalidate(rptComparacionEmpresas);
  //     final bytes = await ref.read(rptComparacionEmpresas.future);
  //     await Printing.layoutPdf(
  //       onLayout: (_) async => bytes,
  //       name: 'RptComparacionEmpresas',
  //     );
  //   } catch (e) {
  //     if (!context.mounted) return;
  //     avisar(
  //       context,
  //       'No se pudo abrir la comparación de empresas: ${textoParaUsuario(e)}',
  //       esError: true,
  //     );
  //   }
  // }

  /// Botón de la barra de operaciones. Del tema, sin color propio: antes cada
  /// uno tenía el suyo (gris, naranja, violeta, azul) solo para decorar, y con
  /// otra semilla o en oscuro quedaban fuera de lugar. La única distinción que
  /// importa es cuál es LA acción de la pantalla (subir la factura): esa va
  /// rellena, las demás con contorno.
  Widget _buildBotonOperacion({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isPrimary = false,
  }) {
    return isPrimary
        ? FilledButton.icon(
          icon: Icon(icon, size: 18),
          label: Text(label),
          onPressed: onPressed,
        )
        : OutlinedButton.icon(
          icon: Icon(icon, size: 18),
          label: Text(label),
          onPressed: onPressed,
        );
  }

  /// Barra de operaciones del layout ancho (en el teléfono van al menú ⋮ y
  /// al FAB, ver [_menuOperaciones]).
  Widget _buildGrupoOperaciones(BuildContext context, bool isMobile) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: isMobile ? WrapAlignment.center : WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PermissionWidget(
            buttonName: 'btnCambiosLineaTigo',
            child: _buildBotonOperacion(
              icon: Icons.swap_horiz,
              label: 'Cambios de línea',
              onPressed: () => _navegarCambiosLinea(context),
            ),
          ),
          PermissionWidget(
            buttonName: 'btnVistaChipsTigo',
            child: _buildBotonOperacion(
              icon: Icons.sim_card_alert_outlined,
              label: 'Reposiciones de chip',
              onPressed: () => _navegarChipsTigo(context),
            ),
          ),
          // Comparar empresas: ya no se usa (ver _abrirComparacionEmpresas).
          // PermissionWidget(
          //   buttonName: 'btnRptComparacionEmpresas',
          //   child: _buildBotonOperacion(
          //     icon: Icons.business_center_outlined,
          //     label: 'Comparar empresas',
          //     onPressed: () => _abrirComparacionEmpresas(context),
          //   ),
          // ),
          if (!isMobile)
            SizedBox(
              height: 32,
              child: VerticalDivider(
                width: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          PermissionWidget(
            buttonName: 'btnSubirFacturaTigo',
            child: _buildBotonOperacion(
              icon: Icons.upload_file,
              label: 'Subir factura',
              isPrimary: true,
              onPressed:
                  () async => await _mostrarDialogoSubirFactura(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  /// Total de la factura y la flecha que dice "esto se abre".
  Widget _totalYChevron(FacturaTigoEntity factura) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        FormatoMoneda.bs(factura.totalCobradoXCuenta),
        style: context.numero(fuerte: true),
      ),
      const SizedBox(width: Esp.s),
      Icon(
        Icons.chevron_right,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ],
  );

  /// Diferencia de cada período con el anterior que exista, con TODAS las
  /// facturas (no solo las filtradas): enero se compara con diciembre del año
  /// anterior aunque se esté mirando una sola gestión.
  Map<String, double> _variaciones(List<FacturaTigoEntity> facturas) {
    final orden = [...facturas]
      ..sort((a, b) => a.periodoCobrado.compareTo(b.periodoCobrado));
    return {
      for (var i = 1; i < orden.length; i++)
        orden[i].periodoCobrado:
            orden[i].totalCobradoXCuenta - orden[i - 1].totalCobradoXCuenta,
    };
  }

  /// "▲ 12.12" / "▼ 1.35" / "—". Neutro: subir o bajar no es bueno ni malo
  /// por sí solo, es para notar el salto y entrar a ver.
  Widget _variacion(double? delta) {
    final cs = Theme.of(context).colorScheme;
    final estilo = context.numero(color: cs.onSurfaceVariant);
    if (delta == null) return Text('—', style: estilo);
    if (delta.abs() < 0.005)
      return Text('Sin cambio', style: context.apagado());
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          delta > 0 ? Icons.arrow_upward : Icons.arrow_downward,
          size: 14,
          color: cs.onSurfaceVariant,
        ),
        const SizedBox(width: Esp.xs),
        Text(FormatoMoneda.monto.format(delta.abs()), style: estilo),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // FILTRO POR GESTIÓN
  //
  // Antes se filtraba por período, con "Todos" por defecto: la pantalla
  // arrancaba mostrando todas las facturas de todos los años. Ahora el filtro
  // es la gestión (el año) y arranca en la más reciente. Es solo Flutter: el
  // período llega como 'yyyy-MM' (p_list_tTigoFactura, acción C) y la lista
  // completa es una fila por mes.
  // ═══════════════════════════════════════════════════════════════════

  static const _todas = 'TODAS';

  /// 'yyyy' de un período 'yyyy-MM'. Si algún día llegara otro formato, la
  /// factura cae en su propia "gestión" en vez de perderse.
  String _gestionDe(FacturaTigoEntity f) =>
      f.periodoCobrado.length >= 4
          ? f.periodoCobrado.substring(0, 4)
          : f.periodoCobrado;

  /// Gestiones sin repetir, la más reciente primero.
  List<String> _gestiones(List<FacturaTigoEntity> facturas) =>
      facturas.map(_gestionDe).toSet().toList()..sort((a, b) => b.compareTo(a));

  /// La gestión que se está mirando: la elegida, o la más reciente si todavía
  /// no se eligió ninguna (o la elegida ya no existe).
  String _gestionActiva(List<FacturaTigoEntity> facturas) {
    final gestiones = _gestiones(facturas);
    if (_gestionSeleccionada == _todas) return _todas;
    if (gestiones.contains(_gestionSeleccionada)) return _gestionSeleccionada!;
    return gestiones.isNotEmpty ? gestiones.first : _todas;
  }

  List<FacturaTigoEntity> _filtrar(List<FacturaTigoEntity> facturas) {
    final gestion = _gestionActiva(facturas);
    return facturas.where((f) {
        final gestionOk = gestion == _todas || _gestionDe(f) == gestion;
        final estadoOk =
            _estadoSeleccionado == null ||
            (f.estado ?? 'Sin estado') == _estadoSeleccionado;
        return gestionOk && estadoOk;
      }).toList()
      ..sort((a, b) => b.periodoCobrado.compareTo(a.periodoCobrado));
  }

  /// Gestión y estado, más el resumen de lo que se está viendo. Se arman con
  /// lo último que llegó, así no desaparecen mientras recarga ni si falla.
  Widget _filtros(
    AsyncValue<List<FacturaTigoEntity>> facturasAsync, {
    required bool esChico,
  }) {
    final facturas = facturasAsync.valueOrNull ?? const <FacturaTigoEntity>[];
    final gestiones = _gestiones(facturas);
    final estados =
        facturas.map((f) => f.estado ?? 'Sin estado').toSet().toList()..sort();
    final gestion = _gestionActiva(facturas);
    final visibles = _filtrar(facturas);
    final total = visibles.fold<double>(0, (s, f) => s + f.totalCobradoXCuenta);

    InputDecoration deco(String etiqueta) => InputDecoration(
      labelText: etiqueta,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
    );

    final combos = [
      SizedBox(
        width: esChico ? double.infinity : 180,
        child: DropdownButtonFormField<String>(
          value: gestion,
          isExpanded: true,
          decoration: deco('Gestión'),
          items: [
            for (final g in gestiones)
              DropdownMenuItem(value: g, child: Text(g)),
            const DropdownMenuItem(value: _todas, child: Text('Todas')),
          ],
          onChanged: (g) => setState(() => _gestionSeleccionada = g),
        ),
      ),
      SizedBox(
        width: esChico ? double.infinity : 200,
        child: DropdownButtonFormField<String?>(
          value:
              estados.contains(_estadoSeleccionado)
                  ? _estadoSeleccionado
                  : null,
          // isExpanded + ellipsis: a media pantalla de 360 px "No ejecutado"
          // no entra entero.
          isExpanded: true,
          decoration: deco('Estado'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Todos')),
            for (final e in estados)
              DropdownMenuItem(
                value: e,
                child: Text(_textoEstado(e), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (e) => setState(() => _estadoSeleccionado = e),
        ),
      ),
    ];

    // Lo que suma la gestión: lo primero que se quiere saber al abrir.
    final resumen =
        facturas.isEmpty
            ? const SizedBox.shrink()
            : Text.rich(
              TextSpan(
                style: context.apagado(),
                children: [
                  TextSpan(
                    text:
                        '${visibles.length} ${visibles.length == 1 ? 'factura' : 'facturas'}'
                        '${gestion == _todas ? '' : ' en $gestion'} · ',
                  ),
                  TextSpan(
                    text: FormatoMoneda.bs(total),
                    style: context.numero(fuerte: true),
                  ),
                ],
              ),
            );

    if (esChico) {
      // Teléfono: los dos combos en un solo renglón (antes, uno debajo del
      // otro, se comían un tercio de la pantalla) y el resumen debajo.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: combos[0]),
              const SizedBox(width: Esp.s),
              Expanded(child: combos[1]),
            ],
          ),
          const SizedBox(height: Esp.s),
          resumen,
        ],
      );
    }
    return Wrap(
      spacing: Esp.m,
      runSpacing: Esp.m,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [...combos, resumen],
    );
  }

  /// Recarga con datos en pantalla: la lista se queda y una barra de 2 px
  /// cuenta la espera. El alto se reserva siempre para que nada salte.
  Widget _barraRecarga(AsyncValue<List<FacturaTigoEntity>> facturasAsync) =>
      facturasAsync.isRefreshing
          ? const LinearProgressIndicator(minHeight: 2)
          : const SizedBox(height: 2);

  Widget _errorFacturas(Object error) => MensajeError(
    error: error,
    onReintentar: () => ref.invalidate(facturasTigoProvider),
  );

  /// Distingue "no hay ninguna factura" de "el filtro no deja ninguna".
  Widget _vacioFacturas({required bool hayFacturas}) {
    if (hayFacturas) {
      return const MensajeVacio(
        icono: Icons.search_off,
        titulo: 'Ninguna factura coincide con el filtro',
        detalle: 'Prueba con otra gestión o estado, o elige "Todas".',
      );
    }
    return const MensajeVacio(
      icono: Icons.receipt_long_outlined,
      titulo: 'Todavía no hay facturas Tigo',
      // El botón puede no estar (permiso btnSubirFacturaTigo): no se nombra.
      detalle: 'Aparecen aquí cuando se sube el Excel de la factura de Tigo.',
    );
  }

  Widget _buildFacturasEjecutadasListMobile(
    AsyncValue<List<FacturaTigoEntity>> facturasAsync,
  ) {
    // Un solo scroll: los filtros se van hacia arriba con la lista, así en un
    // teléfono las facturas tienen toda la pantalla. Las operaciones
    // secundarias están en el menú ⋮ y "Subir factura" es el FAB.
    Widget relleno(Widget hijo) =>
        SliverFillRemaining(hasScrollBody: false, child: hijo);

    final contenido = facturasAsync.when(
      loading:
          () => relleno(
            const SizedBox(height: 400, child: EsqueletoLista(altoFila: 64)),
          ),
      error: (err, _) => relleno(_errorFacturas(err)),
      data: (facturas) {
        final visibles = _filtrar(facturas);
        if (visibles.isEmpty) {
          return relleno(_vacioFacturas(hayFacturas: facturas.isNotEmpty));
        }
        final variaciones = _variaciones(facturas);
        return SliverList.separated(
          itemCount: visibles.length,
          separatorBuilder: (_, __) => const SizedBox(height: Esp.s),
          itemBuilder:
              (context, i) => _tarjetaFactura(
                visibles[i],
                variaciones[visibles[i].periodoCobrado],
              ),
        );
      },
    );

    return Column(
      children: [
        _barraRecarga(facturasAsync),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(facturasTigoProvider.future),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    Esp.l,
                    Esp.m,
                    Esp.l,
                    Esp.m,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _filtros(facturasAsync, esChico: true),
                  ),
                ),
                SliverPadding(
                  // Abajo deja lugar para el FAB, que si no tapa el total de
                  // la última factura.
                  padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, 88),
                  sliver: contenido,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Toda la tarjeta abre el detalle: período y estado a la izquierda, total
  /// a la derecha.
  Widget _tarjetaFactura(FacturaTigoEntity factura, double? variacion) {
    final ejecutado = factura.estado?.toUpperCase() == 'EJECUTADO';
    return TarjetaTigo(
      onTap: () => _navegarADetalle(context, factura.periodoCobrado),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  factura.periodoCobrado,
                  style: context.tituloSeccion()?.copyWith(
                    fontFeatures: cifrasTabulares,
                  ),
                ),
                const SizedBox(height: Esp.xs),
                Etiqueta(
                  texto: _textoEstado(factura.estado),
                  tono: ejecutado ? TonoEtiqueta.exito : TonoEtiqueta.neutro,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _totalYChevron(factura),
              if (variacion != null)
                Padding(
                  // Alineado con el total, no con la flecha.
                  padding: const EdgeInsets.only(right: 32),
                  child: _variacion(variacion),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// La base guarda "EJECUTADO" y "No ejecutado": se muestran con la misma
  /// capitalización.
  String _textoEstado(String? estado) {
    if (estado == null || estado.trim().isEmpty) return 'Sin estado';
    final t = estado.trim().toLowerCase();
    return t[0].toUpperCase() + t.substring(1);
  }

  Widget _buildFacturasEjecutadasList(
    AsyncValue<List<FacturaTigoEntity>> facturasAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _filtros(facturasAsync, esChico: false),
        const SizedBox(height: 16),
        // Botón subir factura alineado a la derecha y demas operaciones
        _buildGrupoOperaciones(context, false),
        const SizedBox(height: 16),
        _barraRecarga(facturasAsync),
        // Lista
        Expanded(
          child: facturasAsync.when(
            loading: () => const EsqueletoLista(altoFila: 56),
            error: (err, _) => _errorFacturas(err),
            data: (facturas) {
              final facturasFiltradas = _filtrar(facturas);

              if (facturasFiltradas.isEmpty) {
                return _vacioFacturas(hayFacturas: facturas.isNotEmpty);
              }

              return _tablaFacturas(facturasFiltradas, _variaciones(facturas));
            },
          ),
        ),
      ],
    );
  }

  /// Tabla de escritorio: cabecera fija + `ListView.builder` con alto de fila
  /// constante. Es una fila por período (unas doce al año), pero con los años
  /// crece; `itemExtent` solo arma las filas visibles y mantiene el ritmo.
  /// Período y total en columnas propias para que se lean de un vistazo y los
  /// montos queden alineados a la derecha.
  Widget _tablaFacturas(
    List<FacturaTigoEntity> facturas,
    Map<String, double> variaciones,
  ) {
    final cs = Theme.of(context).colorScheme;
    final cabecera = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: Peso.titulo,
    );

    Widget fila({
      required Widget periodo,
      required Widget estado,
      required Widget total,
      required Widget variacion,
      Widget? fin,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.l),
      child: Row(
        children: [
          Expanded(flex: 2, child: periodo),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerLeft, child: estado),
          ),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: total),
          ),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: variacion),
          ),
          SizedBox(width: 40, child: fin),
        ],
      ),
    );

    // Material y no Container: las filas son InkWell y su onda se pinta en el
    // Material más cercano; con un Container de color quedaría tapada.
    return Material(
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Cabecera con el mismo fondo que las demás tablas del módulo.
          Container(
            height: 40,
            color: cs.surfaceContainerHigh,
            child: fila(
              periodo: Text('Período', style: cabecera),
              estado: Text('Estado', style: cabecera),
              total: Text('Total cobrado', style: cabecera),
              variacion: Tooltip(
                message: 'Diferencia con el total del período anterior',
                child: Text('Vs. mes anterior', style: cabecera),
              ),
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Expanded(
            child: ListView.builder(
              itemCount: facturas.length,
              itemExtent: 52,
              itemBuilder: (context, i) {
                final f = facturas[i];
                final ejecutado = f.estado?.toUpperCase() == 'EJECUTADO';
                return InkWell(
                  onTap: () => _navegarADetalle(context, f.periodoCobrado),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: cs.outlineVariant),
                      ),
                    ),
                    child: fila(
                      periodo: Text(
                        f.periodoCobrado,
                        style: context.numero(fuerte: true),
                      ),
                      estado: Etiqueta(
                        texto: _textoEstado(f.estado),
                        tono:
                            ejecutado
                                ? TonoEtiqueta.exito
                                : TonoEtiqueta.neutro,
                      ),
                      total: Text(
                        FormatoMoneda.bs(f.totalCobradoXCuenta),
                        style: context.numero(fuerte: true),
                      ),
                      variacion: _variacion(variaciones[f.periodoCobrado]),
                      fin: Icon(
                        Icons.chevron_right,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _mostrarDialogoSubirFactura(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final mensaje = await showDialog<String>(
      context: context,
      // Tocar fuera no puede cancelar una subida en curso.
      barrierDismissible: false,
      builder: (_) => const _DialogoSubirFactura(),
    );
    if (!context.mounted || mensaje == null) return;
    avisar(context, mensaje);
  }

  void _navegarADetalle(BuildContext context, String periodoCobrado) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResumenDetalladoScreen(periodoCobrado: periodoCobrado),
      ),
    );
  }
}

/// Elegir el Excel de la factura y subirlo.
///
/// Es un widget con estado propio (y no un `StatefulBuilder`) para que el
/// error de la subida se quede DENTRO del diálogo, junto al archivo que lo
/// provocó: un toast detrás del velo del diálogo no lo lee nadie. Devuelve el
/// mensaje del SP si se cargó, `null` si se canceló.
///
/// Si el backend no reconoce las columnas (Tigo cambió el formato), el mismo
/// diálogo pasa a "elegir columnas": el usuario indica cada dato, pulsa
/// Verificar (el SP valida sin guardar y dice qué se cargaría) y recién ahí
/// puede cargar. Con "Recordar" el formato queda guardado y la próxima factura
/// igual entra sola.
class _DialogoSubirFactura extends ConsumerStatefulWidget {
  const _DialogoSubirFactura();

  @override
  ConsumerState<_DialogoSubirFactura> createState() =>
      _DialogoSubirFacturaState();
}

class _DialogoSubirFacturaState extends ConsumerState<_DialogoSubirFactura> {
  static const _extensiones = ['xlsx', 'xls', 'xlsm'];

  Uint8List? _bytes;
  String? _nombre;

  /// Subida o verificación en curso.
  bool _subiendo = false;
  Object? _error;

  // ── Elegir columnas a mano ────────────────────────────────────────────
  /// Hojas del último archivo enviado (vacío si no hay nada que mapear).
  List<HojaExcelTigoEntity> _analisis = const [];
  bool _eligiendoColumnas = false;
  HojaExcelTigoEntity? _hoja;
  Map<String, int> _columnas = {};

  /// Se piden las columnas porque el backend no reconoció el formato (y no
  /// porque el usuario quiso revisarlas tras otro error).
  bool _vinoPorFormato = false;

  /// Lo que dijo el SP al verificar las columnas actuales; null = sin verificar.
  String? _verificado;
  bool _recordar = true;

  Future<void> _elegirArchivo() async {
    setState(() => _error = null);
    try {
      // `withData`: en la web no hay ruta, solo bytes. Sirve igual en
      // Android, iOS y escritorio.
      final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _extensiones,
        withData: true,
      );
      if (!mounted || r == null || r.files.isEmpty) return;
      final archivo = r.files.single;
      final extension = (archivo.extension ?? '').toLowerCase();
      if (!_extensiones.contains(extension) || archivo.bytes == null) {
        setState(() {
          _bytes = null;
          _nombre = null;
          _error =
              '"${archivo.name}" no es un Excel. Elige un archivo .xlsx, .xls o .xlsm.';
        });
        return;
      }
      setState(() {
        _bytes = archivo.bytes;
        _nombre = archivo.name;
        // Archivo nuevo: lo de las columnas era del anterior.
        _analisis = const [];
        _eligiendoColumnas = false;
        _hoja = null;
        _columnas = {};
        _verificado = null;
        _vinoPorFormato = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  /// Con las columnas que reconoce el backend solo. [verificar]: el SP valida
  /// y dice qué se cargaría (período, cuentas, total, líneas con varios
  /// cobros) sin guardar; recién después el usuario carga.
  Future<void> _subir({required bool verificar}) async {
    final bytes = _bytes;
    final nombre = _nombre;
    if (bytes == null || nombre == null) return;

    setState(() {
      _subiendo = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(consumoTigoRepositoryProvider)
          .cargarFacturaExcel(bytes, nombre, verificar: verificar);
      if (!mounted) return;
      if (r.ok && !verificar) return _terminar(r.mensaje, nombre);
      if (r.ok) {
        setState(() {
          _subiendo = false;
          _verificado = r.mensaje;
        });
        return;
      }
      setState(() {
        _subiendo = false;
        _verificado = null;
        if (r.formatoNoReconocido && r.analisis.isNotEmpty) {
          _entrarAColumnas(r.analisis, porFormato: true);
        } else {
          _error =
              r.mensaje.isEmpty ? 'No se pudo cargar la factura.' : r.mensaje;
          _analisis = r.analisis;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _subiendo = false;
        _error = e;
      });
    }
  }

  /// Con las columnas elegidas: [verificar] = solo validar, sin guardar.
  Future<void> _subirConColumnas({required bool verificar}) async {
    final bytes = _bytes;
    final nombre = _nombre;
    final hoja = _hoja;
    if (bytes == null || nombre == null || hoja == null) return;

    setState(() {
      _subiendo = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(consumoTigoRepositoryProvider)
          .cargarFacturaExcel(
            bytes,
            nombre,
            mapeo: MapeoExcelTigoEntity(
              hoja: hoja.nombre,
              filaEncabezado: hoja.filaEncabezado,
              columnas: Map.of(_columnas),
            ),
            verificar: verificar,
            recordarFormato: !verificar && _recordar,
          );
      if (!mounted) return;
      if (r.ok && !verificar) return _terminar(r.mensaje, nombre);
      setState(() {
        _subiendo = false;
        if (r.ok) {
          _verificado = r.mensaje;
        } else {
          _verificado = null;
          _error =
              r.mensaje.isEmpty ? 'No se pudo cargar la factura.' : r.mensaje;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _subiendo = false;
        _error = e;
      });
    }
  }

  void _terminar(String mensaje, String nombre) {
    ref.invalidate(facturasTigoProvider);
    // El SP dice qué se cargó ("Factura 2026-10 cargada: 109 cuentas por
    // Bs 10,444.02…"); es lo que el usuario compara con la factura de Tigo.
    cerrarRuta(
      context,
      mensaje.trim().isNotEmpty ? mensaje : 'Factura cargada: $nombre',
    );
  }

  /// Llamar dentro de setState.
  void _entrarAColumnas(
    List<HojaExcelTigoEntity> hojas, {
    bool porFormato = false,
  }) {
    _analisis = hojas;
    _eligiendoColumnas = true;
    _hoja = hojas.first; // el backend pone primero la más probable
    _columnas = Map.of(hojas.first.propuesta);
    _verificado = null;
    _error = null;
    _vinoPorFormato = porFormato;
  }

  void _cambiarHoja(HojaExcelTigoEntity h) => setState(() {
    _hoja = h;
    _columnas = Map.of(h.propuesta);
    _verificado = null;
    _error = null;
  });

  void _cambiarColumna(String clave, int? indice) => setState(() {
    if (indice == null) {
      _columnas.remove(clave);
    } else {
      _columnas[clave] = indice;
    }
    // Otras columnas, otro resultado: hay que volver a verificar.
    _verificado = null;
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final columnas = _eligiendoColumnas && _hoja != null;
    return PopScope(
      // Mientras sube no se puede cerrar: el resultado tiene que llegar a
      // alguien, y cerrar no cancela la subida en el servidor.
      canPop: !_subiendo,
      child: AlertDialog(
        title: Text(columnas ? '¿Dónde está cada dato?' : 'Subir factura Tigo'),
        content: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: columnas ? 560 : 480),
          // Con columnas se fija el ancho (hasta 560 o lo que deje la
          // pantalla): AlertDialog mide el contenido por su ancho intrínseco
          // y los combos quedarían del ancho de su texto.
          child: SizedBox(
            width: columnas ? double.maxFinite : null,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    columnas ? _contenidoColumnas(cs) : _contenidoArchivo(cs),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _subiendo ? null : () => cerrarRuta(context),
            child: const Text('Cancelar'),
          ),
          if (!columnas && _verificado == null)
            BotonAccion(
              etiqueta: 'Revisar factura',
              etiquetaOcupado: 'Revisando...',
              icono: Icons.fact_check_outlined,
              ocupado: _subiendo,
              onPressed: _bytes == null ? null : () => _subir(verificar: true),
            )
          else if (!columnas)
            BotonAccion(
              etiqueta: 'Cargar factura',
              etiquetaOcupado: 'Cargando...',
              icono: Icons.cloud_upload_outlined,
              ocupado: _subiendo,
              onPressed: () => _subir(verificar: false),
            )
          else if (_verificado == null)
            BotonAccion(
              etiqueta: 'Revisar factura',
              etiquetaOcupado: 'Revisando...',
              icono: Icons.fact_check_outlined,
              ocupado: _subiendo,
              onPressed:
                  PanelColumnasExcelTigo.completo(_columnas)
                      ? () => _subirConColumnas(verificar: true)
                      : null,
            )
          else
            BotonAccion(
              etiqueta: 'Cargar factura',
              etiquetaOcupado: 'Cargando...',
              icono: Icons.cloud_upload_outlined,
              ocupado: _subiendo,
              onPressed: () => _subirConColumnas(verificar: false),
            ),
        ],
      ),
    );
  }

  List<Widget> _contenidoArchivo(ColorScheme cs) => [
    Text(
      'Elige el Excel de deuda que envía Tigo, con el detalle por cuenta.',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
    ),
    const SizedBox(height: Esp.l),
    OutlinedButton.icon(
      icon: const Icon(Icons.folder_open),
      label: Text(_nombre == null ? 'Elegir archivo' : 'Cambiar archivo'),
      onPressed: _subiendo ? null : _elegirArchivo,
    ),
    if (_nombre != null) ...[
      const SizedBox(height: Esp.m),
      _archivoElegido(cs),
    ],
    // Lo que se cargaría (todavía no se guardó nada).
    if (_verificado != null) ...[
      const SizedBox(height: Esp.m),
      NotaDelDato(texto: _verificado!, tono: TonoNota.exito),
    ],
    if (_error != null) ...[
      const SizedBox(height: Esp.m),
      MensajeError(error: _error, compacto: true),
      // El archivo se abrió pero algo no cuadró: puede que se hayan leído
      // mal las columnas. Se ofrece elegirlas a mano.
      if (_analisis.isNotEmpty && !_subiendo)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.view_column_outlined),
            label: const Text('Elegir las columnas a mano'),
            onPressed: () => setState(() => _entrarAColumnas(_analisis)),
          ),
        ),
    ],
  ];

  List<Widget> _contenidoColumnas(ColorScheme cs) => [
    _archivoElegido(cs),
    const SizedBox(height: Esp.m),
    // Lenguaje simple: qué pasó y qué tiene que hacer. El detalle técnico
    // (qué columnas no se reconocieron) ya se ve en el panel: los datos
    // sin elegir.
    Text(
      _vinoPorFormato
          ? 'Este archivo tiene un formato distinto al de siempre (Tigo a veces lo cambia). '
              'Dinos en qué columna está cada dato: debajo de cada uno verás '
              'los valores del archivo para confirmar que elegiste bien.'
          : 'Revisa en qué columna está cada dato: debajo de cada uno verás '
              'los valores del archivo para confirmar que elegiste bien.',
      style: context.apagado(),
    ),
    const SizedBox(height: Esp.xl),
    PanelColumnasExcelTigo(
      hojas: _analisis,
      hoja: _hoja!,
      columnas: _columnas,
      habilitado: !_subiendo,
      onHoja: _cambiarHoja,
      onColumna: _cambiarColumna,
    ),
    CheckboxListTile(
      value: _recordar,
      onChanged:
          _subiendo ? null : (v) => setState(() => _recordar = v ?? true),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: const Text('Recordar estas columnas'),
      subtitle: Text(
        'La próxima factura con este formato se leerá sola.',
        style: context.apagado(),
      ),
    ),
    const SizedBox(height: Esp.s),
    // Qué sigue: el botón de abajo cambia según el paso.
    if (_verificado != null)
      NotaDelDato(texto: _verificado!, tono: TonoNota.exito)
    else if (_error != null)
      MensajeError(error: _error, compacto: true)
    else if (!PanelColumnasExcelTigo.completo(_columnas))
      NotaDelDato(
        texto:
            'Elige las columnas de los datos necesarios para poder revisar la factura.',
        tono: TonoNota.info,
      )
    else
      const NotaDelDato(
        texto:
            'Pulsa "Revisar factura": te mostramos qué se cargaría, sin guardar nada todavía.',
        tono: TonoNota.info,
      ),
  ];

  Widget _archivoElegido(ColorScheme cs) => Row(
    children: [
      Icon(Icons.description_outlined, color: cs.primary),
      const SizedBox(width: Esp.s),
      Expanded(
        child: Text(
          _nombre ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: Peso.titulo),
        ),
      ),
    ],
  );
}
