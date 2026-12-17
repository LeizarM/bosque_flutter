/// La carga en lote del paso de familias, dibujada para cada ancho: la barra de
/// acciones, la tabla ancha (escritorio) y las tarjetas (telefono y tableta).
///
/// No cambia nada de la logica: marcar, escribir el costo, calcular y guardar
/// viven en `armado_paso_familias.dart`; aqui solo se muestran.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_fila_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_familias.dart';
import 'package:bosque_flutter/presentation/widgets/precios/articulos_de_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cifra_resumen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/panel_alcance.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_piezas.dart';

/// Lo que la lista necesita del lote: el estado de cada familia y que hacer al
/// tocarla. Lo arma la pantalla; aqui solo se lee.
@immutable
class LoteFamilias {
  const LoteFamilias({
    required this.campo,
    required this.estado,
    required this.previa,
    required this.costoDe,
    required this.marcadas,
    required this.habilitado,
    required this.articulosDe,
    required this.onMarcar,
    required this.onAbrir,
    required this.onVerArticulos,
    this.agregadas = const <int>{},
    this.anclar = 0,
  });

  /// Marcadas a mano que no son del escenario de donde sale la propuesta:
  /// llevan la etiqueta «Agregada».
  final Set<int> agregadas;

  /// Las primeras [anclar] filas son las marcadas del escenario: tras ellas va
  /// un separador. Cero: sin separador.
  final int anclar;

  final TextEditingController Function(FilaFamilia) campo;
  final EstadoLote Function(FilaFamilia) estado;
  final CalculoFamiliaEntity? Function(int codigo) previa;
  final double? Function(int codigo) costoDe;
  final Set<int> marcadas;
  final bool habilitado;
  final List<ArticuloPrecioEntity>? Function(int codigo) articulosDe;
  final ValueChanged<FilaFamilia> onMarcar;
  final ValueChanged<FilaFamilia> onAbrir;
  final void Function(FilaFamilia, List<ArticuloPrecioEntity>?) onVerArticulos;

  bool marcada(FilaFamilia f) => marcadas.contains(f.codigo);

  Widget casilla(FilaFamilia f) => Checkbox(
    value: marcada(f),
    onChanged: !habilitado || !f.activa ? null : (_) => onMarcar(f),
  );

  /// El campo de costo de la fila; [etiqueta] solo en la tarjeta.
  Widget campoCosto(FilaFamilia f, {String? etiqueta}) {
    final e = estado(f);
    return CampoCostoLote(
      controlador: campo(f),
      habilitado: habilitado && f.activa,
      invalido: e == EstadoLote.invalido,
      cambiado:
          e == EstadoLote.sinCalcular ||
          e == EstadoLote.lista ||
          e == EstadoLote.conProblema,
      etiqueta: etiqueta,
    );
  }

  Widget botonArticulos(FilaFamilia f) => BotonArticulos(
    articulos: articulosDe(f.codigo),
    onVer: () => onVerArticulos(f, articulosDe(f.codigo)),
  );

  Widget botonEditor(FilaFamilia f, {String? ayuda}) => IconButton(
    tooltip:
        ayuda ?? 'Abrir en el editor: la grilla de listas y los porcentajes',
    onPressed: habilitado && f.activa ? () => onAbrir(f) : null,
    icon: const Icon(Icons.open_in_new_rounded, size: 18),
  );

  Widget resultado(FilaFamilia f) =>
      ResultadoLote(estado: estado(f), previa: previa(f.codigo));

  /// El porque de un problema, o nada si la familia esta bien.
  Widget? motivo(FilaFamilia f) =>
      estado(f) == EstadoLote.conProblema
          ? MotivoDelProblema(
            motivos: motivosDelProblema(previa(f.codigo)),
            familia: 'Familia ${f.codigo} · ${f.nombre}',
          )
          : null;

  double? variacion(FilaFamilia f) => f.variacionDe(costoDe(f.codigo));
}

