import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Por debajo de este ancho de pantalla la ficha usa su diseño de teléfono
/// (acciones de fila en menú, formularios a pantalla completa).
const double kFichaAnchoMovil = 600;

/// Colores de la ficha, siempre derivados del tema (semilla + claro/oscuro):
/// nada de colores fijos que se vean de otra app al cambiar la semilla.
class FichaPaleta {
  const FichaPaleta._(this.icono, this.textoPrincipal, this.textoSecundario);

  final Color icono;
  final Color textoPrincipal;
  final Color textoSecundario;

  factory FichaPaleta.of(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FichaPaleta._(cs.primary, cs.onSurface, cs.onSurfaceVariant);
  }

  /// Fondo de las pantallas de la ficha: un tono por debajo de las tarjetas.
  static Color fondoPagina(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surface
        : theme.colorScheme.surfaceContainerLow;
  }

  /// Fondo de [FichaTarjeta].
  static Color fondoTarjeta(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainer
        : theme.colorScheme.surfaceContainerLowest;
  }

  /// Divisor tenue entre ítems y bajo las cabeceras.
  static Color divisor(BuildContext context) =>
      Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6);
}

/// Ícono dentro de un cuadro suave: identifica una sección en su cabecera.
class FichaInsignia extends StatelessWidget {
  const FichaInsignia({
    super.key,
    required this.icono,
    this.lado = 34,
    this.fondo,
    this.color,
  });

  final IconData icono;
  final double lado;
  final Color? fondo;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: lado,
      height: lado,
      decoration: BoxDecoration(
        color: fondo ?? cs.primaryContainer,
        borderRadius: BorderRadius.circular(lado * 0.3),
      ),
      child: Icon(
        icono,
        size: lado * 0.56,
        color: color ?? cs.onPrimaryContainer,
      ),
    );
  }
}

/// Botón compacto de cabecera ("+ Agregar", "Editar").
class FichaBotonAccion extends StatelessWidget {
  const FichaBotonAccion({
    super.key,
    required this.icono,
    required this.texto,
    required this.onPressed,
  });

  final IconData icono;
  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: Icon(icono, size: desk ? 18 : 16),
      label: Text(texto),
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        tapTargetSize:
            desk
                ? MaterialTapTargetSize.padded
                : MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.symmetric(horizontal: desk ? 12 : 10),
        textStyle: TextStyle(
          fontSize: desk ? 13 : 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Pastilla de dato corto: ícono + texto sobre un fondo suave. Con [color]
/// codifica un estado (el fondo es ese color muy rebajado).
class FichaChip extends StatelessWidget {
  const FichaChip({super.key, required this.texto, this.icono, this.color});

  final String texto;
  final IconData? icono;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final frente = color ?? cs.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color:
            color == null
                ? cs.surfaceContainerHigh
                : color!.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(Esquina.pastilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: frente),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: color == null ? FontWeight.w500 : FontWeight.w700,
                color: frente,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de la relación laboral: "Activo" / "Inactivo".
class FichaEstadoActivo extends StatelessWidget {
  const FichaEstadoActivo({super.key, required this.activo});

  final bool activo;

  /// Verde legible sobre la superficie del tema, en claro y en oscuro.
  static Color verde(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF81C784)
          : const Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    return FichaChip(
      texto: activo ? 'Activo' : 'Inactivo',
      icono: activo ? Icons.check_circle : Icons.cancel,
      color: activo ? verde(context) : Theme.of(context).colorScheme.error,
    );
  }
}

/// Estado vacío amable: ícono, texto y, si se puede, la acción para salir de
/// él ("+ Agregar teléfono").
class FichaVacio extends StatelessWidget {
  const FichaVacio({
    super.key,
    required this.texto,
    this.icono = Icons.inbox_outlined,
    this.etiquetaAccion,
    this.onAccion,
  });

  final String texto;
  final IconData icono;
  final String? etiquetaAccion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(icono, size: 26, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: Esp.m),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (onAccion != null && etiquetaAccion != null) ...[
            const SizedBox(height: Esp.m),
            FilledButton.tonalIcon(
              onPressed: onAccion,
              icon: const Icon(Icons.add, size: 18),
              label: Text(etiquetaAccion!),
            ),
          ],
        ],
      ),
    );
  }
}

