import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/rango_fechas.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/carrito_venta_screen.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

final _dia = DateFormat('dd/MM/yyyy');
final _diaHora = DateFormat('dd/MM/yyyy HH:mm');

String _fecha(String texto) {
  final f = DateTime.tryParse(texto);
  return f == null ? texto : _dia.format(f);
}

String _fechaHora(String texto) {
  final f = DateTime.tryParse(texto);
  return f == null ? texto : _diaHora.format(f);
}

/// Los pedidos del usuario en un rango de fechas y lo que sigue con cada uno:
/// la oferta se imprime, se modifica o se aprueba (crea la orden); lo que quedó
/// a medias se reenvía. En escritorio es una tabla con el detalle desplegable;
/// en celular, tarjetas.
class MisPedidosScreen extends ConsumerStatefulWidget {
  const MisPedidosScreen({super.key});

  @override
  ConsumerState<MisPedidosScreen> createState() => _MisPedidosState();
}

class _MisPedidosState extends ConsumerState<MisPedidosScreen> {
  late RangoPedidos _rango = _mesActual();
  String _tipo = ''; // '' = todos, 'OF', 'OV'
  BigInt? _ocupado;

  static RangoPedidos _mesActual() {
    final h = DateTime.now();
    return (
      desde: DateTime(h.year, h.month, 1),
      hasta: DateTime(h.year, h.month, h.day),
    );
  }

  Future<void> _elegirRango() async {
    final r = await pedirRangoDeFechas(
      context,
      titulo: 'Rango de fechas',
      explicacion: 'Pedidos creados entre estas fechas.',
      desde: _rango.desde,
      hasta: _rango.hasta,
      textoAceptar: 'Aplicar',
      iconoAceptar: Icons.filter_alt_rounded,
    );
    if (r == null) return;
    setState(
      () =>
          _rango = (
            desde: DateTime(r.desde.year, r.desde.month, r.desde.day),
            hasta: DateTime(r.hasta.year, r.hasta.month, r.hasta.day),
          ),
    );
  }

  void _atajo(RangoPedidos r) => setState(() => _rango = r);

  Future<void> _correr(
    VentaPedidoEntity p,
    Future<String> Function() accion,
  ) async {
    setState(() => _ocupado = p.idPedido);
    try {
      final mensaje = await accion();
      if (mounted) mostrarAviso(context, mensaje);
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    } finally {
      ref.invalidate(misPedidosProvider);
      ref.invalidate(detallePedidoProvider);
      if (mounted) setState(() => _ocupado = null);
    }
  }

  Future<void> _aprobar(VentaPedidoEntity p) async {
    final ok = await confirmar(
      context,
      titulo: 'Generar la orden de venta',
      detalle:
          'Confirma que el cliente dio el visto bueno a la oferta N° ${p.docNumSap}. '
          'SAP crea la orden con las mismas líneas, cierra la oferta y descuenta el stock. '
          'Ya no se podrá modificar la oferta.',
      textoConfirmar: 'Generar orden',
    );
    if (!ok) return;
    await _correr(p, () async {
      final r = await ref
          .read(ventaPedidoRepositoryProvider)
          .aprobar(p.idPedido);
      return 'Orden de venta N° ${r.docNumSap} creada.';
    });
  }

  Future<void> _reenviar(VentaPedidoEntity p) => _correr(p, () async {
    final r = await ref
        .read(ventaPedidoRepositoryProvider)
        .reenviar(p.idPedido);
    return 'Documento N° ${r.docNumSap} creado en SAP.';
  });

