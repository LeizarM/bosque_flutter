import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/descargar_reportes_jasper.dart';
import 'package:bosque_flutter/domain/entities/chip_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_renovacion_chip_tigo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/form_chip_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reposiciones de chip Tigo (líneas perdidas, robadas, dañadas...).
///
/// Colores: todos del tema. El AppBar, el fondo y los botones salen del
/// `ColorScheme`, así se ve bien con las nueve semillas y en oscuro.
class ChipTigoScreen extends ConsumerStatefulWidget {
  const ChipTigoScreen({super.key});

  @override
  ConsumerState<ChipTigoScreen> createState() => _ChipTigoScreenState();
}

class _ChipTigoScreenState extends ConsumerState<ChipTigoScreen> {
  final TextEditingController _buscadorController = TextEditingController();

  @override
  void dispose() {
    _buscadorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chipTigoProvider);
    final notifier = ref.read(chipTigoProvider.notifier);
    // Alta, edición y baja de reposiciones (tb_vistaBtn, vista 146). Entrar a
    // la pantalla ya pide btnVistaChipsTigo; esto es para escribir.
    final puedeEditar = tienePermisoDeBoton(ref, 'btnAbmChipTigo');

    // mostrarAviso y no SnackBar: el error de guardar llega con el formulario
    // abierto, y un SnackBar queda detrás del diálogo. Se limpian al mostrarse
    // para que el mismo mensaje dos veces seguidas también se vea.
    ref.listen<ChipTigoState>(chipTigoProvider, (_, next) {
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
    });

    final hayFilas = !state.cargando && state.chipsPerdidos.isNotEmpty;

