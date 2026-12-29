import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/articulos_ciudad_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Agrega un artículo al pedido: precio que escribe el vendedor, almacén y
/// cantidad. [filas] son todas las filas del artículo en el catálogo; aquí se
/// filtran por la ciudad y las empresas del ejecutivo. Con [codEmpresa] solo se
/// ofrece esa empresa (el pedido ya es de ella).
///
/// En celular sale como hoja desde abajo; en tablet y escritorio, como diálogo.
Future<void> mostrarAgregarAlPedido(
  BuildContext context,
  List<ArticulosxCiudadEntity> filas, {
  int? codEmpresa,
}) {
  final contenido = _AgregarContenido(filas: filas, codEmpresa: codEmpresa);
  final tam = MediaQuery.sizeOf(context);
  if (tam.width < 640) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder:
          (_) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: tam.height * 0.94),
            child: contenido,
          ),
    );
  }
  return showDialog<void>(
    context: context,
    builder:
        (_) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: tam.height * 0.9,
            ),
            child: contenido,
          ),
        ),
  );
}

class _AgregarContenido extends ConsumerStatefulWidget {
  final List<ArticulosxCiudadEntity> filas;
  final int? codEmpresa;
  const _AgregarContenido({required this.filas, this.codEmpresa});

  @override
  ConsumerState<_AgregarContenido> createState() => _AgregarContenidoState();
}

class _AgregarContenidoState extends ConsumerState<_AgregarContenido> {
  int? _empresa;
  int? _ciudad;
  ArticulosxCiudadEntity?
  _lista; // fila de referencia: artículo, empresa y ciudad
  List<VentaAlmacenStockEntity> _almacenes = const [];
  VentaAlmacenStockEntity? _almacen;
  bool _cargando = false;
  String? _error;
  final _cantidad = TextEditingController(text: '1');
  final _precio = TextEditingController();

  @override
  void dispose() {
    _cantidad.dispose();
    _precio.dispose();
    super.dispose();
  }

  int get _cant => int.tryParse(_cantidad.text.trim()) ?? 0;

  double get _precioNum =>
      double.tryParse(_precio.text.trim().replaceAll(',', '.')) ?? 0;

  /// Lo que queda en el almacén elegido: no se puede pedir más.
  int? get _tope => _almacen?.disponibleNeto;

  void _ajustarCantidad() {
    final tope = _tope;
    if (tope != null && _cant > tope) {
      _cantidad.value = TextEditingValue(
        text: '$tope',
        selection: TextSelection.collapsed(offset: '$tope'.length),
      );
    }
  }

  /// Las filas que este usuario puede pedir: empresas con pedidos, su ciudad y
  /// una por lista de precio.
  List<ArticulosxCiudadEntity> _ofrecidas(VentaPerfilEntity perfil) {
    final vistas = <String>{};
    final r = <ArticulosxCiudadEntity>[];
    for (final f in widget.filas) {
      final emp = codEmpresaPorDb[f.db];
      if (emp == null || !perfil.empresas.contains(emp)) continue;
      if (widget.codEmpresa != null && widget.codEmpresa != emp) continue;
      if (perfil.codCiudad != null &&
          ciudadVenta(f.codCiudad) != perfil.codCiudad) {
        continue;
      }
      if (vistas.add('${f.db}|${f.listaPrecio}|${f.codCiudad}')) r.add(f);
    }
    r.sort((a, b) => a.listaPrecio.compareTo(b.listaPrecio));
    return r;
  }

