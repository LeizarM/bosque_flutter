import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/cambiar_almacen_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Piezas de la pantalla del pedido (`carrito_venta_screen.dart`).

/// Una sección de la pantalla: título con icono, marca de completa y la acción a la derecha.
class PasoCard extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Color color;
  final Widget child;
  final Widget? accion;

  /// `true` marca la sección como hecha (check verde); `null` no muestra marca (opcional).
  final bool? completo;
  const PasoCard({
    super.key,
    required this.icono,
    required this.titulo,
    required this.color,
    required this.child,
    this.accion,
    this.completo,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Esp.m),
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.m, Esp.m),
            child: Row(
              children: [
                Icon(icono, size: 22, color: color),
                const SizedBox(width: Esp.s),
                Flexible(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (completo == true)
                  Padding(
                    padding: const EdgeInsets.only(left: Esp.s),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green.shade600,
                      size: 20,
                      semanticLabel: 'Completo',
                    ),
                  ),
                const Spacer(),
                if (accion != null) accion!,
              ],
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
          Padding(padding: const EdgeInsets.all(Esp.l), child: child),
        ],
      ),
    );
  }
}

/// Tipo de documento, empresa y cliente en una sola tarjeta: dos controles segmentados y un campo tocable.
class DatosPedido extends StatelessWidget {
  final String tipo;
  final ValueChanged<String> onTipo;
  final List<int> empresas;
  final int? codEmpresa;
  final ValueChanged<int> onEmpresa;
  final String? cliente;
  final String? detalleCliente;
  final VoidCallback? onCliente;
  const DatosPedido({
    super.key,
    required this.tipo,
    required this.onTipo,
    required this.empresas,
    required this.codEmpresa,
    required this.onEmpresa,
    required this.cliente,
    required this.detalleCliente,
    required this.onCliente,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const alto = WidgetStatePropertyAll(Size(0, 44));
    final esOrden = tipo == 'OV';
    final campoTipo = _Campo(
      etiqueta: 'Tipo de documento',
      ayuda:
          esOrden
              ? 'Descuenta stock en SAP apenas se crea.'
              : 'No descuenta stock. Genera un PDF para el cliente.',
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        style: const ButtonStyle(minimumSize: alto),
        segments: const [
          ButtonSegment(value: 'OF', label: Text('Oferta/Proforma')),
          ButtonSegment(value: 'OV', label: Text('Orden de venta')),
        ],
        selected: {tipo},
        onSelectionChanged: (s) => onTipo(s.first),
      ),
    );
    final campoEmpresa =
        empresas.length > 1
            ? _Campo(
              etiqueta: 'Empresa',
              ayuda: 'Un pedido es de una sola empresa.',
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                emptySelectionAllowed: true,
                style: const ButtonStyle(minimumSize: alto),
                segments: [
                  for (final e in empresas)
                    ButtonSegment(value: e, label: Text(nombreEmpresa(e))),
                ],
                selected: {if (codEmpresa != null) codEmpresa!},
                onSelectionChanged: (s) {
                  if (s.isNotEmpty) onEmpresa(s.first);
                },
              ),
            )
            : null;
    final campoCliente = _Campo(
      etiqueta: 'Cliente',
      child: Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Esquina.media),
          side: BorderSide(
            color: cliente != null ? cs.outlineVariant : cs.primary,
            width: cliente != null ? 1 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Esquina.media),
          onTap: onCliente,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Esp.m,
                vertical: Esp.s,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                    foregroundColor: cs.primary,
                    child:
                        cliente == null
                            ? const Icon(Icons.person_search_rounded, size: 20)
                            : Text(
                              cliente!.isEmpty
                                  ? '?'
                                  : cliente![0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                  ),
                  const SizedBox(width: Esp.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cliente ??
                              (onCliente == null
                                  ? 'Elige primero la empresa'
                                  : 'Elegir cliente'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color:
                                cliente != null || onCliente == null
                                    ? cs.onSurface
                                    : cs.primary,
                          ),
                        ),
                        if (detalleCliente != null)
                          Text(
                            detalleCliente!,
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (onCliente != null) ...[
                    const SizedBox(width: Esp.s),
                    if (cliente != null)
                      Text(
                        'Cambiar',
                        style: TextStyle(
                          color: cs.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Icon(Icons.chevron_right_rounded, color: cs.primary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final dosColumnas = box.maxWidth >= 600 && campoEmpresa != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (dosColumnas)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: campoTipo),
                  const SizedBox(width: Esp.xl),
                  Expanded(child: campoEmpresa),
                ],
              )
            else ...[
              campoTipo,
              if (campoEmpresa != null) ...[
                const SizedBox(height: Esp.l),
                campoEmpresa,
              ],
            ],
            const SizedBox(height: Esp.l),
            campoCliente,
          ],
        );
      },
    );
  }
}