// Piezas

/// Una pastilla de texto del catalogo: tipo y rango de gramaje.
class _ChipTexto extends StatelessWidget {
  const _ChipTexto({
    required this.texto,
    required this.fondo,
    required this.letra,
    this.borde,
  });

  final String texto;
  final Color fondo;
  final Color letra;
  final Color? borde;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 2),
    decoration: BoxDecoration(
      color: fondo,
      border: borde == null ? null : Border.all(color: borde!),
      borderRadius: BorderRadius.circular(Esquina.pastilla),
    ),
    child: Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(color: letra, fontWeight: Peso.titulo),
    ),
  );
}

/// El tipo (LIVIANO, MEDIANO, PESADO...) con el color del tema: principal para
/// el liviano, terciario para el mediano, neutro oscuro para el pesado. Va
/// contorneado y no relleno: el relleno es de los estados.
class _ChipTipo extends StatelessWidget {
  const _ChipTipo({required this.tipo});

  final String tipo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = tipo.toUpperCase();
    final color =
        t.startsWith('LIVIANO')
            ? cs.primary
            : t.startsWith('MEDIANO')
            ? cs.tertiary
            : t.startsWith('PESADO')
            ? cs.onSurface
            : cs.onSurfaceVariant;
    return _ChipTexto(
      texto: tipo,
      fondo: color.withValues(alpha: 0.10),
      letra: color,
      borde: color.withValues(alpha: 0.45),
    );
  }
}

class _ChipRango extends StatelessWidget {
  const _ChipRango({required this.rango});

  final String rango;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Rango de gramaje de la familia',
      child: _ChipTexto(
        texto: rango,
        fondo: cs.surfaceContainerHighest,
        letra: cs.onSurfaceVariant,
      ),
    );
  }
}

/// Familia, tipo y rango en una linea que baja si no entra, y debajo el
/// proveedor y la presentacion. Nada se trunca.
class CeldaFamiliaLote extends StatelessWidget {
  const CeldaFamiliaLote({
    super.key,
    required this.fila,
    this.agregada = false,
  });

  final FilaFamilia fila;

  /// Marcada a mano fuera de las del escenario.
  final bool agregada;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rango = fila.rangoCorto;
    final p = fila.parcial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: Esp.s,
          runSpacing: Esp.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              fila.nombre,
              style: tt.bodyMedium?.copyWith(
                fontWeight: Peso.titulo,
                color: fila.activa ? cs.onSurface : cs.error,
              ),
            ),
            if (agregada)
              _ChipTexto(
                texto: 'Agregada',
                fondo: cs.secondaryContainer,
                letra: cs.onSecondaryContainer,
              ),
            if (fila.tipo.isNotEmpty) _ChipTipo(tipo: fila.tipo),
            if (rango != null) _ChipRango(rango: rango),
            if (p != null) EtiquetaParcial(dentro: p.dentro, total: p.total),
          ],
        ),
        if (fila.detalle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(fila.detalle, style: context.apagado()),
          ),
      ],
    );
  }
}

/// La variacion del costo escrito contra el vigente: pastilla con flecha. Sube
/// en el color de error, baja en el principal.
class ChipVariacion extends StatelessWidget {
  const ChipVariacion({
    super.key,
    required this.variacion,
    this.alineacion = Alignment.centerRight,
  });

  final double? variacion;
  final Alignment alineacion;

  @override
  Widget build(BuildContext context) {
    final v = variacion;
    if (v == null) {
      return Align(
        alignment: alineacion,
        child: Text('--', style: context.numero()),
      );
    }
    final cs = Theme.of(context).colorScheme;
    final (fondo, letra) =
        v.abs() < 0.05
            ? (cs.surfaceContainerHighest, cs.onSurfaceVariant)
            : v > 0
            ? (cs.errorContainer, cs.onErrorContainer)
            : (cs.primaryContainer, cs.onPrimaryContainer);
    // Se achica en vez de desbordar: un costo de 2.000 contra uno de 100 es
    // "+1.900,0 %" y no entra en la columna.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alineacion,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 3),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(Esquina.pastilla),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconoVariacion(v), size: 14, color: letra),
            const SizedBox(width: Esp.xs),
            Text(
              variacionLegible(v),
              style: context.numero(fuerte: true, color: letra),
            ),
          ],
        ),
      ),
    );
  }
}