  /// Trae los almacenes de la ciudad para el artículo; el vendedor elige uno.
  Future<void> _cargarAlmacenes(ArticulosxCiudadEntity v) async {
    setState(() {
      _lista = v;
      _almacenes = const [];
      _almacen = null;
      _error = null;
      _cargando = true;
    });
    try {
      final lista = await ref
          .read(ventaPedidoRepositoryProvider)
          .almacenes(
            codEmpresa: codEmpresaPorDb[v.db]!,
            codArticulo: v.codArticulo,
            codCiudad: v.codCiudad,
          );
      if (!mounted || _lista != v) return;
      setState(() {
        _almacenes = lista;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted || _lista != v) return;
      setState(() {
        _error = textoParaUsuario(e);
        _cargando = false;
      });
    }
  }

  /// Las listas del artículo en esa empresa y ciudad, para ubicar el precio.
  List<PrecioLista> _escala(List<ArticulosxCiudadEntity> filas) => [
    for (final f in filas) PrecioLista(f.listaPrecio, f.precio),
  ];

  Future<void> _agregar() async {
    final v = _lista;
    final alm = _almacen;
    if (v == null || alm == null) return;
    if (_cant <= 0 || _precioNum <= 0) {
      mostrarAviso(
        context,
        'La cantidad y el precio deben ser mayores que cero.',
        tono: TonoAviso.error,
      );
      return;
    }
    final codEmpresa = codEmpresaPorDb[v.db]!;
    final escala = _escala(
      _ofrecidas(
        ref.read(ventaPerfilProvider).requireValue,
      ).where((f) => f.db == v.db && f.codCiudad == v.codCiudad).toList(),
    );
    final linea = VentaPedidoDetalleEntity(
      codArticulo: v.codArticulo,
      codCiudad: v.codCiudad,
      codAlmacenSap: alm.codAlmacenSap,
      listaPrecio: listaProrrateada(_precioNum, escala),
      cantidad: _cant,
      precio: _precioNum,
      datoArt: v.datoArt,
      unidadMedida: (v.unidadMedida ?? '').toString(),
      almacen: alm.almacen,
      escala: escala,
      disponibleNeto: alm.disponibleNeto,
    );
    final carrito = ref.read(carritoVentaProvider.notifier);
    if (!carrito.agregar(codEmpresa, linea)) {
      final vaciar = await confirmar(
        context,
        titulo: 'El pedido es de otra empresa',
        detalle:
            'Un pedido es de una sola empresa. Para agregar este artículo de '
            '${nombreEmpresa(codEmpresa)} hay que vaciar el pedido actual.',
        textoConfirmar: 'Vaciar y agregar',
        destructiva: true,
      );
      if (!vaciar || !mounted) return;
      carrito.vaciar();
      carrito.agregar(codEmpresa, linea);
    }
    if (!mounted) return;
    Navigator.pop(context);
    mostrarAviso(context, 'Agregado al pedido.');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final perfil = ref.watch(ventaPerfilProvider);
    final a = widget.filas.first;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Cabecera(articulo: a),
        Flexible(
          child: perfil.when(
            loading:
                () => const Padding(
                  padding: EdgeInsets.all(Esp.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
            error:
                (e, _) => Padding(
                  padding: const EdgeInsets.all(Esp.xl),
                  child: Text(textoParaUsuario(e)),
                ),
            data: (p) {
              final ofrecidas = _ofrecidas(p);
              if (!p.puedePedir) {
                return const Padding(
                  padding: EdgeInsets.all(Esp.xl),
                  child: Text('Tu usuario no puede hacer pedidos.'),
                );
              }
              if (ofrecidas.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(Esp.xl),
                  child: Text(
                    p.nomCiudad == null
                        ? 'Este artículo no tiene precios para pedir.'
                        : 'Este artículo no tiene precios en tu ciudad (${p.nomCiudad}).',
                  ),
                );
              }
              return _cuerpo(context, cs, p, ofrecidas);
            },
          ),
        ),
        _pie(context, cs),
      ],
    );
  }