/// Un campo con su rótulo siempre visible arriba y una línea de ayuda opcional abajo.
class _Campo extends StatelessWidget {
  final String etiqueta;
  final String? ayuda;
  final Widget child;
  const _Campo({required this.etiqueta, required this.child, this.ayuda});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: TextStyle(
            color: cs.onSurfaceVariant,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Esp.xs),
        child,
        if (ayuda != null) ...[
          const SizedBox(height: Esp.xs),
          Text(
            ayuda!,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
          ),
        ],
      ],
    );
  }
}

/// Al modificar una oferta el tipo, la empresa y el cliente ya no cambian: se muestran en una franja, sin controles apagados.
class CabeceraEdicion extends StatelessWidget {
  final String empresa;
  final Color colorEmpresa;
  final String cliente;
  final String codCliente;
  final String? ciudad;
  const CabeceraEdicion({
    super.key,
    required this.empresa,
    required this.colorEmpresa,
    required this.cliente,
    required this.codCliente,
    this.ciudad,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: Esp.m),
      padding: const EdgeInsets.symmetric(horizontal: Esp.l, vertical: Esp.m),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Wrap(
        spacing: Esp.m,
        runSpacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Chip(
            icono: Icons.request_quote_rounded,
            texto: 'Oferta de venta',
            color: Colors.blue.shade700,
          ),
          _Chip(
            icono: Icons.apartment_rounded,
            texto: empresa,
            color: colorEmpresa,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_rounded, size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                cliente,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                '  $codCliente',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
              ),
            ],
          ),
          if (ciudad != null)
            _Chip(
              icono: Icons.location_on_rounded,
              texto: ciudad!,
              color: cs.tertiary,
            ),
        ],
      ),
    );
  }
}