// Barra de acciones del lote

/// Marcar, poner un costo a las marcadas y las acciones secundarias. En
/// escritorio se pega a la cabecera de la tabla; en tableta va suelta sobre las
/// tarjetas; en el telefono solo queda el marcador y un menu (el costo sube a
/// la barra de abajo, a mano del pulgar).
class BarraAccionesLote extends StatelessWidget {
  const BarraAccionesLote({
    super.key,
    required this.aire,
    required this.habilitado,
    required this.marcadas,
    required this.marcables,
    required this.marcadasVisibles,
    required this.escritas,
    required this.soloEscritas,
    required this.onMarcarVisibles,
    required this.onPoner,
    required this.onDeshacer,
    required this.onSoloEscritas,
  });

  final Aire aire;
  final bool habilitado;

  /// Todas las marcadas, se vean o no con los filtros puestos.
  final int marcadas;

  /// Las que se pueden marcar entre las que se ven.
  final int marcables;
  final int marcadasVisibles;
  final int escritas;
  final bool soloEscritas;
  final ValueChanged<bool> onMarcarVisibles;
  final ValueChanged<double> onPoner;
  final VoidCallback onDeshacer;
  final ValueChanged<bool> onSoloEscritas;

  @override
  Widget build(BuildContext context) {
    final bool? todas =
        marcadasVisibles == 0
            ? false
            : (marcadasVisibles == marcables ? true : null);
    final alternar =
        !habilitado || marcables == 0
            ? null
            : () => onMarcarVisibles(todas != true);
    final chico = aire.esChico;

    final String texto;
    if (chico) {
      texto =
          marcadas == 0
              ? 'Marcar todas'
              : '$marcadasVisibles de $marcables marcadas';
    } else {
      final ocultas = marcadas - marcadasVisibles;
      texto =
          '$marcadasVisibles de $marcables marcadas'
          '${ocultas > 0 ? ' · $ocultas fuera de la vista' : ''}';
    }

    // El rotulo tambien marca: la casilla sola es un blanco chico.
    final marcar = InkWell(
      onTap: alternar,
      borderRadius: BorderRadius.circular(Esquina.chica),
      child: Padding(
        padding: const EdgeInsets.only(right: Esp.s),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: todas,
              tristate: true,
              onChanged: alternar == null ? null : (_) => alternar(),
            ),
            Flexible(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ],
        ),
      ),
    );

    if (chico) {
      return Row(
        children: [
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: marcar),
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: 'Más acciones del lote',
            enabled: habilitado,
            onSelected: (accion) => accion(),
            itemBuilder:
                (_) => [
                  PopupMenuItem(
                    value: () => onSoloEscritas(!soloEscritas),
                    child: ListTile(
                      leading: Icon(
                        soloEscritas
                            ? Icons.filter_alt_off_outlined
                            : Icons.filter_alt_outlined,
                      ),
                      title: Text(
                        soloEscritas
                            ? 'Ver todas'
                            : 'Ver solo las escritas ($escritas)',
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: onDeshacer,
                    child: const ListTile(
                      leading: Icon(Icons.undo_rounded),
                      title: Text('Deshacer lo escrito'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
          ),
        ],
      );
    }

    final costo = CostoParaMarcadas(
      marcadas: marcadas,
      habilitado: habilitado,
      compacto: false,
      onPoner: onPoner,
    );
    final soloEscritasBoton =
        soloEscritas
            ? FilledButton.tonalIcon(
              onPressed: habilitado ? () => onSoloEscritas(false) : null,
              icon: const Icon(Icons.filter_alt, size: 18),
              label: Text('Solo las escritas ($escritas)'),
            )
            : TextButton.icon(
              onPressed: habilitado ? () => onSoloEscritas(true) : null,
              icon: const Icon(Icons.filter_alt_outlined, size: 18),
              label: Text('Solo las escritas ($escritas)'),
            );
    final deshacer = TextButton.icon(
      onPressed: habilitado && escritas > 0 ? onDeshacer : null,
      icon: const Icon(Icons.undo_rounded, size: 18),
      label: const Text('Deshacer lo escrito'),
    );

    // Un Wrap y no un Row: con 1000 px o con la letra grande no entra en una
    // linea y el segundo renglon es mejor que un desborde. Con lugar de sobra
    // reparte: marcar a la izquierda, el costo al medio y lo demas a la derecha.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment:
            aire == Aire.amplio
                ? WrapAlignment.spaceBetween
                : WrapAlignment.start,
        spacing: Esp.m,
        runSpacing: Esp.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          marcar,
          costo,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              soloEscritasBoton,
              const SizedBox(width: Esp.xs),
              deshacer,
            ],
          ),
        ],
      ),
    );
  }
}

