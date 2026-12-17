/// Seccion "Aplicar cambios de tipo" de Parametros de precios: los cambios de
/// tipo de propuestas YA aprobadas que esperan que los apliquen.
///
/// Aplicar escribe el tipo en SAP real (las 3 empresas) y despues en Bosque. Por
/// eso:
/// * la casilla «Simular» viene marcada: no escribe nada y muestra lo que haria;
/// * aplicar de verdad pide una confirmacion que lo dice con todas las letras;
/// * el boton solo se ve con el permiso `btnTipoAplicar` (o siendo
///   administrador); el servidor lo vuelve a exigir.
///
/// Puede tardar minutos: se muestra el progreso en la propuesta que se aplica y
/// el resto de la pantalla sigue usable. Escritorio: tablas. Telefono: tarjetas.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/config_sap_provider.dart';
import 'package:bosque_flutter/core/state/propuesta_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';

/// Desde este ancho del cajon las propuestas se dibujan como tabla.
const double _anchoParaTabla = 700;

/// Las empresas de SAP donde se escribe el tipo.
const String empresasSap = 'IMPEXPAP, ESPPAPEL y PRODUCTIVA PAPEL';

/// Los cambios pendientes agrupados por propuesta, la mas antigua primero.
Map<BigInt, List<PropuestaTipoListadoEntity>> agruparPorPropuesta(
  List<PropuestaTipoListadoEntity> filas,
) {
  final grupos = <BigInt, List<PropuestaTipoListadoEntity>>{};
  for (final f in filas) {
    (grupos[f.idPropuesta] ??= []).add(f);
  }
  final ids = grupos.keys.toList()..sort();
  return {
    for (final id in ids)
      id:
          grupos[id]!..sort((a, b) {
            final g = compararNatural(a.grpFam, b.grpFam);
            return g != 0 ? g : a.gramaje.compareTo(b.gramaje);
          }),
  };
}

class SeccionAplicarTipo extends ConsumerStatefulWidget {
  const SeccionAplicarTipo({super.key, required this.aire});

  final Aire aire;

  @override
  ConsumerState<SeccionAplicarTipo> createState() => _SeccionAplicarTipoState();
}

class _SeccionAplicarTipoState extends ConsumerState<SeccionAplicarTipo> {
  /// Marcada por defecto: nada se escribe hasta que alguien la desmarque.
  bool _simular = true;