/// LA tarjeta de la ficha: fondo, borde y esquinas únicos para todas las
/// secciones. Con [titulo] dibuja además el encabezado estándar (insignia con
/// [icono] + título + [acciones] + divisor). Quien la usa NO debe envolverla
/// en otra tarjeta.
class FichaTarjeta extends StatelessWidget {
  const FichaTarjeta({
    super.key,
    required this.child,
    this.titulo,
    this.icono,
    this.acciones = const [],
    this.conTarjeta = true,
    this.padding,
  });

  final Widget child;
  final String? titulo;

  /// Ícono de la insignia que acompaña al [titulo].
  final IconData? icono;
  final List<Widget> acciones;

  /// false: solo el contenido (para incrustarla dentro de otra tarjeta).
  final bool conTarjeta;

  /// Aire interior. Pasar [EdgeInsets.zero] si [child] ya trae el suyo.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    final contenido =
        titulo == null
            ? child
            : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final cabeza = <Widget>[
                      if (icono != null) ...[
                        FichaInsignia(icono: icono!, lado: desk ? 34 : 30),
                        SizedBox(width: desk ? 10 : 8),
                      ],
                      Expanded(
                        child: Text(
                          titulo!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: desk ? 17 : 15,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ];
                    // En pantallas normales (incluido móvil ~360 px) ícono,
                    // título y acciones van alineados en la misma fila; solo en
                    // columnas extremadamente angostas bajan para no partir el título.
                    if (acciones.isEmpty || c.maxWidth >= 260) {
                      return Row(
                        children: [
                          ...cabeza,
                          for (final a in acciones) ...[
                            const SizedBox(width: 4),
                            a,
                          ],
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(children: cabeza),
                        const SizedBox(height: Esp.s),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 4,
                          runSpacing: 4,
                          children: acciones,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: Esp.m),
                Divider(height: 1, color: FichaPaleta.divisor(context)),
                const SizedBox(height: Esp.m),
                child,
              ],
            );

    if (!conTarjeta) return contenido;
    return Container(
      width: double.infinity,
      padding:
          padding ??
          EdgeInsets.symmetric(
            horizontal: desk ? 20 : 14,
            vertical: desk ? 16 : 14,
          ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: FichaPaleta.fondoTarjeta(context),
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: contenido,
    );
  }
}

/// Un dato de solo lectura: ícono + etiqueta chica + valor.
class FichaDato extends StatelessWidget {
  const FichaDato({
    super.key,
    required this.etiqueta,
    this.valor,
    this.child,
    this.icon,
    this.maxLines = 1,
    this.destacado = false,
    this.colorValor,
  }) : assert(valor != null || child != null);

  final String etiqueta;

  /// Si viene vacío se muestra "Sin registro".
  final String? valor;

  /// Reemplaza a [valor] cuando el texto viene de un catálogo (DisplayValue).
  final Widget? child;
  final IconData? icon;
  final int maxLines;

  /// Valor más grande y en negrita (título del ítem).
  final bool destacado;
  final Color? colorValor;

  static TextStyle estiloValor(
    BuildContext context, {
    bool destacado = false,
    Color? color,
  }) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    return TextStyle(
      fontSize: destacado ? (desk ? 16 : 15) : (desk ? 14 : 13.5),
      color: color ?? FichaPaleta.of(context).textoPrincipal,
      fontWeight: destacado ? FontWeight.w700 : FontWeight.w600,
      height: 1.3,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = FichaPaleta.of(context);
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    final sinDato = child == null && valor!.trim().isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: paleta.icono, size: desk ? 18 : 17),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: TextStyle(
                  fontSize: desk ? 12 : 11.5,
                  color: paleta.textoSecundario,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 1),
              child ??
                  Text(
                    sinDato ? 'Sin registro' : valor!,
                    style: estiloValor(
                      context,
                      destacado: destacado,
                      // Un dato faltante no compite con los que sí están.
                      color: sinDato ? paleta.textoSecundario : colorValor,
                    ),
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Datos de solo lectura en una grilla adaptable: tantas columnas como quepan
/// (mínimo [anchoMinimo] por dato, máximo [maxColumnas]).
class FichaDatosGrid extends StatelessWidget {
  const FichaDatosGrid({
    super.key,
    required this.children,
    this.anchoMinimo = 150,
    this.maxColumnas = 3,
  });

  final List<Widget> children;
  final double anchoMinimo;
  final int maxColumnas;

  @override
  Widget build(BuildContext context) {
    const espacio = 12.0;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = (c.maxWidth / anchoMinimo).floor().clamp(1, maxColumnas);
        final ancho = (c.maxWidth - espacio * (cols - 1)) / cols;
        return Wrap(
          spacing: espacio,
          runSpacing: 10,
          children: [
            for (final w in children) SizedBox(width: ancho, child: w),
          ],
        );
      },
    );
  }
}

/// Sección de la ficha con datos de un provider. Centraliza lo que antes cada
/// sección repetía (y duplicaba en árbol web y móvil): la tarjeta única
/// ([FichaTarjeta]), la cabecera con sus acciones, las alertas de
/// [fichaCompletitudProvider], los estados cargando / error con Reintentar /
/// vacío, la lista de ítems y la confirmación + borrado vía [executeABM].
///
/// Las acciones están siempre a la vista, sin modos ocultos:
///  * cabecera: "+ Agregar" ([onAgregar]) o "Editar" ([onEditarSeccion]);
///  * cada fila: Editar / Eliminar directos, o un menú "⋮" compacto cuando
///    son dos y la pantalla es angosta.
class FichaSeccionCard<T> extends ConsumerStatefulWidget {
  const FichaSeccionCard({
    super.key,
    required this.titulo,
    required this.datos,
    required this.itemBuilder,
    required this.textoVacio,
    this.icono,
    this.habilitarEdicion = false,
    this.onAgregar,
    this.etiquetaAgregar = 'Agregar',
    this.onEditarItem,
    this.onEditarSeccion,
    this.onEliminar,
    this.invalidarAlEliminar = const [],
    this.tituloEliminar = 'Eliminar registro',
    this.preguntaEliminar = '¿Está seguro que desea eliminar este registro?',
    this.mensajeEliminado = 'Registro eliminado correctamente',
    this.permisoEliminar,
    this.codEmpleadoFicha = 0,
    this.grupos,
    this.accionesHeader = const [],
    this.onReintentar,
    this.conTarjeta = true,
  });

  final String titulo;

  /// Ícono de la insignia de la cabecera y del estado vacío.
  final IconData? icono;
  final AsyncValue<List<T>> datos;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String textoVacio;
  final bool habilitarEdicion;

  /// Alta: botón "+ Agregar" en la cabecera.
  final VoidCallback? onAgregar;
  final String etiquetaAgregar;

  /// Edita un ítem: acción directa en cada fila.
  final void Function(T item)? onEditarItem;

  /// Para secciones de un solo registro: botón "Editar" en la cabecera.
  final VoidCallback? onEditarSeccion;

  /// Borrado en el backend. La confirmación, el mensaje del SP si falla y el
  /// refresco ([invalidarAlEliminar]) los hace la tarjeta con [executeABM].
  final Future<void> Function(T item)? onEliminar;
  final List<ProviderOrFamily> invalidarAlEliminar;
  final String tituloEliminar;
  final String preguntaEliminar;
  final String mensajeEliminado;

  /// Botón de `tb_vistaBtn` que habilita eliminar. El botón directo va dentro
  /// de un [PermissionWidget]; el menú "⋮" aplica la misma regla con
  /// [tienePermisoDeBoton].
  final String? permisoEliminar;

  /// Ficha a la que pertenece la sección: si es > 0, al eliminar un ítem se
  /// refrescan sus alertas (fichaCompletitudProvider). Las alertas ya no se
  /// pintan en cada tarjeta: las reúne FichaProgresoCard arriba de la ficha.
  final int codEmpleadoFicha;

  /// Agrupa los ítems con un subtítulo por grupo (orden del mapa). Los grupos
  /// vacíos no se muestran; si todos lo están, se ve [textoVacio].
  final Map<String, bool Function(T)>? grupos;

  /// Botones extra en el encabezado, antes de Agregar / Editar.
  final List<Widget> accionesHeader;

  /// Vuelve a pedir los datos; habilita "Reintentar" en el estado de error.
  final VoidCallback? onReintentar;
  final bool conTarjeta;

  @override
  ConsumerState<FichaSeccionCard<T>> createState() =>
      _FichaSeccionCardState<T>();
}

class _FichaSeccionCardState<T> extends ConsumerState<FichaSeccionCard<T>> {
  /// Se recalcula en cada build: edición habilitada + permiso del botón.
  bool _puedeEliminar = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    _puedeEliminar =
        w.habilitarEdicion &&
        w.onEliminar != null &&
        (w.permisoEliminar == null ||
            tienePermisoDeBoton(ref, w.permisoEliminar!));

    return FichaTarjeta(
      titulo: w.titulo,
      icono: w.icono,
      conTarjeta: w.conTarjeta,
      acciones: [
        ...w.accionesHeader,
        if (w.habilitarEdicion && w.onAgregar != null)
          FichaBotonAccion(
            icono: Icons.add,
            texto: w.etiquetaAgregar,
            onPressed: w.onAgregar,
          )
        else if (w.habilitarEdicion && w.onEditarSeccion != null)
          FichaBotonAccion(
            icono: Icons.edit_outlined,
            texto: 'Editar',
            onPressed: w.onEditarSeccion,
          ),
      ],
      child: w.datos.when(
        data: _lista,
        loading:
            () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            ),
        // Un fallo real (red, sesión, 400/500) ya no se disfraza de
        // "sin registros": se muestra y se puede reintentar.
        error:
            (e, _) => MensajeError(
              error: e,
              onReintentar: w.onReintentar,
              compacto: true,
            ),
      ),
    );
  }