// Tabla (escritorio)

const double _wCasilla = 44;
const double _wCodigo = 60;
const double _wArticulos = 112;
const double _wActual = 92;
const double _wPropuesto = 128;
const double _wVariacion = 108;
const double _wAccion = 52;

/// Familia y estado se reparten lo que sobra: el estado necesita menos.
const int _flexFamilia = 3;
const int _flexEstado = 2;

/// La fila (y la cabecera) con las columnas de siempre, en el mismo orden.
Widget _enFila(List<Widget> c) {
  Widget fija(double ancho, Widget hijo, Alignment alinear) => SizedBox(
    width: ancho,
    child: Align(
      alignment: alinear,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Esp.s),
        child: hijo,
      ),
    ),
  );
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(width: _wCasilla, child: Center(child: c[0])),
      fija(_wCodigo, c[1], Alignment.centerLeft),
      Expanded(
        flex: _flexFamilia,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.s),
          child: c[2],
        ),
      ),
      fija(_wArticulos, c[3], Alignment.centerLeft),
      fija(_wActual, c[4], Alignment.centerRight),
      fija(_wPropuesto, c[5], Alignment.centerRight),
      fija(_wVariacion, c[6], Alignment.centerRight),
      Expanded(
        flex: _flexEstado,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.s),
          child: Align(alignment: Alignment.centerLeft, child: c[7]),
        ),
      ),
      SizedBox(width: _wAccion, child: Center(child: c[8])),
    ],
  );
}

/// La tabla del lote: una superficie con la barra de acciones arriba, la banda
/// de costos, la cabecera fija y las filas. Se usa desde 1000 px.
class TablaLoteFamilias extends StatelessWidget {
  const TablaLoteFamilias({
    super.key,
    required this.filas,
    required this.lote,
    required this.barra,
  });

  final List<FilaFamilia> filas;
  final LoteFamilias lote;

