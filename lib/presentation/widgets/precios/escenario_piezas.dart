/// Piezas que comparten los bloques del escenario de tipos: formatos de
/// cifras, el color de cada tipo, la diferencia de costo con flecha, el marco
/// de cada bloque y el paginador.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/tipo_producto_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_familias.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cifra_resumen.dart';

final NumberFormat _fmtImporte = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _fmtToneladas = NumberFormat('#,##0.0', 'en_US');
final NumberFormat _fmtEntero = NumberFormat('#,##0', 'en_US');
final NumberFormat _fmtFecha = NumberFormat('00');

/// Un costo con dos decimales; `—` si no hay dato (no es un cero).
String fmtCostoEsc(double? v) => v == null ? '—' : _fmtImporte.format(v);

String fmtToneladasEsc(double? v) => v == null ? '—' : _fmtToneladas.format(v);

String fmtEnteroEsc(num? v) => v == null ? '—' : _fmtEntero.format(v);

/// `28/11/2026 14:30`.
String fmtFechaHoraEsc(DateTime f) =>
    '${_fmtFecha.format(f.day)}/${_fmtFecha.format(f.month)}/${f.year} '
    '${_fmtFecha.format(f.hour)}:${_fmtFecha.format(f.minute)}';

/// "N artículos" o "1 artículo".
String textoArticulos(int n) =>
    '${fmtEnteroEsc(n)} ${n == 1 ? 'artículo' : 'artículos'}';

/// Un color por tipo, el mismo en los tres bloques: sale de la posicion del
/// nombre en el catalogo de tipos ordenado. Un tipo que no esta en el
/// catalogo cae al gris neutro de [colorDeCatalogo].
class ColoresDeTipo {
  ColoresDeTipo(ColorScheme cs, Iterable<TipoProductoEntity> catalogo)
    : _cs = cs,
      _posicion = {
        for (final (i, n)
            in ({for (final t in catalogo) t.tipo.trim()}.toList()..sort())
                .indexed)
          n: i,
      };

  final ColorScheme _cs;
  final Map<String, int> _posicion;

  ColorDeEstado de(String tipo) =>
      colorDeCatalogo(_cs, _posicion[tipo.trim()] ?? -1);
}

/// El tipo en una pastilla del color de su tipo. El nombre va escrito: el
/// color solo ayuda a agrupar.
class PastillaTipo extends StatelessWidget {
  const PastillaTipo({super.key, required this.tipo, required this.color});

  final String tipo;
  final ColorDeEstado color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 2),
    decoration: BoxDecoration(
      color: color.fondo,
      borderRadius: BorderRadius.circular(Esquina.pastilla),
    ),
    child: Text(
      tipo,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color.texto,
        fontWeight: Peso.titulo,
      ),
    ),
  );
}

/// La diferencia de costo (escenario menos real) con flecha y color: sube en
/// el color de error y baja en el principal, igual que las variaciones del
/// armado. Sin dato muestra una raya.
class DiferenciaCosto extends StatelessWidget {
  const DiferenciaCosto({
    super.key,
    required this.diferencia,
    this.porcentaje,
    this.alineacion = Alignment.centerRight,
  });

  final double? diferencia;
  final double? porcentaje;
  final Alignment alineacion;

  @override
  Widget build(BuildContext context) {
    final v = diferencia;
    if (v == null) {
      return Align(
        alignment: alineacion,
        child: Text('—', style: context.numero()),
      );
    }
    final cs = context.cs;
    final (fondo, letra) =
        v.abs() < 0.005
            ? (cs.surfaceContainerHighest, cs.onSurfaceVariant)
            : v > 0
            ? (cs.errorContainer, cs.onErrorContainer)
            : (cs.primaryContainer, cs.onPrimaryContainer);
    final signo = v > 0.005 ? '+' : '';
    final pct = porcentaje;
    // Se achica en vez de desbordar: la columna es angosta.
    return Align(
      alignment: alineacion,
      child: FittedBox(
        fit: BoxFit.scaleDown,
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
                '$signo${fmtCostoEsc(v)}'
                '${pct == null ? '' : ' (${variacionLegible(pct)})'}',
                style: context.numero(fuerte: true, color: letra),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El marco de un bloque de la pantalla: icono, titulo, una linea que explica
/// para que sirve y su contenido.
class BloqueEscenario extends StatelessWidget {
  const BloqueEscenario({
    super.key,
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.aire,
    required this.child,
    this.accion,
  });

  /// Un boton en la cabecera del bloque (por ejemplo, exportar).
  final Widget? accion;
  final IconData icono;
  final String titulo;
  final String descripcion;
  final Aire aire;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: EdgeInsets.all(aire.esChico ? Esp.m : Esp.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, color: context.cs.primary),
              const SizedBox(width: Esp.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: context.tituloSeccion()),
                    const SizedBox(height: Esp.xs),
                    Text(descripcion, style: context.apagado()),
                  ],
                ),
              ),
              if (accion != null) ...[const SizedBox(width: Esp.s), accion!],
            ],
          ),
          SizedBox(height: aire.esChico ? Esp.m : Esp.l),
          child,
        ],
      ),
    ),
  );
}