    // Ancho del cajón: en escritorio el FAB tapaba las acciones de la última
    // fila, así que "Nueva reposición" va en la barra; en el teléfono, FAB.
    return LayoutBuilder(
      builder: (context, cajon) {
        final esChico = Aire.de(cajon.maxWidth).esChico;
        return _pantalla(state, notifier, puedeEditar, hayFilas, esChico);
      },
    );
  }

  Widget _pantalla(
    ChipTigoState state,
    ChipTigoNotifier notifier,
    bool puedeEditar,
    bool hayFilas,
    bool esChico,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reposiciones de chip Tigo'),
        actions: [
          IconButton(
            tooltip: 'Reporte de líneas perdidas (PDF)',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed:
                state.periodoFiltro == null
                    ? null
                    : () => mostrarReportePdf(
                      context: context,
                      filename: 'RptPerdida_${state.periodoFiltro}.pdf',
                      downloadFunction:
                          () => ref.read(
                            rptPerdidaLineasProvider(
                              state.periodoFiltro!,
                            ).future,
                          ),
                    ),
          ),
        ],
      ),
      floatingActionButton:
          puedeEditar && esChico
              ? FloatingActionButton.extended(
                tooltip: 'Nueva reposición de chip',
                onPressed: () => _abrirFormulario(context),
                icon: const Icon(Icons.add),
                label: const Text('Nueva reposición'),
              )
              : null,
      body: TablaTigo<ChipTigoEntity>(
        items: state.chipsPerdidos,
        cargando: state.cargando,
        error: state.errorCarga,
        onReintentar: notifier.cargarChipsPerdidos,
        vacio: _vacio(state, puedeEditar),
        buscador: _buscadorController,
        pistaBusqueda: 'Buscar por empleado o teléfono',
        onBuscar: notifier.setSearch, // el SP filtra
        filtros: [
          SizedBox(
            width: 180,
            child: DropdownButtonFormField<String>(
              value:
                  state.periodos.contains(state.periodoFiltro)
                      ? state.periodoFiltro
                      : null,
              isDense: true,
              decoration: InputDecoration(
                labelText: 'Período',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Esquina.chica),
                ),
              ),
              // 'TODOS' o '2026-03' tal cual vienen del SP.
              items: [
                for (final p in state.periodos)
                  DropdownMenuItem(value: p, child: Text(p)),
              ],
              onChanged: (val) {
                if (val != null) notifier.setPeriodo(val);
              },
            ),
          ),
          if (puedeEditar && !esChico)
            FilledButton.icon(
              onPressed: () => _abrirFormulario(context),
              icon: const Icon(Icons.add),
              label: const Text('Nueva reposición'),
            ),
        ],
        pagina: hayFilas ? state.pagina : null,
        totalPaginas:
            hayFilas ? (state.chipsPerdidos.first.totalPaginas ?? 1) : null,
        primeraFila: hayFilas ? state.chipsPerdidos.first.fila : null,
        ultimaFila: hayFilas ? state.chipsPerdidos.last.fila : null,
        onPagina: notifier.setPagina,
        tamanoPagina: state.tamanoPagina,
        onTamanoPagina: notifier.setTamanoPagina,
        columnas: [
          ColumnaTigo(
            etiqueta: '#',
            ancho: 48,
            alineacion: Alignment.centerRight,
            celda: (e) => numeroDeFila(context, e.fila ?? 0),
          ),
          ColumnaTigo(
            etiqueta: 'Empleado',
            flex: 3,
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
            etiqueta: 'Código',
            flex: 2,
            // El código del chip (ICCID) es referencia larga: apagado y en
            // cifras tabulares para que no compita con el empleado.
            celda:
                (e) => Text(
                  e.codigo?.isNotEmpty == true ? e.codigo! : '—',
                  style: context.numero(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
          ),
          ColumnaTigo(
            etiqueta: 'Motivo',
            flex: 2,
            // Como etiqueta: es una categoría del catálogo, se lee de un vistazo.
            celda: (e) => _motivoEtiqueta(e),
          ),
          ColumnaTigo(
            etiqueta: 'Solicitud',
            flex: 2,
            celda:
                (e) => Text(
                  FechaUtils.formatDate(e.fechaSolicitud),
                  style: context.numero(),
                ),
          ),
          if (puedeEditar)
            ColumnaTigo(
              etiqueta: '',
              ancho: 104,
              alineacion: Alignment.centerRight,
              celda: (e) => _acciones(e, state.guardando),
            ),
        ],
        tarjeta: (e) => _tarjeta(e, state.guardando, puedeEditar),
      ),
    );
  }

  Widget _vacio(ChipTigoState state, bool puedeEditar) {
    if (state.search?.isNotEmpty ?? false) {
      return const MensajeVacio(
        icono: Icons.search_off,
        titulo: 'Ningún chip coincide con la búsqueda',
        detalle: 'Prueba con otro nombre o teléfono, o borra la búsqueda.',
      );
    }
    final todos = state.periodoFiltro == null || state.periodoFiltro == 'TODOS';
    return MensajeVacio(
      icono: Icons.sim_card_outlined,
      titulo: 'No hay reposiciones de chip',
      detalle:
          todos
              ? (puedeEditar
                  ? 'Registra una con "Nueva reposición".'
                  : 'Todavía no se registró ninguna.')
              : 'No se registraron reposiciones en ${state.periodoFiltro}. Prueba con otro período.',
    );
  }

  /// El SP manda el código ('PERD'); se muestra el nombre del catálogo.
  Widget _motivo(ChipTigoEntity e) =>
      DisplayValue<TipoRenovacionChipTigoEntity>(
        code: e.descripcion,
        provider: obtenerTipoRenovacionChip,
        getCode: (t) => t.codTipos,
        getDescription: (t) => t.nombre,
        fallback: e.descripcion,
      );

  /// El motivo con la capitalización de una oración ("Perdida equipo") dentro
  /// de una etiqueta neutra. El catálogo se resuelve igual que en [_motivo].
  Widget _motivoEtiqueta(ChipTigoEntity e) {
    final catalogo = ref.watch(obtenerTipoRenovacionChip).valueOrNull;
    final nombre =
        catalogo
            ?.where((t) => t.codTipos == e.descripcion)
            .map((t) => t.nombre)
            .firstOrNull ??
        e.descripcion;
    final t = nombre.trim().toLowerCase();
    if (t.isEmpty) return Text('—', style: context.apagado());
    return Etiqueta(texto: t[0].toUpperCase() + t.substring(1));
  }

  Widget _acciones(ChipTigoEntity e, bool guardando) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Editar reposición',
        icon: const Icon(Icons.edit_outlined, size: 20),
        onPressed: () => _abrirFormulario(context, entity: e),
      ),
      IconButton(
        tooltip: 'Eliminar reposición',
        icon: Icon(
          Icons.delete_outline,
          size: 20,
          color: guardando ? null : Theme.of(context).colorScheme.error,
        ),
        onPressed: guardando ? null : () => _confirmarEliminacion(e),
      ),
    ],
  );

  Widget _tarjeta(ChipTigoEntity e, bool guardando, bool puedeEditar) {
    return TarjetaTigo(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.nombreCompleto.trim(), style: context.tituloSeccion()),
                const SizedBox(height: Esp.xs),
                Text(e.telefono, style: context.numero()),
                const SizedBox(height: Esp.xs),
                DefaultTextStyle.merge(
                  style: context.apagado(),
                  child: _motivo(e),
                ),
                const SizedBox(height: Esp.xs),
                Text(
                  [
                    FechaUtils.formatDate(e.fechaSolicitud),
                    if (e.codigo?.isNotEmpty == true) 'Código ${e.codigo}',
                  ].join(' · '),
                  style: context.apagado(),
                ),
              ],
            ),
          ),
          if (puedeEditar) _acciones(e, guardando),
        ],
      ),
    );
  }

  void _abrirFormulario(BuildContext context, {ChipTigoEntity? entity}) {
    showDialog(
      context: context,
      builder: (context) => FormChipTigo(entity: entity),
    );
  }

  Future<void> _confirmarEliminacion(ChipTigoEntity entity) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar reposición de chip',
      detalle:
          'Se borra la reposición de la línea ${entity.telefono} '
          '(${entity.nombreCompleto.trim()}) del '
          '${FechaUtils.formatDate(entity.fechaSolicitud)}. '
          'No se puede deshacer.',
      textoConfirmar: 'Eliminar reposición',
      destructiva: true,
    );
    if (!ok || !mounted) return;
    await ref.read(chipTigoProvider.notifier).eliminarChip(entity);
  }
}