  /// La [BarraAccionesLote], pegada a la cabecera.
  final Widget barra;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(Esquina.media),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Esp.s,
              vertical: Esp.xs,
            ),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: cs.outlineVariant)),
            ),
            child: barra,
          ),
          _Cabecera(),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: filas.length,
              itemBuilder: (context, i) {
                final fila = _FilaAncha(fila: filas[i], lote: lote);
                // Tras las del escenario, un separador sutil.
                if (lote.anclar > 0 &&
                    lote.anclar < filas.length &&
                    i == lote.anclar - 1) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [fila, const SeparadorLote()],
                  );
                }
                return fila;
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final estilo = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: Peso.titulo,
      color: cs.onSurfaceVariant,
      letterSpacing: 0.3,
    );

    Widget r(String t, {String? ayuda}) {
      final texto = Text(
        t,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: estilo,
      );
      if (ayuda == null) return texto;
      return Tooltip(
        message: ayuda,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: texto),
            const SizedBox(width: Esp.xs),
            Icon(Icons.info_outline, size: 12, color: cs.onSurfaceVariant),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      child: Column(
        children: [
          // La banda dice que los tres numeros son costo por tonelada.
          SizedBox(
            height: 22,
            child: Row(
              children: [
                const SizedBox(width: _wCasilla + _wCodigo),
                const Expanded(flex: _flexFamilia, child: SizedBox.shrink()),
                const SizedBox(width: _wArticulos),
                Container(
                  width: _wActual + _wPropuesto + _wVariacion,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: cs.primary, width: 2),
                    ),
                  ),
                  child: Text(
                    'Costo por tonelada (USD)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: estilo?.copyWith(letterSpacing: 0.6),
                  ),
                ),
                const Expanded(flex: _flexEstado, child: SizedBox.shrink()),
                const SizedBox(width: _wAccion),
              ],
            ),
          ),
          SizedBox(
            height: 34,
            child: _enFila([
              const SizedBox.shrink(),
              r('Código'),
              r('Familia y proveedor'),
              r('Artículos'),
              r('Actual', ayuda: 'Costo vigente de la familia.'),
              r(
                'Propuesto',
                ayuda:
                    'Escriba el costo nuevo de la familia. Tab pasa a la '
                    'siguiente.',
              ),
              r('Variación'),
              r(
                'Estado al guardar',
                ayuda:
                    'Lo que pasaría con la familia, según el último cálculo.',
              ),
              const SizedBox.shrink(),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Una fila con hover. Marcada se tiñe del color principal; si tiene un
/// problema, su motivo va debajo, a todo el ancho.
class _FilaAncha extends StatefulWidget {
  const _FilaAncha({required this.fila, required this.lote});

  final FilaFamilia fila;
  final LoteFamilias lote;

  @override
  State<_FilaAncha> createState() => _FilaAnchaState();
}

class _FilaAnchaState extends State<_FilaAncha> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final f = widget.fila;
    final lote = widget.lote;
    final marcada = lote.marcada(f);
    final motivo = lote.motivo(f);

    final fondo = Color.alphaBlend(
      _encima ? cs.onSurface.withValues(alpha: 0.05) : Colors.transparent,
      marcada
          ? Color.alphaBlend(
            cs.primary.withValues(alpha: 0.07),
            cs.surfaceContainerLowest,
          )
          : cs.surfaceContainerLowest,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: Container(
        decoration: BoxDecoration(
          color: fondo,
          border: Border(
            bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Esp.s),
                child: _enFila([
                  lote.casilla(f),
                  Text('${f.codigo}', style: context.numero(fuerte: true)),
                  CeldaFamiliaLote(
                    fila: f,
                    agregada: lote.agregadas.contains(f.codigo),
                  ),
                  lote.botonArticulos(f),
                  celdaNumero(
                    context,
                    f.costoActual == null
                        ? '--'
                        : fmtMonto.format(f.costoActual!),
                  ),
                  lote.campoCosto(f),
                  ChipVariacion(variacion: lote.variacion(f)),
                  lote.resultado(f),
                  lote.botonEditor(f),
                ]),
              ),
            ),
            if (motivo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _wCasilla + _wCodigo + Esp.s,
                  0,
                  _wAccion + Esp.s,
                  Esp.s,
                ),
                child: motivo,
              ),
          ],
        ),
      ),
    );
  }
}

/// La linea sutil entre las familias del escenario y las demas.
class SeparadorLote extends StatelessWidget {
  const SeparadorLote({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.xs),
      margin: const EdgeInsets.only(bottom: Esp.xs),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: Text('Otras familias', style: context.apagado()),
    );
  }
}

// Tarjetas (telefono y tableta)