class VacioPedido extends StatelessWidget {
  final IconData icono;
  final String texto;
  const VacioPedido({super.key, required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icono, size: 28, color: cs.outline),
        const SizedBox(width: Esp.m),
        Expanded(
          child: Text(texto, style: TextStyle(color: cs.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// El total y el botón de enviar, siempre a la vista (columna derecha).
class ResumenPedido extends StatelessWidget {
  final CarritoVentaState estado;
  final bool enviando;
  final VoidCallback onEnviar;
  const ResumenPedido({
    super.key,
    required this.estado,
    required this.enviando,
    required this.onEnviar,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tipo = estado.enEdicion ? 'OF' : estado.tipoDoc;
    final color =
        tipo == 'OV' ? Colors.deepOrange.shade700 : Colors.blue.shade700;
    return Card(
      elevation: 0,
      shape: contornoSuperficie(cs, color: color.withValues(alpha: 0.5)),
      color: color.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(Esp.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  tipo == 'OV'
                      ? Icons.shopping_bag_rounded
                      : Icons.request_quote_rounded,
                  color: color,
                ),
                const SizedBox(width: Esp.s),
                Text(
                  nombreTipoDoc(tipo),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const Divider(height: Esp.xl),
            _Fila(
              'Empresa',
              estado.codEmpresa == null
                  ? '—'
                  : nombreEmpresa(estado.codEmpresa!),
            ),
            _Fila(
              'Cliente',
              estado.enEdicion
                  ? estado.oferta!.datoCliente
                  : (estado.cliente?.datoCliente ?? '—'),
            ),
            _Fila('Artículos', '${estado.lineas.length}'),
            const Divider(height: Esp.xl),
            Text('Total', style: TextStyle(color: cs.onSurfaceVariant)),
            Text(
              FormatoMoneda.bs(estado.total),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              'Precio venta: incluye impuestos.',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
            ),
            const SizedBox(height: Esp.l),
            _BotonEnviar(
              estado: estado,
              enviando: enviando,
              onEnviar: onEnviar,
            ),
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final String etiqueta;
  final String valor;
  const _Fila(this.etiqueta, this.valor);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Text(
          etiqueta,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: Esp.m),
        Expanded(
          child: Text(
            valor,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _BotonEnviar extends StatelessWidget {
  final CarritoVentaState estado;
  final bool enviando;
  final VoidCallback onEnviar;
  const _BotonEnviar({
    required this.estado,
    required this.enviando,
    required this.onEnviar,
  });

  @override
  Widget build(BuildContext context) {
    final tipo = estado.enEdicion ? 'OF' : estado.tipoDoc;
    final listo = !estado.vacio && (estado.enEdicion || estado.cliente != null);
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      onPressed: enviando || !listo ? null : onEnviar,
      icon:
          enviando
              ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.send_rounded),
      label: Text(
        estado.enEdicion
            ? 'Guardar cambios'
            : (tipo == 'OV' ? 'Crear orden de venta' : 'Crear oferta'),
      ),
    );
  }
}

/// Total y botón abajo, para pantallas angostas.
class BarraEnvio extends StatelessWidget {
  final CarritoVentaState estado;
  final bool enviando;
  final VoidCallback onEnviar;
  const BarraEnvio({
    super.key,
    required this.estado,
    required this.enviando,
    required this.onEnviar,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = estado.lineas.length;
    return Material(
      elevation: 8,
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$n ${n == 1 ? 'artículo' : 'artículos'}',
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      FormatoMoneda.bs(estado.total),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _BotonEnviar(
                estado: estado,
                enviando: enviando,
                onEnviar: onEnviar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Encabezado de la tabla de líneas (solo escritorio); coincide con `LineaPedidoCard(ancho: true)`.
class CabeceraLineas extends StatelessWidget {
  const CabeceraLineas({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final e = TextStyle(
      fontWeight: FontWeight.w700,
      color: cs.onSurfaceVariant,
      fontSize: 12.5,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: Esp.s),
      padding: const EdgeInsets.symmetric(horizontal: Esp.l, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      child: Row(
        children: [
          Expanded(child: Text('Artículo', style: e)),
          const SizedBox(width: Esp.m),
          SizedBox(
            width: 140,
            child: Text('Cantidad', style: e, textAlign: TextAlign.center),
          ),
          const SizedBox(width: Esp.m),
          SizedBox(width: 120, child: Text('Precio venta', style: e)),
          const SizedBox(width: Esp.m),
          SizedBox(
            width: 110,
            child: Text('Subtotal', style: e, textAlign: TextAlign.end),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// Una línea del pedido: artículo, almacén, lista, cantidad, precio y subtotal.
/// Con `ancho` es una fila de tabla; sin él, una tarjeta para celular.
class LineaPedidoCard extends ConsumerStatefulWidget {
  final VentaPedidoDetalleEntity linea;
  final bool precioEditable;
  final bool esOrden;
  final Color color;
  final bool ancho;
  const LineaPedidoCard({
    super.key,
    required this.linea,
    required this.precioEditable,
    required this.esOrden,
    required this.color,
    this.ancho = false,
  });

  @override
  ConsumerState<LineaPedidoCard> createState() => _LineaPedidoCardState();
}

class _LineaPedidoCardState extends ConsumerState<LineaPedidoCard> {
  late final _cantidad = TextEditingController(
    text: '${widget.linea.cantidad}',
  );
  late final _precio = TextEditingController(
    text: widget.linea.precio.toStringAsFixed(2),
  );

  @override
  void didUpdateWidget(LineaPedidoCard old) {
    super.didUpdateWidget(old);
    // Si el artículo se volvió a agregar desde el selector, se refleja aquí.
    if (widget.linea.cantidad != (int.tryParse(_cantidad.text) ?? -1)) {
      _cantidad.text = '${widget.linea.cantidad}';
    }
    if (widget.linea.precio != (double.tryParse(_precio.text) ?? -1)) {
      _precio.text = widget.linea.precio.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _precio.dispose();
    super.dispose();
  }

  Widget _stepper(CarritoVentaNotifier carrito, int? tope) {
    final l = widget.linea;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed:
              l.cantidad > 1
                  ? () =>
                      carrito.cambiar(l.codArticulo, cantidad: l.cantidad - 1)
                  : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 60,
          child: TextField(
            controller: _cantidad,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
            ),
            onChanged: (t) {
              var n = int.tryParse(t) ?? 0;
              if (tope != null && n > tope) {
                n = tope;
                _cantidad.text = '$n';
              }
              carrito.cambiar(l.codArticulo, cantidad: n);
            },
          ),
        ),
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed:
              tope != null && l.cantidad >= tope
                  ? null
                  : () =>
                      carrito.cambiar(l.codArticulo, cantidad: l.cantidad + 1),
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    );
  }

  Widget _campoPrecio(CarritoVentaNotifier carrito, {required bool etiqueta}) {
    final l = widget.linea;
    return TextField(
      controller: _precio,
      enabled: widget.precioEditable,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      decoration: InputDecoration(
        labelText: etiqueta ? 'Precio venta' : null,
        isDense: true,
        prefixIcon: Icon(
          widget.precioEditable
              ? Icons.edit_rounded
              : Icons.lock_outline_rounded,
          size: 16,
        ),
        border: const OutlineInputBorder(),
      ),
      onChanged:
          (t) =>
              carrito.cambiar(l.codArticulo, precio: double.tryParse(t) ?? 0),
    );
  }

  Future<void> _cambiarAlmacen() async {
    final codEmpresa = ref.read(carritoVentaProvider).codEmpresa;
    if (codEmpresa == null) return;
    final x = await elegirAlmacenLinea(
      context,
      ref,
      codEmpresa: codEmpresa,
      linea: widget.linea,
    );
    if (x == null || !mounted) return;
    ref
        .read(carritoVentaProvider.notifier)
        .cambiarAlmacen(widget.linea.codArticulo, x);
  }

  List<Widget> _chips(ColorScheme cs, bool sobra) {
    final l = widget.linea;
    return [
      _Chip(
        icono: Icons.warehouse_rounded,
        texto: l.almacen.isEmpty ? 'Almacén ${l.codAlmacenSap}' : l.almacen,
        color: Colors.brown.shade600,
        onTap: widget.precioEditable ? _cambiarAlmacen : null,
      ),
      _Chip(
        icono: Icons.sell_rounded,
        texto: etiquetaLista(l.listaPrecio),
        color: Colors.indigo.shade600,
      ),
      if (sobra)
        _Chip(
          icono: Icons.warning_amber_rounded,
          texto: 'Quedan ${l.disponibleNeto}',
          color: widget.esOrden ? cs.error : Colors.amber.shade800,
        ),
    ];
  }

  Widget _articulo(ColorScheme cs) {
    final l = widget.linea;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.datoArt.isEmpty ? l.codArticulo : l.datoArt,
          style: const TextStyle(fontWeight: FontWeight.w700),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          l.codArticulo,
          style: TextStyle(color: cs.primary, fontSize: 12.5),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.linea;
    final cs = Theme.of(context).colorScheme;
    final carrito = ref.read(carritoVentaProvider.notifier);
    // Sin dato de stock (0) no hay tope; con dato, no se pide más de lo que queda.
    final tope = l.disponibleNeto > 0 ? l.disponibleNeto : null;
    final sobra = tope != null && l.cantidad > tope;
    final borrar = IconButton(
      tooltip: 'Quitar',
      icon: Icon(Icons.delete_outline_rounded, color: cs.error),
      onPressed: () => carrito.quitar(l.codArticulo),
    );

    if (widget.ancho) {
      return Container(
        margin: const EdgeInsets.only(bottom: Esp.s),
        padding: const EdgeInsets.symmetric(horizontal: Esp.l, vertical: Esp.m),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(Esquina.media),
          border: Border.all(
            color: sobra && widget.esOrden ? cs.error : cs.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _articulo(cs),
                  const SizedBox(height: Esp.s),
                  Wrap(
                    spacing: Esp.xs,
                    runSpacing: Esp.xs,
                    children: _chips(cs, sobra),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Esp.m),
            SizedBox(width: 140, child: Center(child: _stepper(carrito, tope))),
            const SizedBox(width: Esp.m),
            SizedBox(width: 120, child: _campoPrecio(carrito, etiqueta: false)),
            const SizedBox(width: Esp.m),
            SizedBox(
              width: 110,
              child: Text(
                FormatoMoneda.bs(l.subtotal),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: widget.color,
                ),
              ),
            ),
            SizedBox(width: 48, child: borrar),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: Esp.s),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(
          color: sobra && widget.esOrden ? cs.error : cs.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: widget.color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(Esp.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Expanded(child: _articulo(cs)), borrar],
                    ),
                    const SizedBox(height: Esp.xs),
                    Wrap(
                      spacing: Esp.xs,
                      runSpacing: Esp.xs,
                      children: _chips(cs, sobra),
                    ),
                    const SizedBox(height: Esp.m),
                    Wrap(
                      spacing: Esp.m,
                      runSpacing: Esp.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _stepper(carrito, tope),
                        SizedBox(
                          width: 140,
                          child: _campoPrecio(carrito, etiqueta: true),
                        ),
                        Text(
                          FormatoMoneda.bs(l.subtotal),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: widget.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icono;
  final String texto;
  final Color color;

  /// Si lo trae, el chip se toca para cambiar el dato.
  final VoidCallback? onTap;
  const _Chip({
    required this.icono,
    required this.texto,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(Esquina.pastilla),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Esquina.pastilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.edit_rounded, size: 12, color: color),
          ],
        ],
      ),
    ),
  );
}

/// Busca un cliente de SAP por código, nombre o NIT.
class SelectorCliente extends ConsumerStatefulWidget {
  final int codEmpresa;
  const SelectorCliente({super.key, required this.codEmpresa});

  @override
  ConsumerState<SelectorCliente> createState() => _SelectorClienteState();
}

class _SelectorClienteState extends ConsumerState<SelectorCliente> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final clientes = ref.watch(clientesVentaProvider(widget.codEmpresa));
    final cs = Theme.of(context).colorScheme;
    final color = colorEmpresa(widget.codEmpresa);
    final tam = MediaQuery.sizeOf(context);

    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: EdgeInsets.all(tam.width < 640 ? Esp.m : Esp.xl),
      child: SizedBox(
        width: 520,
        height: tam.height * 0.8,
        child: Column(
          children: [
            Container(
              color: color.withValues(alpha: 0.12),
              padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.person_search_rounded),
                  ),
                  const SizedBox(width: Esp.m),
                  Expanded(
                    child: Text(
                      'Cliente · ${nombreEmpresa(widget.codEmpresa)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Esp.m),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Código, nombre o NIT',
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Esquina.media),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (t) => setState(() => _q = t.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: clientes.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (e, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Esp.xl),
                        child: Text(textoParaUsuario(e)),
                      ),
                    ),
                data: (lista) {
                  final vistos =
                      lista
                          .where((c) {
                            if (c.esVigente == 'N') return false;
                            if (_q.isEmpty) return true;
                            return '${c.codCliente} ${c.datoCliente} ${c.razonSocial} ${c.nit}'
                                .toLowerCase()
                                .contains(_q);
                          })
                          .take(80)
                          .toList();
                  if (vistos.isEmpty) {
                    return const Center(child: Text('Sin resultados.'));
                  }
                  return ListView.builder(
                    itemCount: vistos.length,
                    itemBuilder: (_, i) {
                      final c = vistos[i];
                      final nombre =
                          c.datoCliente.isEmpty ? c.razonSocial : c.datoCliente;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.14),
                          foregroundColor: color,
                          child: Text(
                            nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
                          ),
                        ),
                        title: Text(
                          nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${c.codCliente} · NIT ${c.nit}'
                          '${c.datoCiudad.isEmpty ? '' : ' · ${c.datoCiudad}'}'
                          '${c.razonSocial.isEmpty || c.razonSocial == c.datoCliente ? '' : '\n${c.razonSocial}'}',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