  Future<void> _modificar(VentaPedidoEntity p) async {
    final carrito = ref.read(carritoVentaProvider);
    if (!carrito.vacio || carrito.cliente != null) {
      final ok = await confirmar(
        context,
        titulo: 'Hay un pedido sin enviar',
        detalle:
            'Para modificar la oferta se descarta el pedido que estás armando.',
        textoConfirmar: 'Descartar y continuar',
        destructiva: true,
      );
      if (!ok) return;
    }
    setState(() => _ocupado = p.idPedido);
    try {
      final lineas = await ref
          .read(ventaPedidoRepositoryProvider)
          .detalle(p.idPedido);
      ref.read(carritoVentaProvider.notifier).editarOferta(p, lineas);
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CarritoVentaScreen()));
      ref.invalidate(misPedidosProvider);
      ref.invalidate(detallePedidoProvider);
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedidos = ref.watch(misPedidosProvider(_rango));
    final cs = Theme.of(context).colorScheme;
    final acciones = _Acciones(
      pdf: (p) => verPdfOferta(context, ref, p.idPedido, p.docNumSap),
      modificar: _modificar,
      aprobar: _aprobar,
      reenviar: _reenviar,
    );

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Mis pedidos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(misPedidosProvider);
              ref.invalidate(detallePedidoProvider);
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final tabla = box.maxWidth >= anchoEscritorio;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                children: [
                  _Filtros(
                    rango: _rango,
                    tipo: _tipo,
                    onRango: _elegirRango,
                    onAtajo: _atajo,
                    onTipo: (t) => setState(() => _tipo = t),
                    mesActual: _mesActual,
                  ),
                  Expanded(
                    child: pedidos.when(
                      loading:
                          () =>
                              const Center(child: CircularProgressIndicator()),
                      error:
                          (e, _) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(Esp.xl),
                              child: Text(textoParaUsuario(e)),
                            ),
                          ),
                      data: (todos) {
                        final ofertas = {
                          for (final p in todos)
                            if (p.esOferta) p.idPedido,
                        };
                        // La orden creada desde una oferta va en la fila de su oferta.
                        final lista =
                            _tipo.isEmpty
                                ? todos
                                    .where(
                                      (p) =>
                                          p.esOferta ||
                                          !ofertas.contains(p.idPedidoBase),
                                    )
                                    .toList()
                                : todos
                                    .where((p) => p.tipoDoc == _tipo)
                                    .toList();
                        if (lista.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_rounded,
                                  size: 56,
                                  color: cs.outline,
                                ),
                                const SizedBox(height: Esp.m),
                                Text(
                                  'No hay pedidos en este rango.',
                                  style: TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          );
                        }
                        return tabla
                            ? _Tabla(
                              pedidos: lista,
                              ocupado: _ocupado,
                              acciones: acciones,
                            )
                            : _Tarjetas(
                              pedidos: lista,
                              ocupado: _ocupado,
                              acciones: acciones,
                            );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Acciones {
  final void Function(VentaPedidoEntity) pdf;
  final void Function(VentaPedidoEntity) modificar;
  final void Function(VentaPedidoEntity) aprobar;
  final void Function(VentaPedidoEntity) reenviar;
  const _Acciones({
    required this.pdf,
    required this.modificar,
    required this.aprobar,
    required this.reenviar,
  });
}

(Color, IconData) _estadoVisual(ColorScheme cs, String estado) =>
    switch (estado) {
      'ENV' => (Colors.green.shade700, Icons.check_circle_rounded),
      'ERR' => (cs.error, Icons.error_rounded),
      'PEN' => (Colors.amber.shade800, Icons.schedule_rounded),
      _ => (cs.onSurfaceVariant, Icons.edit_note_rounded),
    };

/// Oferta que ya generó su orden de venta: una sola fila para las dos.
bool _conOrden(VentaPedidoEntity p) => p.esOferta && p.idPedidoOrden != null;

Color _colorTipo(VentaPedidoEntity p) =>
    p.esOferta ? Colors.blue.shade700 : Colors.deepOrange.shade700;

class _Filtros extends StatelessWidget {
  final RangoPedidos rango;
  final String tipo;
  final VoidCallback onRango;
  final void Function(RangoPedidos) onAtajo;
  final void Function(String) onTipo;
  final RangoPedidos Function() mesActual;
  const _Filtros({
    required this.rango,
    required this.tipo,
    required this.onRango,
    required this.onAtajo,
    required this.onTipo,
    required this.mesActual,
  });

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now();
    final hoy = DateTime(h.year, h.month, h.day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Esp.m, Esp.m, Esp.m, Esp.s),
      child: Wrap(
        spacing: Esp.s,
        runSpacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.tonalIcon(
            onPressed: onRango,
            icon: const Icon(Icons.date_range_rounded, size: 18),
            label: Text(
              '${_dia.format(rango.desde)} – ${_dia.format(rango.hasta)}',
            ),
          ),
          ActionChip(
            label: const Text('Hoy'),
            onPressed: () => onAtajo((desde: hoy, hasta: hoy)),
          ),
          ActionChip(
            label: const Text('Esta semana'),
            onPressed:
                () => onAtajo((
                  desde: hoy.subtract(Duration(days: hoy.weekday - 1)),
                  hasta: hoy,
                )),
          ),
          ActionChip(
            label: const Text('Este mes'),
            onPressed: () => onAtajo(mesActual()),
          ),
          const SizedBox(width: Esp.m),
          for (final (valor, texto, icono) in const [
            ('', 'Todos', Icons.all_inbox_rounded),
            ('OF', 'Ofertas', Icons.request_quote_rounded),
            ('OV', 'Órdenes', Icons.shopping_bag_rounded),
          ])
            ChoiceChip(
              avatar: Icon(icono, size: 16),
              label: Text(texto),
              selected: tipo == valor,
              showCheckmark: false,
              onSelected: (_) => onTipo(valor),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- escritorio

/// Anchos relativos de las columnas de la tabla.
const _anchos = <double>[1.7, 1.3, 1.5, 1.1, 2.9, 0.8, 1.7, 1.7, 2.3];

/// Celda con aire a los lados para que las columnas no se toquen.
Widget _celda(int i, Widget w, {Alignment alinear = Alignment.centerLeft}) =>
    Expanded(
      flex: (_anchos[i] * 10).round(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Align(alignment: alinear, child: w),
      ),
    );

class _Tabla extends StatelessWidget {
  final List<VentaPedidoEntity> pedidos;
  final BigInt? ocupado;
  final _Acciones acciones;
  const _Tabla({
    required this.pedidos,
    required this.ocupado,
    required this.acciones,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = pedidos.fold<double>(0, (s, p) => s + p.total);
    TextStyle cab() => TextStyle(
      fontWeight: FontWeight.w700,
      color: cs.onSurfaceVariant,
      fontSize: 12.5,
      letterSpacing: 0.3,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(Esp.l, Esp.xs, Esp.l, Esp.l),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: contornoSuperficie(cs),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              color: cs.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(
                horizontal: Esp.l,
                vertical: 14,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 36),
                  _celda(0, Text('Fecha', style: cab())),
                  _celda(1, Text('Tipo', style: cab())),
                  _celda(2, Text('N° SAP', style: cab())),
                  _celda(3, Text('Empresa', style: cab())),
                  _celda(4, Text('Cliente', style: cab())),
                  _celda(
                    5,
                    Text('Líneas', style: cab()),
                    alinear: Alignment.center,
                  ),
                  _celda(
                    6,
                    Text('Total', style: cab()),
                    alinear: Alignment.centerRight,
                  ),
                  _celda(7, Text('Estado', style: cab())),
                  _celda(
                    8,
                    Text('Acciones', style: cab()),
                    alinear: Alignment.centerRight,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: cs.outlineVariant),
            Expanded(
              child: ListView.separated(
                itemCount: pedidos.length,
                separatorBuilder:
                    (_, _) => Divider(
                      height: 1,
                      indent: Esp.l,
                      endIndent: Esp.l,
                      color: cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                itemBuilder:
                    (_, i) => _FilaTabla(
                      pedido: pedidos[i],
                      ocupado: ocupado == pedidos[i].idPedido,
                      acciones: acciones,
                    ),
              ),
            ),
            Divider(height: 1, color: cs.outlineVariant),
            Container(
              color: cs.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(
                horizontal: Esp.xl,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: Esp.s),
                  Text(
                    '${pedidos.length} ${pedidos.length == 1 ? 'pedido' : 'pedidos'}',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const Spacer(),
                  Text(
                    'Total   ',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  Text(
                    FormatoMoneda.bs(total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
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

class _FilaTabla extends ConsumerStatefulWidget {
  final VentaPedidoEntity pedido;
  final bool ocupado;
  final _Acciones acciones;
  const _FilaTabla({
    required this.pedido,
    required this.ocupado,
    required this.acciones,
  });

  @override
  ConsumerState<_FilaTabla> createState() => _FilaTablaState();
}

class _FilaTablaState extends ConsumerState<_FilaTabla> {
  bool _abierta = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = widget.pedido;
    final color = _colorTipo(p);
    final empresa = colorEmpresa(p.codEmpresa);
    final (colorEstado, iconoEstado) = _estadoVisual(cs, p.estado);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _abierta = !_abierta),
          child: Container(
            color: _abierta ? color.withValues(alpha: 0.05) : null,
            padding: const EdgeInsets.symmetric(
              horizontal: Esp.l,
              vertical: Esp.l,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Icon(
                    _abierta
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                _celda(
                  0,
                  Text(
                    _fechaHora(p.fecha),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
                _celda(
                  1,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Pastilla(
                        texto: p.esOferta ? 'Oferta' : 'Orden',
                        color: color,
                        icono:
                            p.esOferta
                                ? Icons.request_quote_rounded
                                : Icons.shopping_bag_rounded,
                      ),
                      if (!p.esOferta && p.idPedidoBase == null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Sin oferta',
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                      if (_conOrden(p)) ...[
                        const SizedBox(height: 4),
                        _Pastilla(
                          texto: 'Orden',
                          color: Colors.deepOrange.shade700,
                          icono: Icons.shopping_bag_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
                _celda(
                  2,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        p.docNumSap?.toString() ?? '—',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      if (_conOrden(p)) ...[
                        const SizedBox(height: 10),
                        Text(
                          p.docNumOrden?.toString() ?? '—',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.deepOrange.shade700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _celda(
                  3,
                  _Pastilla(
                    texto: nombreEmpresa(p.codEmpresa),
                    color: empresa,
                    icono: Icons.apartment_rounded,
                  ),
                ),
                _celda(
                  4,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        p.datoCliente,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (p.razonSocial.isNotEmpty)
                        Text(
                          p.razonSocial,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                _celda(5, Text('${p.cantLineas}'), alinear: Alignment.center),
                _celda(
                  6,
                  Text(
                    FormatoMoneda.bs(p.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  alinear: Alignment.centerRight,
                ),
                _celda(
                  7,
                  _Pastilla(
                    texto: nombreEstado(p.estado),
                    color: colorEstado,
                    icono: iconoEstado,
                  ),
                ),
                _celda(
                  8,
                  widget.ocupado
                      ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: _iconos(p),
                      ),
                  alinear: Alignment.centerRight,
                ),
              ],
            ),
          ),
        ),
        if (_abierta) _DetallePedido(pedido: p, ancho: true),
      ],
    );
  }

  List<Widget> _iconos(VentaPedidoEntity p) {
    final a = widget.acciones;
    Widget sep(Widget w) =>
        Padding(padding: const EdgeInsets.only(left: Esp.s), child: w);
    return [
      if (p.ofertaAbierta) ...[
        sep(
          IconButton.filledTonal(
            tooltip: 'PDF',
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
            onPressed: () => a.pdf(p),
          ),
        ),
        sep(
          IconButton.filledTonal(
            tooltip: 'Modificar',
            icon: const Icon(Icons.edit_rounded, size: 20),
            onPressed: () => a.modificar(p),
          ),
        ),
        sep(
          IconButton.filled(
            tooltip: 'Cliente aprobó: generar orden',
            icon: const Icon(Icons.thumb_up_rounded, size: 20),
            onPressed: () => a.aprobar(p),
          ),
        ),
      ],
      if (p.pendienteDeEnvio)
        sep(
          IconButton.filled(
            tooltip: 'Reenviar a SAP',
            icon: const Icon(Icons.replay_rounded, size: 20),
            onPressed: () => a.reenviar(p),
          ),
        ),
    ];
  }
}

class _Pastilla extends StatelessWidget {
  final String texto;
  final Color color;
  final IconData icono;
  const _Pastilla({
    required this.texto,
    required this.color,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(Esquina.pastilla),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Las líneas del pedido, el mensaje de SAP si falló y las observaciones.
class _DetallePedido extends ConsumerWidget {
  final VentaPedidoEntity pedido;
  final bool ancho;
  const _DetallePedido({required this.pedido, required this.ancho});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final lineas = ref.watch(detallePedidoProvider(pedido.idPedido));
    final p = pedido;

    return Container(
      color: cs.surfaceContainerLow,
      padding: EdgeInsets.fromLTRB(
        ancho ? 52 : Esp.m,
        Esp.s,
        ancho ? Esp.xl : Esp.m,
        Esp.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Fases(pedido: p, ancho: ancho),
          const SizedBox(height: Esp.m),
          if (p.estado == 'ERR' && (p.mensajeSap ?? '').isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: Esp.s),
              padding: const EdgeInsets.all(Esp.s),
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(Esquina.chica),
              ),
              child: Text(
                p.mensajeSap!,
                style: TextStyle(color: cs.error, fontSize: 12.5),
              ),
            ),
          lineas.when(
            loading:
                () => const Padding(
                  padding: EdgeInsets.all(Esp.m),
                  child: LinearProgressIndicator(),
                ),
            error:
                (e, _) => Text(
                  textoParaUsuario(e),
                  style: TextStyle(color: cs.error),
                ),
            data: (ls) {
              if (ls.isEmpty) return const Text('Sin líneas.');
              if (!ancho) {
                return Column(
                  children: [
                    for (final l in ls)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.datoArt.isEmpty
                                        ? l.codArticulo
                                        : l.datoArt,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${l.codArticulo} · ${l.almacen.isEmpty ? 'Alm. ${l.codAlmacenSap}' : l.almacen} · ${etiquetaLista(l.listaPrecio)}',
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '${l.cantidad} × ${FormatoMoneda.bs(l.precio)}',
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              FormatoMoneda.bs(l.subtotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              }
              TextStyle cab() => TextStyle(
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
                fontSize: 12,
              );
              Widget c(int flex, Widget w) => Expanded(flex: flex, child: w);
              return Container(
                padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.l, Esp.s),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(Esquina.media),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: Esp.s),
                      child: Row(
                        children: [
                          c(22, Text('Código', style: cab())),
                          c(38, Text('Descripción', style: cab())),
                          c(22, Text('Almacén', style: cab())),
                          c(
                            8,
                            Text(
                              'Lista',
                              style: cab(),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          c(
                            9,
                            Text(
                              'Cant.',
                              style: cab(),
                              textAlign: TextAlign.end,
                            ),
                          ),
                          c(
                            15,
                            Text(
                              'Precio venta',
                              style: cab(),
                              textAlign: TextAlign.end,
                            ),
                          ),
                          c(
                            14,
                            Text(
                              'Subtotal',
                              style: cab(),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: cs.outlineVariant),
                    for (final l in ls)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          children: [
                            c(
                              22,
                              Text(
                                l.codArticulo,
                                style: TextStyle(
                                  color: cs.primary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            c(
                              38,
                              Text(
                                l.datoArt,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            c(
                              22,
                              Text(
                                l.almacen.isEmpty ? l.codAlmacenSap : l.almacen,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            c(
                              8,
                              Text(
                                etiquetaLista(l.listaPrecio),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            c(
                              9,
                              Text(
                                '${l.cantidad}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            c(
                              15,
                              Text(
                                FormatoMoneda.monto.format(l.precio),
                                textAlign: TextAlign.end,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            c(
                              14,
                              Text(
                                FormatoMoneda.monto.format(l.subtotal),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          if (p.obs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Esp.s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notes_rounded,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      p.obs,
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------- fases

enum _EstadoFase { hecha, error, pendiente, omitida }

class _DatosFase {
  final String titulo;
  final String estado;
  final int? numero;
  final _EstadoFase tipo;

  /// Texto de ayuda al pasar el cursor.
  final String detalle;

  /// Enlace que se abre al tocar la fase (vacío: no es un enlace).
  final String url;
  const _DatosFase(
    this.titulo,
    this.estado,
    this.numero,
    this.tipo, [
    this.detalle = '',
    this.url = '',
  ]);
}

/// Trazabilidad del pedido: oferta → orden de venta → factura.
class _Fases extends ConsumerWidget {
  final VentaPedidoEntity pedido;

  /// Escritorio: en fila. Celular: una bajo otra (el detalle va dentro de un IntrinsicHeight, sin LayoutBuilder).
  final bool ancho;
  const _Fases({required this.pedido, required this.ancho});

  /// El documento propio, según su estado de envío.
  _DatosFase _propia(String titulo, String creada) => switch (pedido.estado) {
    'ENV' => _DatosFase(titulo, creada, pedido.docNumSap, _EstadoFase.hecha),
    'ERR' => _DatosFase(titulo, 'Con error', null, _EstadoFase.error),
    'PEN' => _DatosFase(titulo, 'Sin enviar', null, _EstadoFase.pendiente),
    _ => _DatosFase(titulo, 'Borrador', null, _EstadoFase.pendiente),
  };

  /// La orden de venta de este pedido ya está en SAP: ahí se puede ver si se facturó.
  bool get _ordenEnSap =>
      pedido.esOferta
          ? pedido.docNumOrden != null
          : pedido.estado == 'ENV' && pedido.docNumSap != null;

  _DatosFase _factura(AsyncValue<VentaFacturaEntity> f) {
    if (!_ordenEnSap) {
      return const _DatosFase(
        'Factura',
        'Pendiente',
        null,
        _EstadoFase.omitida,
      );
    }
    return f.when(
      loading:
          () => const _DatosFase(
            'Factura',
            'Consultando…',
            null,
            _EstadoFase.omitida,
          ),
      error:
          (e, _) => _DatosFase(
            'Factura',
            'No se pudo consultar',
            null,
            _EstadoFase.pendiente,
            textoParaUsuario(e),
          ),
      data: (v) {
        final docs = v.facturas;
        final nro =
            docs.isEmpty
                ? ''
                : (docs.first.nroFactura.isNotEmpty
                    ? docs.first.nroFactura
                    : '${docs.first.docNum ?? ''}');
        final titulo =
            nro.isEmpty
                ? 'Factura'
                : 'Factura $nro${docs.length > 1 ? ' (+${docs.length - 1})' : ''}';
        final fecha = docs.isEmpty ? '' : _fecha(docs.first.fecha);
        final url = docs.isEmpty ? '' : docs.first.urlDocumento;
        return switch (v.estado) {
          VentaFacturaEntity.facturada => _DatosFase(
            titulo,
            fecha.isEmpty ? 'Facturada' : 'Facturada · $fecha',
            null,
            _EstadoFase.hecha,
            url.isEmpty ? '' : 'Abrir la factura\n$url',
            url,
          ),
          VentaFacturaEntity.enProceso => _DatosFase(
            titulo,
            'En proceso',
            null,
            _EstadoFase.pendiente,
            'Hay factura en SAP pero aún sin documento electrónico.',
          ),
          _ => const _DatosFase(
            'Factura',
            'Sin facturar',
            null,
            _EstadoFase.pendiente,
          ),
        };
      },
    );
  }

  List<_DatosFase> _fases(_DatosFase factura) {
    final p = pedido;
    final _DatosFase oferta;
    final _DatosFase orden;
    if (p.esOferta) {
      oferta =
          p.idPedidoOrden != null
              ? _DatosFase('Oferta', 'Aprobada', p.docNumSap, _EstadoFase.hecha)
              : _propia('Oferta', 'Creada');
      orden =
          p.idPedidoOrden != null
              ? (p.docNumOrden != null
                  ? _DatosFase(
                    'Orden de venta',
                    'Creada',
                    p.docNumOrden,
                    _EstadoFase.hecha,
                  )
                  : const _DatosFase(
                    'Orden de venta',
                    'Con error',
                    null,
                    _EstadoFase.error,
                  ))
              : const _DatosFase(
                'Orden de venta',
                'Pendiente',
                null,
                _EstadoFase.pendiente,
              );
    } else {
      oferta =
          p.idPedidoBase != null
              ? _DatosFase(
                'Oferta',
                'Aprobada',
                p.docNumBase,
                _EstadoFase.hecha,
              )
              : const _DatosFase(
                'Oferta',
                'Sin oferta',
                null,
                _EstadoFase.omitida,
              );
      orden = _propia('Orden de venta', 'Creada');
    }
    return [oferta, orden, factura];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final f =
        _ordenEnSap
            ? ref.watch(facturaPedidoProvider(pedido.idPedido))
            : const AsyncValue<VentaFacturaEntity>.loading();
    final fases = _fases(_factura(f));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Builder(
        builder: (context) {
          if (!ancho) {
            return Column(
              children: [
                for (final f in fases)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Fase(datos: f),
                    ),
                  ),
              ],
            );
          }
          return Row(
            children: [
              for (var i = 0; i < fases.length; i++) ...[
                Expanded(child: _Fase(datos: fases[i])),
                if (i < fases.length - 1)
                  Container(
                    width: 20,
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color:
                        fases[i].tipo == _EstadoFase.hecha &&
                                fases[i + 1].tipo == _EstadoFase.hecha
                            ? Colors.green.shade600
                            : cs.outlineVariant,
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Fase extends StatelessWidget {
  final _DatosFase datos;
  const _Fase({required this.datos});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (icono, color) = switch (datos.tipo) {
      _EstadoFase.hecha => (Icons.check_circle_rounded, Colors.green.shade600),
      _EstadoFase.error => (Icons.error_rounded, cs.error),
      _EstadoFase.pendiente => (
        Icons.radio_button_unchecked_rounded,
        Colors.amber.shade800,
      ),
      _EstadoFase.omitida => (Icons.remove_circle_outline_rounded, cs.outline),
    };
    final enlace = _enlace(datos.url);
    final fase = Tooltip(
      message: datos.detalle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: color, size: 24),
          const SizedBox(width: Esp.s),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  datos.numero == null
                      ? datos.titulo
                      : '${datos.titulo} ${datos.numero}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  datos.estado,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    decoration:
                        enlace == null ? null : TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return enlace == null
        ? fase
        : InkWell(
          onTap: () => launchUrl(enlace, mode: LaunchMode.externalApplication),
          child: fase,
        );
  }

  /// Solo se abren enlaces http(s): el valor viene de SAP.
  static Uri? _enlace(String url) {
    final u = Uri.tryParse(url.trim());
    return u != null && (u.scheme == 'http' || u.scheme == 'https') ? u : null;
  }
}

// -------------------------------------------------------------------- celular

class _Tarjetas extends StatelessWidget {
  final List<VentaPedidoEntity> pedidos;
  final BigInt? ocupado;
  final _Acciones acciones;
  const _Tarjetas({
    required this.pedidos,
    required this.ocupado,
    required this.acciones,
  });

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.l),
    itemCount: pedidos.length,
    separatorBuilder: (_, _) => const SizedBox(height: Esp.s),
    itemBuilder:
        (_, i) => _TarjetaPedido(
          pedido: pedidos[i],
          ocupado: ocupado == pedidos[i].idPedido,
          acciones: acciones,
        ),
  );
}

class _TarjetaPedido extends StatefulWidget {
  final VentaPedidoEntity pedido;
  final bool ocupado;
  final _Acciones acciones;
  const _TarjetaPedido({
    required this.pedido,
    required this.ocupado,
    required this.acciones,
  });

  @override
  State<_TarjetaPedido> createState() => _TarjetaPedidoState();
}

class _TarjetaPedidoState extends State<_TarjetaPedido> {
  bool _detalle = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = widget.pedido;
    final a = widget.acciones;
    final colorTipo = _colorTipo(p);
    final (colorEstado, iconoEstado) = _estadoVisual(cs, p.estado);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: colorTipo),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Esp.m),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: colorTipo.withValues(
                                alpha: 0.14,
                              ),
                              foregroundColor: colorTipo,
                              child: Icon(
                                p.esOferta
                                    ? Icons.request_quote_rounded
                                    : Icons.shopping_bag_rounded,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: Esp.s),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nombreTipoDoc(p.tipoDoc),
                                    style: TextStyle(
                                      color: colorTipo,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (p.docNumSap != null)
                                    Text(
                                      _conOrden(p)
                                          ? 'Oferta N° ${p.docNumSap} · Orden N° ${p.docNumOrden ?? '—'}'
                                          : 'N° ${p.docNumSap}',
                                      style: TextStyle(
                                        color: cs.onSurfaceVariant,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _Pastilla(
                              texto: nombreEstado(p.estado),
                              color: colorEstado,
                              icono: iconoEstado,
                            ),
                          ],
                        ),
                        const SizedBox(height: Esp.s),
                        Row(
                          children: [
                            Icon(
                              Icons.apartment_rounded,
                              size: 16,
                              color: colorEmpresa(p.codEmpresa),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              nombreEmpresa(p.codEmpresa),
                              style: TextStyle(
                                color: colorEmpresa(p.codEmpresa),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: Esp.s),
                            Expanded(
                              child: Text(
                                p.razonSocial.isEmpty
                                    ? p.datoCliente
                                    : '${p.datoCliente} · ${p.razonSocial}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${p.cantLineas} ${p.cantLineas == 1 ? 'línea' : 'líneas'}${p.fecha.isEmpty ? '' : ' · ${_fechaHora(p.fecha)}'}',
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: Esp.xs),
                        Text(
                          FormatoMoneda.bs(p.total),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: colorTipo,
                          ),
                        ),
                        if (widget.ocupado)
                          const Padding(
                            padding: EdgeInsets.only(top: Esp.s),
                            child: LinearProgressIndicator(),
                          )
                        else if (p.ofertaAbierta || p.pendienteDeEnvio)
                          Padding(
                            padding: const EdgeInsets.only(top: Esp.m),
                            child: Wrap(
                              spacing: Esp.s,
                              runSpacing: Esp.s,
                              children: [
                                if (p.ofertaAbierta) ...[
                                  OutlinedButton.icon(
                                    onPressed: () => a.pdf(p),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('PDF'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => a.modificar(p),
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Modificar'),
                                  ),
                                  FilledButton.icon(
                                    onPressed: () => a.aprobar(p),
                                    icon: const Icon(
                                      Icons.thumb_up_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Cliente aprobó'),
                                  ),
                                ],
                                if (p.pendienteDeEnvio)
                                  FilledButton.icon(
                                    onPressed: () => a.reenviar(p),
                                    icon: const Icon(
                                      Icons.replay_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Reenviar a SAP'),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _detalle = !_detalle),
                    child: Container(
                      color: cs.surfaceContainerLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Esp.m,
                        vertical: Esp.s,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.list_alt_rounded,
                            size: 18,
                            color: cs.primary,
                          ),
                          const SizedBox(width: Esp.s),
                          Text(
                            _detalle ? 'Ocultar artículos' : 'Ver artículos',
                            style: TextStyle(
                              color: cs.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            _detalle
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: cs.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_detalle) _DetallePedido(pedido: p, ancho: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
