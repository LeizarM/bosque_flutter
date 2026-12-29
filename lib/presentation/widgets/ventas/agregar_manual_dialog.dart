import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/state/ventas_ciudades_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/ciudad_venta_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Busca en el catálogo local de PRODUCTIVA (solo hay artículos: precio y almacén se escriben a mano).
class SelectorArticuloManual extends ConsumerStatefulWidget {
  const SelectorArticuloManual({super.key});

  @override
  ConsumerState<SelectorArticuloManual> createState() =>
      _SelectorArticuloManualState();
}

class _SelectorArticuloManualState
    extends ConsumerState<SelectorArticuloManual> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = colorEmpresa(codEmpresaManual);
    final articulos = ref.watch(articulosManualProvider(_q.trim()));
    return Column(
      children: [
        Container(
          color: color.withValues(alpha: 0.12),
          padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color,
                foregroundColor: Colors.white,
                child: const Icon(Icons.inventory_2_rounded),
              ),
              const SizedBox(width: Esp.m),
              const Expanded(
                child: Text(
                  'Agregar artículo · PRODPAP',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Cerrar',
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
              hintText: 'Código o descripción',
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Esquina.media),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (t) => setState(() => _q = t),
          ),
        ),
        Expanded(
          child: articulos.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Esp.xl),
                    child: Text(textoParaUsuario(e)),
                  ),
                ),
            data: (lista) {
              if (lista.isEmpty) {
                return const Center(child: Text('Sin resultados.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.l),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const SizedBox(height: Esp.xs),
                itemBuilder:
                    (_, i) => Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.14),
                          foregroundColor: color,
                          child: const Icon(Icons.add_rounded),
                        ),
                        title: Text(
                          lista[i].datoArt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${lista[i].codArticulo}${lista[i].unidadMedida.isEmpty ? '' : ' · ${lista[i].unidadMedida}'}',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        onTap: () => _AgregarManual.mostrar(context, lista[i]),
                      ),
                    ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Precio, almacén y cantidad de una línea de PRODUCTIVA.
class _AgregarManual extends ConsumerStatefulWidget {
  final VentaArticuloEntity articulo;
  const _AgregarManual(this.articulo);

  static Future<void> mostrar(BuildContext context, VentaArticuloEntity a) =>
      showDialog<void>(
        context: context,
        builder:
            (_) => Dialog(
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _AgregarManual(a),
              ),
            ),
      );

  @override
  ConsumerState<_AgregarManual> createState() => _AgregarManualState();
}

class _AgregarManualState extends ConsumerState<_AgregarManual> {
  final _precio = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  int? _ciudad;
  List<VentaAlmacenStockEntity> _almacenes = const [];
  VentaAlmacenStockEntity? _almacen;
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _precio.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  int get _cant => int.tryParse(_cantidad.text.trim()) ?? 0;
  double get _precioNum =>
      double.tryParse(_precio.text.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _cargarAlmacenes(int ciudad) async {
    setState(() {
      _ciudad = ciudad;
      _almacenes = const [];
      _almacen = null;
      _error = null;
      _cargando = true;
    });
    try {
      final lista = await ref
          .read(ventaPedidoRepositoryProvider)
          .almacenes(
            codEmpresa: codEmpresaManual,
            codArticulo: widget.articulo.codArticulo,
            codCiudad: ciudad,
          );
      if (!mounted || _ciudad != ciudad) return;
      setState(() {
        _almacenes = lista;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted || _ciudad != ciudad) return;
      setState(() {
        _error = textoParaUsuario(e);
        _cargando = false;
      });
    }
  }

  Future<void> _agregar() async {
    final alm = _almacen;
    final ciudad = _ciudad;
    if (alm == null || ciudad == null) return;
    final linea = VentaPedidoDetalleEntity(
      codArticulo: widget.articulo.codArticulo,
      codCiudad: ciudad,
      codAlmacenSap: alm.codAlmacenSap,
      listaPrecio: 0,
      cantidad: _cant,
      precio: _precioNum,
      datoArt: widget.articulo.datoArt,
      unidadMedida: widget.articulo.unidadMedida,
      almacen: alm.almacen,
    );
    final carrito = ref.read(carritoVentaProvider.notifier);
    if (!carrito.agregar(codEmpresaManual, linea)) {
      final vaciar = await confirmar(
        context,
        titulo: 'El pedido es de otra empresa',
        detalle:
            'Un pedido es de una sola empresa. Para agregar este artículo de '
            '${nombreEmpresa(codEmpresaManual)} hay que vaciar el pedido actual.',
        textoConfirmar: 'Vaciar y agregar',
        destructiva: true,
      );
      if (!vaciar || !mounted) return;
      carrito.vaciar();
      carrito.agregar(codEmpresaManual, linea);
    }
    if (!mounted) return;
    Navigator.pop(context);
    mostrarAviso(context, 'Agregado al pedido.');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final perfil = ref.watch(ventaPerfilProvider).valueOrNull;
    final permitidas = ref.watch(ciudadesPermitidasProvider).valueOrNull;
    // El ejecutivo pide desde su ciudad; el administrador sin ciudad fija elige.
    final fija = perfil?.codCiudad;
    if (fija != null && _ciudad == null && !_cargando) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ciudad == null) _cargarAlmacenes(fija);
      });
    }
    final listo =
        _almacen != null && _cant > 0 && _precioNum > 0 && _ciudad != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: cs.primaryContainer,
          padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.articulo.datoArt,
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.articulo.codArticulo,
                      style: TextStyle(
                        color: cs.onPrimaryContainer.withValues(alpha: 0.75),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Esp.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (fija == null && permitidas != null) ...[
                  const Text(
                    'Ciudad',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: Esp.xs),
                  Wrap(
                    spacing: Esp.s,
                    children: [
                      for (final c in permitidas.ciudades)
                        if (c.codCiudad !=
                            CiudadesPermitidasEntity.todasLasCiudades)
                          ChoiceChip(
                            label: Text(c.ciudad),
                            selected: _ciudad == ciudadVenta(c.codCiudad),
                            onSelected:
                                (_) =>
                                    _cargarAlmacenes(ciudadVenta(c.codCiudad)),
                          ),
                    ],
                  ),
                  const SizedBox(height: Esp.l),
                ],
                const Text(
                  'Precio venta',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Esp.xs),
                TextField(
                  controller: _precio,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*[.,]?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    prefixText: 'Bs ',
                    hintText: '0.00',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: Esp.l),
                const Text(
                  'Almacén',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Esp.xs),
                if (_cargando)
                  const Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Text(_error!, style: TextStyle(color: cs.error))
                else if (_ciudad == null)
                  Text(
                    'Elige primero la ciudad.',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  )
                else if (_almacenes.isEmpty)
                  Text(
                    'No hay almacenes para esta ciudad.',
                    style: TextStyle(color: cs.error),
                  )
                else
                  Wrap(
                    spacing: Esp.s,
                    runSpacing: Esp.s,
                    children: [
                      for (final x in _almacenes)
                        ChoiceChip(
                          avatar: const Icon(Icons.warehouse_rounded, size: 18),
                          label: Text('${x.almacen} · ${x.codAlmacenSap}'),
                          selected: _almacen == x,
                          onSelected: (_) => setState(() => _almacen = x),
                        ),
                    ],
                  ),
                const SizedBox(height: Esp.l),
                const Text(
                  'Cantidad',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Esp.xs),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _cantidad,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: listo ? _agregar : null,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(
                  listo
                      ? 'Agregar · ${FormatoMoneda.bs(_precioNum * _cant)}'
                      : 'Agregar al pedido',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