/// Las tarjetas del lote. Con [columnas] = 2 (tableta) van de a dos por renglon.
class TarjetasLoteFamilias extends StatelessWidget {
  const TarjetasLoteFamilias({
    super.key,
    required this.filas,
    required this.lote,
    required this.margen,
    this.columnas = 1,
  });

  final List<FilaFamilia> filas;
  final LoteFamilias lote;
  final double margen;
  final int columnas;

  @override
  Widget build(BuildContext context) {
    // Las del escenario y el resto van en bloques separados: el separador
    // queda entre renglones aunque haya dos columnas.
    final arriba =
        lote.anclar > 0 && lote.anclar < filas.length
            ? filas.sublist(0, lote.anclar)
            : filas;
    final abajo =
        identical(arriba, filas)
            ? const <FilaFamilia>[]
            : filas.sublist(lote.anclar);
    int renglones(List<FilaFamilia> l) => (l.length + columnas - 1) ~/ columnas;

    Widget renglon(List<FilaFamilia> l, int i) {
      final tarjetas = [
        for (var j = 0; j < columnas; j++)
          if (i * columnas + j < l.length)
            _TarjetaLote(fila: l[i * columnas + j], lote: lote)
          else
            const SizedBox.shrink(),
      ];
      if (columnas == 1) return tarjetas.first;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var j = 0; j < tarjetas.length; j++) ...[
            if (j > 0) const SizedBox(width: Esp.s),
            Expanded(child: tarjetas[j]),
          ],
        ],
      );
    }

    final hayCorte = abajo.isNotEmpty;
    final nArriba = renglones(arriba);
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(margen, Esp.xs, margen, Esp.l),
      itemCount: nArriba + (hayCorte ? 1 + renglones(abajo) : 0),
      itemBuilder: (context, i) {
        if (i < nArriba) return renglon(arriba, i);
        if (i == nArriba && hayCorte) return const SeparadorLote();
        return renglon(abajo, i - nArriba - 1);
      },
    );
  }
}

class _TarjetaLote extends StatelessWidget {
  const _TarjetaLote({required this.fila, required this.lote});

  final FilaFamilia fila;
  final LoteFamilias lote;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final f = fila;
    final marcada = lote.marcada(f);
    final motivo = lote.motivo(f);

    return Card(
      elevation: 0,
      color: cs.surfaceContainerLowest,
      margin: const EdgeInsets.only(bottom: Esp.s),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Esquina.media),
        side: BorderSide(
          color: marcada ? cs.primary : cs.outlineVariant,
          width: marcada ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Esp.xs, Esp.xs, Esp.xs, Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                lote.casilla(f),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: Esp.s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Familia ${f.codigo}',
                          style: tt.titleSmall?.copyWith(
                            fontWeight: Peso.titulo,
                          ),
                        ),
                        const SizedBox(height: 2),
                        CeldaFamiliaLote(
                          fila: f,
                          agregada: lote.agregadas.contains(f.codigo),
                        ),
                      ],
                    ),
                  ),
                ),
                lote.botonEditor(f, ayuda: 'Abrir en el editor'),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.s, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Aire para el rotulo flotante del campo de costo.
                  const SizedBox(height: Esp.m),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Costo actual', style: context.apagado()),
                            Text(
                              f.costoActual == null
                                  ? '--'
                                  : montoLegible(f.costoActual!, moneda: 'USD'),
                              style: context.numero(fuerte: true),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: lote.campoCosto(f, etiqueta: 'Propuesto (USD)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Esp.s),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: lote.resultado(f),
                        ),
                      ),
                      const SizedBox(width: Esp.s),
                      ChipVariacion(variacion: lote.variacion(f)),
                    ],
                  ),
                  if (motivo != null) ...[
                    const SizedBox(height: Esp.s),
                    motivo,
                  ],
                  const SizedBox(height: Esp.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: lote.botonArticulos(f),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
