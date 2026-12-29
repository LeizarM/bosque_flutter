/// Precio de una lista de precios del artículo: sirve para ubicar un precio libre entre listas.
class PrecioLista {
  final int lista;
  final double precio;
  const PrecioLista(this.lista, this.precio);
}

/// Dónde cae [precio] en la escala de listas: 3 es la lista 3 y 3.4 es el 40 % del camino entre la 3 y la 4.
/// Fuera de la escala queda en la lista de la punta; sin escala devuelve 0.
double listaProrrateada(double precio, List<PrecioLista> escala) {
  if (escala.isEmpty) return 0;
  final e = [...escala]..sort((a, b) => a.precio.compareTo(b.precio));
  if (precio <= e.first.precio) return e.first.lista.toDouble();
  if (precio >= e.last.precio) return e.last.lista.toDouble();
  for (var i = 0; i < e.length - 1; i++) {
    final a = e[i], b = e[i + 1];
    if (precio <= b.precio) {
      final f = (precio - a.precio) / (b.precio - a.precio);
      return ((a.lista + f * (b.lista - a.lista)) * 100).round() / 100;
    }
  }
  return e.last.lista.toDouble();
}

/// Una línea de un pedido de venta de SAP (`tvta_PedidoDetalle`). También es la
/// línea del carrito: el carrito es un pedido que aún no se envió.
class VentaPedidoDetalleEntity {
  final BigInt? idDetalle;
  final String codArticulo;
  final int codCiudad;
  final String codAlmacenSap;

  /// Lista de precio; con precio libre puede quedar entre dos (3.4).
  final double listaPrecio;
  final int cantidad;
  final double precio;
  final String datoArt;
  final String unidadMedida;
  final String almacen;

  /// Listas del artículo, para recalcular [listaPrecio] si cambia el precio. Vacía en líneas que vienen del servidor.
  final List<PrecioLista> escala;

  /// Stock que quedaba al armar la línea (ya sin lo reservado por otros).
  final int disponibleNeto;

  const VentaPedidoDetalleEntity({
    this.idDetalle,
    required this.codArticulo,
    required this.codCiudad,
    required this.codAlmacenSap,
    required this.listaPrecio,
    required this.cantidad,
    required this.precio,
    this.datoArt = '',
    this.unidadMedida = '',
    this.almacen = '',
    this.escala = const [],
    this.disponibleNeto = 0,
  });

  double get subtotal => cantidad * precio;

  VentaPedidoDetalleEntity copyWith({
    int? cantidad,
    double? precio,
    String? codAlmacenSap,
    String? almacen,
    int? disponibleNeto,
  }) {
    final nuevo = precio ?? this.precio;
    final lista =
        precio != null && escala.isNotEmpty
            ? listaProrrateada(nuevo, escala)
            : listaPrecio;
    return VentaPedidoDetalleEntity(
      idDetalle: idDetalle,
      codArticulo: codArticulo,
      codCiudad: codCiudad,
      codAlmacenSap: codAlmacenSap ?? this.codAlmacenSap,
      listaPrecio: lista,
      cantidad: cantidad ?? this.cantidad,
      precio: nuevo,
      datoArt: datoArt,
      unidadMedida: unidadMedida,
      almacen: almacen ?? this.almacen,
      escala: escala,
      disponibleNeto: disponibleNeto ?? this.disponibleNeto,
    );
  }
}