  Future<void> _aplicar(BigInt id, int cambios) async {
    final simular = _simular;
    if (!simular) {
      // El ambiente sale de la configuracion; sin dato se asume el SAP real.
      final amb = ref.read(ambienteSapProvider);
      final ok = await confirmar(
        context,
        titulo:
            amb.esProduccion
                ? 'Aplicar en SAP real'
                : 'Aplicar en SAP de PRUEBA',
        detalle:
            'Esto escribirá el tipo en ${amb.textoSap}, en las tres empresas '
            '($empresasSap), y después cambiará el tipo de los gramajes en '
            'Bosque. Se aplican ${cambios == 1 ? '1 cambio' : '$cambios cambios'} '
            'de la propuesta #$id. Puede tardar varios minutos.'
            '${amb.esProduccion ? ' No se puede deshacer desde aquí.' : ''}',
        textoConfirmar:
            amb.esProduccion
                ? 'Aplicar en SAP real'
                : 'Aplicar en SAP de PRUEBA',
        destructiva: amb.esProduccion,
      );
      if (!ok || !mounted) return;
    }
    final hecho = await ref
        .read(propuestaTipoAccionesProvider.notifier)
        .aplicar(idPropuesta: id, simular: simular);
    if (hecho && mounted) {
      avisar(
        context,
        simular
            ? 'Simulación terminada: no se escribió nada en SAP ni en Bosque.'
            : 'Cambios de tipo aplicados.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(propuestaTipoAccionesProvider);
    final ambiente = ref.watch(ambienteSapProvider);
    final pendientes = ref.watch(cambiosTipoPendientesProvider);
    // Se observa el permiso (tienePermisoDeBoton hace ref.watch): llega por red
    // despues del primer dibujo.
    final puede = tienePermisoDeBoton(ref, AppConstants.botonAplicarTipo);
    final aire = widget.aire;

    return BloqueEscenario(
      icono: Icons.published_with_changes_outlined,
      titulo: 'Aplicar cambios de tipo',
      descripcion:
          'Cambios de tipo de propuestas ya aprobadas que esperan que los '
          'apliquen. Aplicar escribe el tipo en SAP ($empresasSap) y después '
          'en Bosque.',
      aire: aire,
      accion: IconButton(
        tooltip: 'Actualizar',
        onPressed: () => ref.invalidate(cambiosTipoPendientesProvider),
        icon: const Icon(Icons.refresh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (estado.error != null) ...[
            NotaDelDato(
              tono: TonoNota.error,
              texto: estado.error!,
              accion: IconButton(
                tooltip: 'Descartar el aviso',
                visualDensity: VisualDensity.compact,
                onPressed:
                    () =>
                        ref
                            .read(propuestaTipoAccionesProvider.notifier)
                            .descartarError(),
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
            const SizedBox(height: Esp.s),
          ],
          if (!puede)
            const NotaDelDato(
              tono: TonoNota.info,
              texto:
                  'Para aplicar los cambios hace falta el permiso '
                  '«${AppConstants.botonAplicarTipo}». Puede ver qué está '
                  'pendiente, pero no aplicarlo.',
            )
          else
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _simular,
              onChanged:
                  estado.aplicando != null
                      ? null
                      : (v) => setState(() => _simular = v ?? true),
              title: const Text('Simular'),
              subtitle: Text(
                _simular
                    ? 'No escribe nada en SAP ni en Bosque: muestra lo que '
                        'haría.'
                    : 'Desmarcada: Aplicar escribe en ${ambiente.esProduccion ? 'SAP real' : 'SAP de PRUEBA'}.',
              ),
            ),
          const SizedBox(height: Esp.s),
          pendientes.when(
            loading:
                () => const SizedBox(
                  height: 160,
                  child: EsqueletoLista(filas: 2),
                ),
            error:
                (e, _) => MensajeError(
                  compacto: true,
                  error: e,
                  onReintentar:
                      () => ref.invalidate(cambiosTipoPendientesProvider),
                ),
            data: (filas) {
              if (filas.isEmpty && estado.resultados.isEmpty) {
                return const SizedBox(
                  height: 200,
                  child: MensajeVacio(
                    icono: Icons.task_alt_outlined,
                    titulo: 'No hay cambios de tipo por aplicar',
                    detalle:
                        'Aparecen aquí cuando se aprueba una propuesta que '
                        'lleva cambios de tipo incluidos.',
                  ),
                );
              }
              final grupos = agruparPorPropuesta(filas);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, e) in grupos.entries.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : Esp.m),
                      child: _GrupoPropuesta(
                        idPropuesta: e.key,
                        cambios: e.value,
                        puede: puede,
                        simular: _simular,
                        aplicando: estado.aplicando == e.key,
                        ocupado: estado.aplicando != null,
                        resultado: estado.resultados[e.key],
                        onAplicar: () => _aplicar(e.key, e.value.length),
                      ),
                    ),
                  // Lo ya aplicado sale de los pendientes: su resultado se queda a la
                  // vista para poder leerlo.
                  for (final e in estado.resultados.entries)
                    if (!grupos.containsKey(e.key))
                      Padding(
                        padding: const EdgeInsets.only(top: Esp.m),
                        child: ResultadoAplicarTipoVista(
                          titulo: 'Resultado de la propuesta #${e.key}',
                          resultado: e.value,
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GrupoPropuesta extends StatelessWidget {
  const _GrupoPropuesta({
    required this.idPropuesta,
    required this.cambios,
    required this.puede,
    required this.simular,
    required this.aplicando,
    required this.ocupado,
    required this.resultado,
    required this.onAplicar,
  });

  final BigInt idPropuesta;
  final List<PropuestaTipoListadoEntity> cambios;
  final bool puede;
  final bool simular;

  /// Esta propuesta se esta aplicando ahora.
  final bool aplicando;

  /// Alguna propuesta se esta aplicando: no se puede empezar otra.
  final bool ocupado;
  final ResultadoAplicarTipoEntity? resultado;
  final VoidCallback onAplicar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Esp.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Propuesta #$idPropuesta',
                            style: context.tituloSeccion(),
                          ),
                          Text(
                            cambios.length == 1
                                ? '1 cambio de tipo aprobado'
                                : '${cambios.length} cambios de tipo aprobados',
                            style: context.apagado(),
                          ),
                        ],
                      ),
                    ),
                    if (puede)
                      FilledButton.icon(
                        onPressed: ocupado ? null : onAplicar,
                        icon:
                            aplicando
                                ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Icon(Icons.play_arrow, size: 18),
                        label: Text(aplicando ? 'Aplicando…' : 'Aplicar'),
                      ),
                  ],
                ),
                if (aplicando)
                  Padding(
                    padding: const EdgeInsets.only(top: Esp.s),
                    child: Text(
                      simular
                          ? 'Simulando… no se escribe nada.'
                          : 'Escribiendo en SAP y en Bosque. Puede tardar '
                              'varios minutos: puede seguir usando la pantalla.',
                      style: context.apagado(),
                    ),
                  ),
                const SizedBox(height: Esp.s),
                ListaCambiosTipo(filas: cambios),
                if (resultado != null) ...[
                  const SizedBox(height: Esp.m),
                  ResultadoAplicarTipoVista(resultado: resultado!),
                ],
              ],
            ),
          ),
          if (aplicando) const LinearProgressIndicator(minHeight: 3),
        ],
      ),
    );
  }
}