  Widget _cuerpo(
    BuildContext context,
    ColorScheme cs,
    VentaPerfilEntity p,
    List<ArticulosxCiudadEntity> ofrecidas,
  ) {
    final empresas =
        {for (final f in ofrecidas) codEmpresaPorDb[f.db]!}.toList()..sort();
    // Una sola empresa: no hay nada que elegir.
    final empresa = _empresa ?? (empresas.length == 1 ? empresas.first : null);
    final deEmpresa =
        ofrecidas.where((f) => codEmpresaPorDb[f.db] == empresa).toList();
    final ciudades = {for (final f in deEmpresa) f.codCiudad: '${f.ciudad}'};
    final ciudad =
        _ciudad ?? (ciudades.length == 1 ? ciudades.keys.first : null);
    final listas = deEmpresa.where((f) => f.codCiudad == ciudad).toList();
    final ref0 = listas.isEmpty ? null : listas.first;
    if (ref0 != null && _lista != ref0 && !_cargando) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _lista != ref0) _cargarAlmacenes(ref0);
      });
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Esp.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (p.nomCiudad != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Esp.m),
              child: _Etiqueta(
                icono: Icons.location_on_rounded,
                texto: 'Precios de ${p.nomCiudad}',
                color: cs.tertiary,
              ),
            ),
          if (empresas.length > 1) ...[
            const _Paso(icono: Icons.business_rounded, titulo: 'Empresa'),
            Wrap(
              spacing: Esp.s,
              children: [
                for (final e in empresas)
                  ChoiceChip(
                    avatar: Icon(
                      Icons.apartment_rounded,
                      size: 18,
                      color: _empresa == e ? Colors.white : colorEmpresa(e),
                    ),
                    label: Text(nombreEmpresa(e)),
                    selected: _empresa == e,
                    selectedColor: colorEmpresa(e),
                    labelStyle: TextStyle(
                      color: _empresa == e ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                    showCheckmark: false,
                    onSelected:
                        (_) => setState(() {
                          _empresa = e;
                          _ciudad = null;
                          _lista = null;
                          _almacenes = const [];
                          _almacen = null;
                        }),
                  ),
              ],
            ),
            const SizedBox(height: Esp.l),
          ],
          if (empresa != null && ciudades.length > 1) ...[
            const _Paso(icono: Icons.location_on_rounded, titulo: 'Ciudad'),
            Wrap(
              spacing: Esp.s,
              children: [
                for (final c in ciudades.entries)
                  ChoiceChip(
                    label: Text(c.value),
                    selected: ciudad == c.key,
                    onSelected:
                        (_) => setState(() {
                          _ciudad = c.key;
                          _lista = null;
                          _almacenes = const [];
                          _almacen = null;
                        }),
                  ),
              ],
            ),
            const SizedBox(height: Esp.l),
          ],
          if (ref0 != null) ...[
            const _Paso(icono: Icons.sell_rounded, titulo: 'Precio venta'),
            TextField(
              controller: _precio,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
              ],
              decoration: InputDecoration(
                prefixText: 'Bs ',
                hintText: '0.00',
                helperText: _textoLista(_precioNum, _escala(listas)),
                border: const OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Esp.l),
          ],
          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(Esp.l),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            _Aviso(icono: Icons.block_rounded, texto: _error!, color: cs.error),
          if (_lista != null && !_cargando && _error == null) ...[
            const _Paso(icono: Icons.warehouse_rounded, titulo: 'Almacén'),
            if (_almacenes.every((x) => x.disponibleNeto <= 0))
              _Aviso(
                icono: Icons.inventory_2_outlined,
                texto:
                    'Ningún almacén de esta ciudad tiene stock de este artículo.',
                color: cs.error,
              )
            else ...[
              if (_almacen == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Esp.s),
                  child: Text(
                    'Elige el almacén desde el que se envía.',
                    style: TextStyle(color: cs.error, fontSize: 12.5),
                  ),
                ),
              for (final x in _almacenes)
                _TarjetaAlmacen(
                  almacen: x,
                  unidad: (_lista!.unidadMedida ?? '').toString().toLowerCase(),
                  elegido: _almacen == x,
                  onTap:
                      x.disponibleNeto > 0
                          ? () => setState(() {
                            _almacen = x;
                            _ajustarCantidad();
                          })
                          : null,
                ),
            ],
            const SizedBox(height: Esp.l),
            const _Paso(icono: Icons.numbers_rounded, titulo: 'Cantidad'),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed:
                      _cant > 1
                          ? () =>
                              setState(() => _cantidad.text = '${_cant - 1}')
                          : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 96,
                  child: TextField(
                    controller: _cantidad,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(border: InputBorder.none),
                    onChanged: (_) => setState(_ajustarCantidad),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed:
                      _tope != null && _cant >= _tope!
                          ? null
                          : () =>
                              setState(() => _cantidad.text = '${_cant + 1}'),
                  icon: const Icon(Icons.add_rounded),
                ),
                const SizedBox(width: Esp.m),
                if (_almacen != null)
                  Expanded(
                    child: Text(
                      'Máximo ${FormatoMoneda.entero.format(_almacen!.disponibleNeto)}',
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _pie(BuildContext context, ColorScheme cs) {
    final listo =
        _lista != null && _almacen != null && _cant > 0 && _precioNum > 0;
    final total = listo ? _precioNum * _cant : 0.0;
    return Material(
      elevation: 6,
      color: cs.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Esp.l,
            vertical: Esp.m,
          ),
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
                      ? 'Agregar · ${FormatoMoneda.bs(total)}'
                      : 'Agregar al pedido',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  final ArticulosxCiudadEntity articulo;
  const _Cabecera({required this.articulo});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.primaryContainer,
      padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            child: const Icon(Icons.add_shopping_cart_rounded),
          ),
          const SizedBox(width: Esp.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agregar al pedido',
                  style: TextStyle(
                    color: cs.onPrimaryContainer,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  articulo.datoArt,
                  style: TextStyle(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                Text(
                  articulo.codArticulo,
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
            color: cs.onPrimaryContainer,
            tooltip: 'Cerrar',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  final IconData icono;
  final String titulo;
  const _Paso({required this.icono, required this.titulo});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Esp.s),
      child: Row(
        children: [
          Icon(icono, size: 18, color: cs.primary),
          const SizedBox(width: Esp.s),
          Text(
            titulo,
            style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface),
          ),
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  final IconData icono;
  final String texto;
  final Color color;
  const _Etiqueta({
    required this.icono,
    required this.texto,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: Esp.xs),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(Esquina.pastilla),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          texto,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ],
    ),
  );
}

class _Aviso extends StatelessWidget {
  final IconData icono;
  final String texto;
  final Color color;
  const _Aviso({required this.icono, required this.texto, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Esp.m),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(Esquina.media),
    ),
    child: Row(
      children: [
        Icon(icono, color: color),
        const SizedBox(width: Esp.s),
        Expanded(child: Text(texto, style: TextStyle(color: color))),
      ],
    ),
  );
}

class _TarjetaAlmacen extends StatelessWidget {
  final VentaAlmacenStockEntity almacen;
  final String unidad;
  final bool elegido;
  final VoidCallback? onTap;
  const _TarjetaAlmacen({
    required this.almacen,
    required this.unidad,
    required this.elegido,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = almacen.disponibleNeto;
    final color =
        n <= 0
            ? cs.error
            : (n <= 20 ? Colors.amber.shade800 : Colors.green.shade700);
    return Padding(
      padding: const EdgeInsets.only(bottom: Esp.s),
      child: Material(
        color: elegido ? cs.primaryContainer : cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Esquina.media),
          side: BorderSide(
            color: elegido ? cs.primary : cs.outlineVariant,
            width: elegido ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Esquina.media),
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.5 : 1,
            child: Padding(
              padding: const EdgeInsets.all(Esp.m),
              child: Row(
                children: [
                  Icon(Icons.warehouse_rounded, color: cs.primary),
                  const SizedBox(width: Esp.s),
                  Expanded(
                    child: Text(
                      almacen.almacen,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Esp.s,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(Esquina.pastilla),
                    ),
                    child: Text(
                      n <= 0
                          ? 'Sin stock'
                          : 'Quedan ${FormatoMoneda.entero.format(n)}${unidad.isEmpty ? '' : ' $unidad'}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dónde cae el precio escrito respecto de las listas, sin mostrar sus precios.
String? _textoLista(double precio, List<PrecioLista> escala) {
  if (precio <= 0 || escala.isEmpty) return null;
  final e = [...escala]..sort((a, b) => a.precio.compareTo(b.precio));
  if (precio < e.first.precio) {
    return 'Por debajo de la lista ${e.first.lista}: se guarda como L${e.first.lista}.';
  }
  if (precio > e.last.precio) {
    return 'Por encima de la lista ${e.last.lista}: se guarda como L${e.last.lista}.';
  }
  final l = listaProrrateada(precio, escala);
  if (l == l.roundToDouble()) return 'Corresponde a la lista ${l.toInt()}.';
  final a = e.lastWhere((x) => x.precio <= precio);
  final b = e.firstWhere((x) => x.precio >= precio);
  return 'Entre la lista ${a.lista} y la ${b.lista} (${etiquetaLista(l)}).';
}
