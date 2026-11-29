// "Que se mueve": las familias y los articulos que toca mover un gramaje de
/// tipo, a la vista antes de confirmar.
///
/// Mover un gramaje solo cambia el TIPO de esos articulos (reporte de costo por
/// tipo, filtro Alcance y archivo para SAP). No cambia precios ni familias, y
/// aqui se dice asi para que nadie lo confunda con un cambio de precios.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/afectados_gramaje.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/articulos_de_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/familia_vista.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_piezas.dart';

class AfectadosGramaje extends ConsumerWidget {
  const AfectadosGramaje({super.key, required this.fila, this.compacto = false});

  final GramajeTipoEntity fila;

  /// Movil: el detalle de familias y articulos va plegado bajo un resumen.
  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familias = ref.watch(
      familiasProvider(
        FiltroFamilias(idGrpFamiliaSap: fila.idGrpFamiliaSap, estado: 1),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Qué se mueve', style: context.tituloSeccion()),
        const SizedBox(height: Esp.xs),
        switch (familias) {
          AsyncLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: Esp.m),
            child: LinearProgressIndicator(),
          ),
          AsyncError(:final error) => NotaDelDato(
            tono: TonoNota.aviso,
            texto:
                'No se pudieron cargar las familias: '
                '${textoParaUsuario(error)}.',
            accion: TextButton(
              onPressed:
                  () => ref.invalidate(
                    familiasProvider(
                      FiltroFamilias(
                        idGrpFamiliaSap: fila.idGrpFamiliaSap,
                        estado: 1,
                      ),
                    ),
                  ),
              child: const Text('Reintentar'),
            ),
          ),
          AsyncData(:final value) => _Cuerpo(
            fila: fila,
            compacto: compacto,
            // La familia 0 es el comodin de los articulos sin familia: no es una
            // familia real y no se reprecia.
            familias:
                [
                  for (final m in value) FamiliaVista.deMapa(m),
                ].where((f) => f.codigoFamilia != 0).toList(),
          ),
          _ => const SizedBox.shrink(),
        },
        Divider(height: Esp.l, color: context.cs.outlineVariant),
      ],
    );
  }
}

class _Cuerpo extends ConsumerWidget {
  const _Cuerpo({required this.fila, required this.familias, required this.compacto});

  final GramajeTipoEntity fila;
  final List<FamiliaVista> familias;
  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (familias.isEmpty) {
      return const NotaDelDato(
        texto: 'El grupo no tiene familias activas.',
      );
    }
    final clave = ClaveFamilias([for (final f in familias) f.codigoFamilia]);
    final articulos = ref.watch(articulosPorFamiliasProvider(clave));

    return switch (articulos) {
      AsyncLoading() => const Padding(
        padding: EdgeInsets.symmetric(vertical: Esp.m),
        child: LinearProgressIndicator(),
      ),
      AsyncError(:final error) => NotaDelDato(
        tono: TonoNota.aviso,
        texto: 'No se pudieron cargar los artículos: ${textoParaUsuario(error)}.',
        accion: TextButton(
          onPressed: () => ref.invalidate(articulosPorFamiliasProvider(clave)),
          child: const Text('Reintentar'),
        ),
      ),
      AsyncData(:final value) => _Lista(
        fila: fila,
        compacto: compacto,
        afectadas: familiasAfectadas(
          familias: [
            for (final f in familias)
              (
                codigo: f.codigoFamilia,
                proveedor: f.proveedorSap,
                costoTM: f.costoTM,
              ),
          ],
          articulosPorFamilia: articulosPorFamilia(value),
          gramaje: fila.gramaje,
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.fila, required this.afectadas, required this.compacto});

  final GramajeTipoEntity fila;
  final List<FamiliaAfectada> afectadas;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    if (afectadas.isEmpty) {
      return NotaDelDato(
        texto:
            'Ningún artículo activo de ${fila.grpFam} tiene ${fila.gramajeLegible} g '
            'hoy: el cambio queda registrado pero no toca nada todavía.',
      );
    }

    final articulos = afectadas.fold<int>(0, (s, f) => s + f.deEsteGramaje.length);
    final conOtros = afectadas.where((f) => f.otros > 0).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$articulos ${articulos == 1 ? 'artículo' : 'artículos'} de '
          '${fila.gramajeLegible} g en ${afectadas.length} '
          '${afectadas.length == 1 ? 'familia' : 'familias'} de ${fila.grpFam}.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
        ),
        const SizedBox(height: Esp.xs),
        Text(
          'Mover solo cambia el tipo de estos artículos: el reporte de costo por '
          'tipo, el filtro Alcance y el archivo para SAP. No cambia precios ni '
          'familias.',
          style: context.apagado(),
        ),
        const SizedBox(height: Esp.s),
        if (compacto)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                'Ver familias y artículos',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
              ),
              children: [
                for (final f in afectadas)
                  _TarjetaFamilia(familia: f, gramaje: fila),
              ],
            ),
          )
        else
          for (final f in afectadas) _TarjetaFamilia(familia: f, gramaje: fila),
        if (conOtros > 0)
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs),
            child: Text(
              '$conOtros de estas familias tienen además artículos de otros '
              'gramajes. El precio es por familia: si luego se reprecia la '
              'familia entera, esos también cambian.',
              style: context.apagado(),
            ),
          ),
      ],
    );
  }
}

class _TarjetaFamilia extends StatelessWidget {
  const _TarjetaFamilia({required this.familia, required this.gramaje});

  final FamiliaAfectada familia;
  final GramajeTipoEntity gramaje;

  @override
  Widget build(BuildContext context) {
    final f = familia;
    final n = f.deEsteGramaje.length;
    final proveedor = f.proveedor.trim().isEmpty ? 'Sin proveedor' : f.proveedor;
    return Theme(
      // Sin las lineas que dibuja ExpansionTile arriba y abajo.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(left: Esp.m, bottom: Esp.s),
        dense: true,
        title: Text(
          'Familia ${f.codigo} · $proveedor',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
        ),
        subtitle: Text(
          '$n ${n == 1 ? 'artículo' : 'artículos'} de ${gramaje.gramajeLegible} g'
          '${f.otros > 0 ? ' · ${f.otros} de otros gramajes' : ''}'
          '${f.costoTM > 0 ? ' · costo ${fmtMonto.format(f.costoTM)}' : ''}',
          style: context.apagado(),
        ),
        children: [for (final a in f.deEsteGramaje) _FilaArticulo(articulo: a)],
      ),
    );
  }
}

class _FilaArticulo extends StatelessWidget {
  const _FilaArticulo({required this.articulo});

  final ArticuloPrecioEntity articulo;

  @override
  Widget build(BuildContext context) {
    final a = articulo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            a.codArticulo,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: Peso.titulo),
          ),
          Text(
            '${a.datoArt.trim()} · stock ${a.stockLegible}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.apagado(),
          ),
        ],
      ),
    );
  }
}
