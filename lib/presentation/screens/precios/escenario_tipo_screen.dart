import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/armado_propuesta_provider.dart';
import 'package:bosque_flutter/core/state/escenario_tipo_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/propuesta_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/core/utils/pdf_escenario_tipo.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/dialogo_articulos_gramaje.dart';
import 'package:bosque_flutter/presentation/screens/precios/armado_propuesta_screen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_afectados.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_articulos.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_cabecera.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_gramajes.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_resultado.dart';

/// Escenario de tipos, para Ventas: ve los gramajes de los grupos que se
/// separan por tipo (hoy Couche y Papel Bond Blanco), prueba pasarlos a otro
/// tipo EN UN ESCENARIO PROPIO y ve al instante el costo promedio por tipo real
/// contra escenario y el reporte de articulos. No cambia nada real: los
/// cambios viven en tpr_escenarioTipo. Los costos salen de la foto de SAP que
/// se refresca con el boton de arriba.
///
/// Un solo scroll: cabecera, gramajes, costo promedio y reporte. Cada bloque
/// decide su disposicion (tabla o tarjetas) por el ancho del cajon.
class EscenarioTipoScreen extends ConsumerWidget {
  const EscenarioTipoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(escenarioAccionesProvider);

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, cajon) {
          final aire = Aire.de(cajon.maxWidth);
          final margen = aire.esChico ? Esp.m : Esp.xl;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Encabezado(aire: aire, margen: margen),
              // Dos pixeles siempre reservados: si la barra apareciera y
              // desapareciera, la pagina saltaria en cada cambio.
              if (estado.ocupado)
                const LinearProgressIndicator(minHeight: 2)
              else
                const SizedBox(height: 2),
              if (estado.error != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(margen, 0, margen, Esp.s),
                  child: NotaDelDato(
                    tono: TonoNota.error,
                    texto: estado.error!,
                    accion: IconButton(
                      tooltip: 'Descartar el aviso',
                      visualDensity: VisualDensity.compact,
                      onPressed:
                          () =>
                              ref
                                  .read(escenarioAccionesProvider.notifier)
                                  .descartarError(),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(margen, Esp.s, margen, Esp.xxl),
                  child: _Cuerpo(aire: aire),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Encabezado extends ConsumerWidget {
  const _Encabezado({required this.aire, required this.margen});

  final Aire aire;
  final double margen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(margen, Esp.l, margen, Esp.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Escenario de tipos',
                  style: tt.titleLarge?.copyWith(
                    fontWeight: Peso.dato,
                    letterSpacing: -0.4,
                  ),
                ),
                // En un telefono la bajada cuesta un tercio del alto util.
                if (!aire.esChico)
                  Text(
                    'Pruebe pasar un gramaje a otro tipo y vea el costo '
                    'promedio por tipo. No cambia nada real.',
                    style: context.apagado(),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () {
              ref.invalidate(escenariosTipoProvider);
              ref.invalidate(corteCostosProvider);
              ref.invalidate(escenarioGramajesProvider);
              ref.invalidate(escenarioResultadoProvider);
              ref.invalidate(escenarioArticulosProvider);
              ref.invalidate(tiposProductoProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}

class _Cuerpo extends ConsumerWidget {
  const _Cuerpo({required this.aire});

  final Aire aire;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(escenarioNombreProvider);
    final nuevos = ref.watch(escenariosNuevosProvider);
    final escenarios = ref.watch(escenariosTipoProvider);
    final corte = ref.watch(corteCostosProvider);
    final estado = ref.watch(escenarioAccionesProvider);
    final tipos = ref.watch(tiposProductoProvider).valueOrNull ?? const [];
    final colores = ColoresDeTipo(context.cs, tipos);
    final acciones = ref.read(escenarioAccionesProvider.notifier);
    final gramajes = ref.watch(escenarioGramajesProvider);
    final resultado = ref.watch(escenarioResultadoProvider);
    final articulos = ref.watch(escenarioArticulosProvider);
    final cruce = ref.watch(cruceEscenarioProvider);
    final cambiosDelCruce = agruparCruce(cruce.valueOrNull ?? const []).length;
    final botonArmar = _BotonArmar(
      esChico: aire.esChico,
      onPressed:
          nombre.isNotEmpty && cambiosDelCruce > 0 && !estado.ocupado
              ? () => _armar(context, ref, nombre)
              : null,
    );

    final habilitado = nombre.isNotEmpty && !estado.ocupado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EscenarioCabecera(
          aire: aire,
          escenarios: escenarios.valueOrNull,
          nuevos: nuevos,
          nombre: nombre,
          corte: (
            cargando: corte.isLoading && !corte.hasValue,
            error: corte.hasError ? corte.error : null,
            corte: corte.valueOrNull,
          ),
          ocupado: estado.ocupado,
          actualizandoCostos: estado.actualizandoCostos,
          onElegir: (n) => ref.read(escenarioNombreProvider.notifier).state = n,
          onNuevo: () => _nuevo(context, ref),
          onBorrar: () => _borrar(context, ref),
          onActualizarCostos: () => _actualizarCostos(context, ref),
          onReintentarCorte: () => ref.invalidate(corteCostosProvider),
        ),
        const SizedBox(height: Esp.l),
        BloqueEscenario(
          icono: Icons.layers_outlined,
          titulo: 'Gramajes',
          descripcion:
              'El tipo real de cada gramaje y el que prueba en este '
              'escenario. Cambiarlo aquí no toca nada real.',
          aire: aire,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (nombre.isEmpty)
                const NotaDelDato(
                  tono: TonoNota.info,
                  texto:
                      'Está viendo lo real, sin cambios. Cree un escenario '
                      'nuevo o elija uno para probar otro tipo en un gramaje.',
                ),
              if (nombre.isEmpty) const SizedBox(height: Esp.m),
              _Estado<EscenarioGramajeEntity>(
                async: gramajes,
                altoCarga: 240,
                onReintentar: () => ref.invalidate(escenarioGramajesProvider),
                vacio: const MensajeVacio(
                  icono: Icons.layers_outlined,
                  titulo: 'Ningún grupo se separa por tipo',
                  detalle:
                      'Mientras un grupo no tenga gramajes con tipo propio, '
                      'sus artículos toman el tipo de la familia.',
                ),
                dibujar:
                    (filas) => PanelEscenarioGramajes(
                      filas: filas,
                      tipos: ordenadosPor<TipoProductoEntity>(
                        tipos,
                        (t) => t.nombreLegible,
                      ),
                      colores: colores,
                      habilitado: habilitado,
                      onCambiar:
                          (f, idTipo) => acciones.poner(
                            idGrpFamiliaSap: f.idGrpFamiliaSap,
                            gramaje: f.gramaje,
                            idTipo: idTipo,
                          ),
                      onVolver:
                          (f) => acciones.volver(
                            idGrpFamiliaSap: f.idGrpFamiliaSap,
                            gramaje: f.gramaje,
                          ),
                      onVerArticulos:
                          (f) => mostrarArticulosGramaje(
                            context,
                            fila: f,
                            nombre: nombre,
                            colores: colores,
                          ),
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Esp.l),
        BloqueEscenario(
          icono: Icons.groups_outlined,
          titulo: 'A quién afecta',
          descripcion:
              'Por cada gramaje cambiado, las familias y los artículos que '
              'toca y cuántas propuestas abiertas ya incluyen cada familia.',
          aire: aire,
          // En escritorio el boton va en la cabecera del bloque; en telefono,
          // arriba del contenido y con el texto corto.
          accion: aire.esChico ? null : botonArmar,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (aire.esChico) ...[
                Align(alignment: Alignment.centerLeft, child: botonArmar),
                const SizedBox(height: Esp.m),
              ],
              nombre.isEmpty
                  ? const NotaDelDato(
                    tono: TonoNota.info,
                    texto:
                        'Elija o cree un escenario y cambie el tipo de algún '
                        'gramaje para ver a quién afecta.',
                  )
                  : _Estado<CruceEscenarioEntity>(
                    async: cruce,
                    altoCarga: 200,
                    onReintentar: () => ref.invalidate(cruceEscenarioProvider),
                    vacio: const MensajeVacio(
                      icono: Icons.groups_outlined,
                      titulo: 'Este escenario no cambia ningún gramaje',
                      detalle:
                          'Cambie el tipo de un gramaje en el bloque de arriba '
                          'y aquí verá las familias y los artículos que toca.',
                    ),
                    dibujar: (filas) => PanelEscenarioAfectados(filas: filas),
                  ),
            ],
          ),
        ),
        const SizedBox(height: Esp.l),
        BloqueEscenario(
          icono: Icons.balance_outlined,
          titulo: 'Costo promedio por tipo',
          descripcion:
              'Por grupo y tipo, el costo por tonelada real contra el del '
              'escenario. Se actualiza solo al cambiar un gramaje.',
          aire: aire,
          child: _Estado<EscenarioResultadoEntity>(
            async: resultado,
            altoCarga: 240,
            onReintentar: () => ref.invalidate(escenarioResultadoProvider),
            vacio: const MensajeVacio(
              icono: Icons.balance_outlined,
              titulo: 'Todavía no hay costos para comparar',
              detalle:
                  'Actualice los costos de SAP para ver el costo promedio de '
                  'cada tipo.',
            ),
            dibujar:
                (filas) =>
                    PanelEscenarioResultado(filas: filas, colores: colores),
          ),
        ),
        const SizedBox(height: Esp.l),
        BloqueEscenario(
          icono: Icons.table_rows_outlined,
          titulo: 'Reporte de artículos',
          descripcion:
              'Precios por tonelada de todos los artículos, con el tipo y el '
              'costo promedio reales y los del escenario.',
          aire: aire,
          accion: _BotonPdf(
            esChico: aire.esChico,
            onPressed:
                articulos.hasValue ? () => _exportarPdf(context, ref) : null,
          ),
          child: _Estado<EscenarioArticuloEntity>(
            async: articulos,
            altoCarga: 320,
            onReintentar: () => ref.invalidate(escenarioArticulosProvider),
            vacio: const MensajeVacio(
              icono: Icons.inventory_2_outlined,
              titulo: 'No hay artículos para mostrar',
              detalle:
                  'El reporte sale de la foto de costos de SAP. Actualícela '
                  'con el botón de arriba.',
            ),
            dibujar:
                (filas) => PanelEscenarioArticulos(
                  articulos: filas,
                  colores: colores,
                  aire: aire,
                ),
          ),
        ),
      ],
    );
  }

  /// Arma el PDF con lo que se ve en pantalla (grupo y buscador) y solo los
  /// articulos con disponible. Sin filas avisa en vez de entregar un PDF vacio.
  Future<void> _exportarPdf(BuildContext context, WidgetRef ref) async {
    final articulos = ref.read(escenarioArticulosProvider).valueOrNull;
    if (articulos == null) return;
    final datos = armarDatosPdfEscenario(
      nombre: ref.read(escenarioNombreProvider),
      articulos: articulos,
      gramajes: ref.read(escenarioGramajesProvider).valueOrNull ?? const [],
      resultado: ref.read(escenarioResultadoProvider).valueOrNull ?? const [],
      fechaCorte: ref.read(corteCostosProvider).valueOrNull?.fechaCorte,
      grupo: ref.read(escenarioFiltroGrupoProvider),
      busqueda: ref.read(escenarioFiltroBusquedaProvider),
    );
    if (datos.filas.isEmpty) {
      avisar(
        context,
        'No hay artículos con disponible para exportar con los filtros '
        'actuales. Quite el grupo o el texto buscado.',
        esError: true,
      );
      return;
    }
    try {
      await ref.read(entregaPdfEscenarioProvider)(datos);
    } catch (e) {
      if (context.mounted) {
        avisar(
          context,
          'No se pudo generar el PDF: ${textoParaUsuario(e)}',
          esError: true,
        );
      }
    }
  }

  /// Abre el armado de una propuesta NUEVA con las familias que toca el cruce ya
  /// marcadas y el escenario recordado: los cambios de tipo se incluyen cuando
  /// la propuesta se guarda por primera vez. Las filas sin familia en Bosque se
  /// ignoran.
  Future<void> _armar(
    BuildContext context,
    WidgetRef ref,
    String nombre,
  ) async {
    final cruce = ref.read(cruceEscenarioProvider).valueOrNull ?? const [];
    final familias =
        {
            for (final f in cruce)
              if (f.codigoFamilia != null) f.codigoFamilia!,
          }.toList()
          ..sort();
    final sinFamilia = cruce.where((f) => f.codigoFamilia == null).length;
    if (familias.isEmpty) {
      avisar(
        context,
        'Ninguna fila del cruce tiene familia en Bosque: no hay familias que '
        'preseleccionar.',
        esError: true,
      );
      return;
    }

    // Un armado en curso se descartaria al abrir otro: se pide confirmar.
    if (ref.exists(armadoProvider)) {
      final a = ref.read(armadoProvider);
      if (a.existe || a.hayCambiosSinGuardar) {
        final seguir = await confirmar(
          context,
          titulo: '¿Descartar la propuesta en armado?',
          detalle:
              'Hay una propuesta en armado. Armar la nueva la reemplaza y lo '
              'que no se guardó se pierde.',
          textoConfirmar: 'Descartar y armar la nueva',
          destructiva: true,
        );
        if (!seguir || !context.mounted) return;
      }
    }

    ref.read(arranqueCambiosTipoProvider.notifier).state = ArranqueCambiosTipo(
      nombre: nombre,
      cambios: agruparCruce(cruce).length,
      familias: familias,
      sinFamilia: sinFamilia,
    );
    final aviso = StringBuffer(
      familias.length == 1
          ? '1 familia preseleccionada.'
          : '${familias.length} familias preseleccionadas.',
    );
    if (sinFamilia > 0) {
      aviso.write(
        ' Se ignoran $sinFamilia '
        '${sinFamilia == 1 ? 'fila sin familia' : 'filas sin familia'} en '
        'Bosque.',
      );
    }
    avisar(context, aviso.toString());
    await abrirArmadoNuevo(context);
    // Si el asistente no llego a tomarlo, no queda para la proxima propuesta.
    if (context.mounted) {
      ref.read(arranqueCambiosTipoProvider.notifier).state = null;
    }
  }

  Future<void> _nuevo(BuildContext context, WidgetRef ref) async {
    final existentes = <String>{
      for (final e in ref.read(escenariosTipoProvider).valueOrNull ?? const [])
        e.nombre,
      ...ref.read(escenariosNuevosProvider),
    };
    final nombre = await pedirNombreEscenario(context, existentes: existentes);
    if (nombre == null) return;
    ref.read(escenariosNuevosProvider.notifier).update((l) => [...l, nombre]);
    ref.read(escenarioNombreProvider.notifier).state = nombre;
  }

  Future<void> _borrar(BuildContext context, WidgetRef ref) async {
    final nombre = ref.read(escenarioNombreProvider);
    final guardado = (ref.read(escenariosTipoProvider).valueOrNull ?? const [])
        .any((e) => e.nombre == nombre);
    final ok = await confirmar(
      context,
      titulo: '¿Borrar el escenario?',
      detalle:
          guardado
              ? 'Se borra «$nombre» con todos sus cambios de tipo. Lo real no '
                  'se toca.'
              : 'Se descarta «$nombre», que todavía no tiene cambios.',
      textoConfirmar: 'Borrar',
      destructiva: true,
    );
    if (!ok || !context.mounted) return;

    if (!guardado) {
      // Nunca llego al servidor: no hay nada que borrar alla.
      ref
          .read(escenariosNuevosProvider.notifier)
          .update(
            (l) => [
              for (final n in l)
                if (n != nombre) n,
            ],
          );
      ref.read(escenarioNombreProvider.notifier).state = '';
      return;
    }
    final hecho = await ref.read(escenarioAccionesProvider.notifier).borrar();
    if (hecho && context.mounted) avisar(context, 'Escenario borrado.');
  }

  Future<void> _actualizarCostos(BuildContext context, WidgetRef ref) async {
    final ok = await confirmar(
      context,
      titulo: 'Actualizar costos de SAP',
      detalle:
          'Se vuelve a leer el costo de todos los artículos en SAP. Tarda '
          'varios minutos. Mientras tanto puede seguir usando la pantalla; '
          'los números se actualizan al terminar.',
      textoConfirmar: 'Actualizar',
    );
    if (!ok || !context.mounted) return;
    final hecho =
        await ref.read(escenarioAccionesProvider.notifier).actualizarCostos();
    if (hecho && context.mounted) {
      avisar(context, 'Costos de SAP actualizados.');
    }
  }
}

/// Cargando, error con reintento, vacio o el contenido de una lectura.
///
/// Con datos ya en pantalla, una recarga deja el contenido quieto (la barra
/// de arriba cuenta la espera): el esqueleto es solo para la primera carga.
class _Estado<T> extends StatelessWidget {
  const _Estado({
    required this.async,
    required this.altoCarga,
    required this.onReintentar,
    required this.vacio,
    required this.dibujar,
  });

  final AsyncValue<List<T>> async;
  final double altoCarga;
  final VoidCallback onReintentar;
  final Widget vacio;
  final Widget Function(List<T> filas) dibujar;

  @override
  Widget build(BuildContext context) => async.when(
    skipLoadingOnReload: false,
    loading:
        () =>
            SizedBox(height: altoCarga, child: const EsqueletoLista(filas: 3)),
    error:
        (e, _) => MensajeError(
          // Compacto: va dentro de un bloque que ya scrollea.
          compacto: true,
          error: e,
          onReintentar: onReintentar,
        ),
    data:
        (filas) =>
            filas.isEmpty
                ? SizedBox(height: 200, child: vacio)
                : dibujar(filas),
  );
}

/// «Armar propuesta nueva con estos cambios»: texto completo en la cabecera del
/// bloque (escritorio) y corto arriba del contenido (telefono).
class _BotonArmar extends StatelessWidget {
  const _BotonArmar({required this.esChico, required this.onPressed});

  final bool esChico;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Armar propuesta nueva con estos cambios',
    child: FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: const Icon(Icons.post_add_outlined),
      label: Text(
        esChico
            ? 'Armar propuesta nueva'
            : 'Armar propuesta nueva con estos cambios',
      ),
    ),
  );
}

/// «Exportar PDF» en la cabecera del bloque del reporte: boton con texto en
/// escritorio, solo icono en el telefono.
class _BotonPdf extends StatelessWidget {
  const _BotonPdf({required this.esChico, required this.onPressed});

  final bool esChico;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      esChico
          ? IconButton.filledTonal(
            tooltip: 'Exportar PDF',
            onPressed: onPressed,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          )
          : FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Exportar PDF'),
          );
}