  Widget _lista(List<T> items) {
    final w = widget;
    Widget vacio() =>
        FichaVacio(texto: w.textoVacio, icono: w.icono ?? Icons.inbox_outlined);

    final grupos = w.grupos;
    if (grupos == null) return items.isEmpty ? vacio() : _columna(items);

    final bloques = <Widget>[];
    grupos.forEach((nombre, filtro) {
      final delGrupo = items.where(filtro).toList();
      if (delGrupo.isEmpty) return;
      bloques.add(
        Padding(
          padding: EdgeInsets.only(top: bloques.isEmpty ? 0 : 16, bottom: 2),
          child: Text(
            nombre,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: FichaPaleta.of(context).textoSecundario,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
      );
      bloques.add(_columna(delGrupo));
    });
    if (bloques.isEmpty) return vacio();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: bloques,
    );
  }

  Widget _columna(List<T> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) Divider(height: 1, color: FichaPaleta.divisor(context)),
          Padding(
            padding: EdgeInsets.only(
              top: i == 0 ? 0 : 10,
              bottom: i == items.length - 1 ? 0 : 10,
            ),
            child: _fila(items[i]),
          ),
        ],
      ],
    );
  }

  Widget _fila(T item) {
    final w = widget;
    final editar = w.habilitarEdicion && w.onEditarItem != null;
    final contenido = w.itemBuilder(context, item);
    if (!editar && !_puedeEliminar) return contenido;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: contenido),
        FichaAccionesItem(
          onEditar: editar ? () => w.onEditarItem!(item) : null,
          onEliminar: _puedeEliminar ? () => _eliminar(item) : null,
          permisoEliminar: w.permisoEliminar,
        ),
      ],
    );
  }

  Future<void> _eliminar(T item) {
    final w = widget;
    return executeABM(
      ref: ref,
      context: context,
      requireConfirmation: true,
      confirmationTitle: w.tituloEliminar,
      confirmationMessage: w.preguntaEliminar,
      confirmButtonText: 'Eliminar',
      operation: () => w.onEliminar!(item),
      providersToInvalidate: [
        ...w.invalidarAlEliminar,
        if (w.codEmpleadoFicha > 0)
          fichaCompletitudProvider(w.codEmpleadoFicha),
      ],
      successMessage: w.mensajeEliminado,
    );
  }
}