/// "21-40 de 1,100" con anterior y siguiente.
class PaginadorEscenario extends StatelessWidget {
  const PaginadorEscenario({
    super.key,
    required this.pagina,
    required this.totalPaginas,
    required this.desde,
    required this.hasta,
    required this.total,
    required this.onCambiar,
  });

  final int pagina;
  final int totalPaginas;
  final int desde;
  final int hasta;
  final int total;
  final ValueChanged<int> onCambiar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Esp.s),
    child: Row(
      children: [
        Expanded(
          child: Text(
            '${fmtEnteroEsc(desde)}-${fmtEnteroEsc(hasta)} de ${fmtEnteroEsc(total)}',
            style: context.apagado(),
          ),
        ),
        IconButton(
          tooltip: 'Anterior',
          onPressed: pagina > 0 ? () => onCambiar(pagina - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          '${pagina + 1} / $totalPaginas',
          style: context.numero(fuerte: true),
        ),
        IconButton(
          tooltip: 'Siguiente',
          onPressed:
              pagina < totalPaginas - 1 ? () => onCambiar(pagina + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    ),
  );
}

/// Titulo de columna de una tabla del escenario.
class TituloColumna extends StatelessWidget {
  const TituloColumna(this.texto, {super.key, this.derecha = false});

  final String texto;
  final bool derecha;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: Esp.xs, right: derecha ? Esp.s : 0),
    child: Text(
      texto,
      textAlign: derecha ? TextAlign.right : TextAlign.left,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.cs.onSurfaceVariant,
        fontWeight: Peso.titulo,
      ),
    ),
  );
}

final NumberFormat _fmtCantidad = NumberFormat('#,##0.##', 'en_US');

/// Una cantidad (UTM, disponible) con hasta dos decimales; `—` si no hay dato.
String fmtCantidadEsc(double? v) => v == null ? '—' : _fmtCantidad.format(v);

/// Una cifra de una tabla, alineada a la derecha con aire a su derecha para
/// que no se pegue a la cabecera de la columna siguiente.
class CeldaNumero extends StatelessWidget {
  const CeldaNumero(this.texto, {super.key, this.fuerte = false});

  final String texto;
  final bool fuerte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: Esp.s),
    child: Text(
      texto,
      textAlign: TextAlign.right,
      style: context.numero(fuerte: fuerte),
    ),
  );
}

/// «40 → 41»: lo real y lo del escenario con una flecha; una sola cifra si no
/// cambia. La flecha es un icono: no depende de que la fuente traiga el glifo.
class CifraCambio extends StatelessWidget {
  const CifraCambio({
    super.key,
    required this.real,
    required this.escenario,
    this.fuerte = false,
    this.alineacion = MainAxisAlignment.end,
  });

  final String real;
  final String escenario;
  final bool fuerte;
  final MainAxisAlignment alineacion;

  @override
  Widget build(BuildContext context) {
    final estilo = context.numero(fuerte: fuerte);
    final derecha = alineacion == MainAxisAlignment.end;
    return Padding(
      padding: EdgeInsets.only(right: derecha ? Esp.s : 0),
      child: Row(
        mainAxisSize: derecha ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: alineacion,
        children: [
          Text(real, style: estilo),
          if (real != escenario) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
              child: Icon(
                Icons.arrow_forward,
                size: 12,
                color: context.cs.onSurfaceVariant,
              ),
            ),
            Text(escenario, style: estilo),
          ],
        ],
      ),
    );
  }
}