/// Los cambios de tipo de una propuesta: tabla en escritorio, tarjetas en
/// telefono. La usan la seccion de aplicar y el dialogo de aprobar.
class ListaCambiosTipo extends StatelessWidget {
  const ListaCambiosTipo({super.key, required this.filas});

  final List<PropuestaTipoListadoEntity> filas;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder:
        (context, caja) =>
            caja.maxWidth >= _anchoParaTabla
                ? _TablaCambios(filas: filas)
                : _TarjetasCambios(filas: filas),
  );
}

class _TablaCambios extends StatelessWidget {
  const _TablaCambios({required this.filas});

  final List<PropuestaTipoListadoEntity> filas;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final borde = BoxDecoration(
      border: Border(
        bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
    );
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(130),
        1: FixedColumnWidth(80),
        2: FlexColumnWidth(),
        3: FixedColumnWidth(90),
        4: FixedColumnWidth(80),
        5: FlexColumnWidth(1.4),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: borde,
          children: const [
            TituloColumna('Grupo'),
            TituloColumna('Gramaje'),
            TituloColumna('Cambio de tipo'),
            TituloColumna('Artículos', derecha: true),
            TituloColumna('Familias', derecha: true),
            TituloColumna('Candado'),
          ],
        ),
        for (final c in filas)
          TableRow(
            key: ValueKey('pendiente-${c.idPropuestaTipo}'),
            decoration: borde,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: Text(c.grpFam),
              ),
              Text(
                '${c.gramajeLegible} g',
                style: context.numero(fuerte: true),
              ),
              Text(c.cambioTexto),
              CeldaNumero(fmtEnteroEsc(c.articulos)),
              CeldaNumero(fmtEnteroEsc(c.familias)),
              Padding(
                padding: const EdgeInsets.only(right: Esp.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (c.conPerdida)
                      const Etiqueta(
                        texto: 'Con pérdida',
                        tono: TonoEtiqueta.error,
                      ),
                    Text(
                      c.candadoResultado.isEmpty
                          ? 'Sin revisión'
                          : c.candadoResultado,
                      style: context.apagado(),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _TarjetasCambios extends StatelessWidget {
  const _TarjetasCambios({required this.filas});

  final List<PropuestaTipoListadoEntity> filas;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final c in filas)
          Card(
            key: ValueKey('pendiente-${c.idPropuestaTipo}'),
            elevation: 0,
            margin: const EdgeInsets.only(bottom: Esp.s),
            color: cs.surface,
            shape: contornoSuperficie(cs),
            child: Padding(
              padding: const EdgeInsets.all(Esp.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${c.grpFam} ${c.gramajeLegible} g',
                    style: tt.bodyMedium?.copyWith(fontWeight: Peso.titulo),
                  ),
                  Text(c.cambioTexto, style: tt.bodyMedium),
                  Text(
                    '${textoArticulos(c.articulos)} · '
                    '${c.familias == 1 ? '1 familia' : '${c.familias} familias'}',
                    style: context.apagado(),
                  ),
                  const SizedBox(height: Esp.xs),
                  if (c.conPerdida)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Etiqueta(
                        texto: 'Con pérdida',
                        tono: TonoEtiqueta.error,
                      ),
                    ),
                  Text(
                    c.candadoResultado.isEmpty
                        ? 'Sin revisión'
                        : c.candadoResultado,
                    style: context.apagado(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Lo que paso al aplicar (o simular): por cambio, el estado y lo escrito en
/// cada empresa.
class ResultadoAplicarTipoVista extends StatelessWidget {
  const ResultadoAplicarTipoVista({
    super.key,
    required this.resultado,
    this.titulo,
  });

  final ResultadoAplicarTipoEntity resultado;

  /// Null: «Resultado» (va dentro de la propuesta que se aplico).
  final String? titulo;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    final r = resultado;

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(Esquina.chica),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Esp.s,
            runSpacing: Esp.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(titulo ?? 'Resultado', style: context.tituloSeccion()),
              // El ambiente que uso el servidor, tambien al simular.
              if (r.ambiente.isNotEmpty)
                Etiqueta(
                  texto: 'SAP: ${r.ambiente}',
                  tono:
                      r.ambiente == 'PRODUCCION'
                          ? TonoEtiqueta.aviso
                          : TonoEtiqueta.neutro,
                ),
              Etiqueta(
                texto:
                    r.simulado
                        ? 'Simulación: no se escribió nada'
                        : r.fallidos == 0
                        ? 'Aplicado'
                        : r.aplicados == 0
                        ? 'No se aplicó'
                        : 'Aplicado en parte',
                tono:
                    r.simulado
                        ? TonoEtiqueta.aviso
                        : r.fallidos == 0
                        ? TonoEtiqueta.exito
                        : r.aplicados == 0
                        ? TonoEtiqueta.error
                        : TonoEtiqueta.aviso,
              ),
              Text(
                '${r.aplicados} ${r.aplicados == 1 ? 'aplicado' : 'aplicados'}'
                ' · ${r.fallidos} ${r.fallidos == 1 ? 'fallido' : 'fallidos'}',
                style: context.numero(fuerte: true),
              ),
            ],
          ),
          const SizedBox(height: Esp.s),
          for (final d in r.detalle)
            Padding(
              key: ValueKey('resultado-${d.idPropuestaTipo}'),
              padding: const EdgeInsets.only(bottom: Esp.s),
              child: LayoutBuilder(
                builder:
                    (context, caja) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: Esp.s,
                          runSpacing: Esp.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${d.grpFam} ${d.gramajeLegible} g',
                              style: tt.bodyMedium?.copyWith(
                                fontWeight: Peso.titulo,
                              ),
                            ),
                            if (d.estado.isNotEmpty) Etiqueta(texto: d.estado),
                          ],
                        ),
                        if (d.mensaje.isNotEmpty)
                          Text(d.mensaje, style: context.apagado()),
                        const SizedBox(height: Esp.xs),
                        Wrap(
                          spacing: Esp.m,
                          runSpacing: Esp.xs,
                          children: [
                            for (final e in d.empresas)
                              _Empresa(empresa: e, ancho: caja.maxWidth),
                          ],
                        ),
                      ],
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

/// «IMPEXPAP: 12 escritos, 3 ya estaban, 0 errores». Los errores van en el
/// color de error y con la palabra: no dependen solo del color.
class _Empresa extends StatelessWidget {
  const _Empresa({required this.empresa, required this.ancho});

  final EmpresaAplicarEntity empresa;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final e = empresa;
    final conError = e.errores > 0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: ancho),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Esp.s,
          vertical: Esp.xs,
        ),
        decoration: BoxDecoration(
          color: conError ? cs.errorContainer : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(Esquina.chica),
        ),
        child: Text(
          '${e.empresa}: ${e.escritos} ${e.escritos == 1 ? 'escrito' : 'escritos'}, '
          '${e.yaEstaban} ya ${e.yaEstaban == 1 ? 'estaba' : 'estaban'}, '
          '${e.errores} ${e.errores == 1 ? 'error' : 'errores'}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: conError ? cs.onErrorContainer : cs.onSurfaceVariant,
            fontWeight: conError ? Peso.titulo : null,
          ),
        ),
      ),
    );
  }
}