/// Acciones de un ítem (fila o tarjeta): Editar / Eliminar siempre visibles.
///
/// Con una sola acción, o con ancho de sobra, son botones directos y sutiles.
/// Con las dos en una pantalla angosta se agrupan en un menú "⋮" para no
/// quitarle ancho al contenido.
///
/// Con [permisoEliminar], eliminar solo aparece si el usuario tiene ese botón
/// (`tb_vistaBtn`): el botón directo va dentro de un [PermissionWidget] y el
/// menú aplica la misma regla con [tienePermisoDeBoton].
class FichaAccionesItem extends ConsumerWidget {
  const FichaAccionesItem({
    super.key,
    this.onEditar,
    this.onEliminar,
    this.permisoEliminar,
  });

  final VoidCallback? onEditar;
  final VoidCallback? onEliminar;
  final String? permisoEliminar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final eliminarPermitido =
        onEliminar != null &&
        (permisoEliminar == null || tienePermisoDeBoton(ref, permisoEliminar!));
    if (onEditar == null && !eliminarPermitido) return const SizedBox.shrink();

    final angosto = MediaQuery.sizeOf(context).width < kFichaAnchoMovil;
    if (angosto && onEditar != null && eliminarPermitido) {
      return PopupMenuButton<VoidCallback>(
        tooltip: 'Acciones',
        icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant),
        padding: EdgeInsets.zero,
        onSelected: (accion) => accion(),
        itemBuilder:
            (_) => [
              PopupMenuItem(
                value: onEditar,
                child: const _OpcionMenu(Icons.edit_outlined, 'Editar'),
              ),
              PopupMenuItem(
                value: onEliminar,
                child: _OpcionMenu(
                  Icons.delete_outline,
                  'Eliminar',
                  color: cs.error,
                ),
              ),
            ],
      );
    }

    Widget? botonEliminar;
    if (eliminarPermitido) {
      botonEliminar = IconButton(
        icon: Icon(Icons.delete_outline, size: 20, color: cs.error),
        tooltip: 'Eliminar',
        visualDensity: VisualDensity.compact,
        onPressed: onEliminar,
      );
      if (permisoEliminar != null) {
        botonEliminar = PermissionWidget(
          buttonName: permisoEliminar!,
          child: botonEliminar,
        );
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onEditar != null)
          IconButton(
            icon: Icon(Icons.edit_outlined, size: 20, color: cs.primary),
            tooltip: 'Editar',
            visualDensity: VisualDensity.compact,
            onPressed: onEditar,
          ),
        if (botonEliminar != null) botonEliminar,
      ],
    );
  }
}

class _OpcionMenu extends StatelessWidget {
  const _OpcionMenu(this.icono, this.texto, {this.color});

  final IconData icono;
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 20, color: color),
        const SizedBox(width: 12),
        Text(texto, style: TextStyle(color: color)),
      ],
    );
  }
}
