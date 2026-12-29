import 'package:bosque_flutter/data/repositories/venta_pedido_impl.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_factura_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';
import 'package:bosque_flutter/domain/repositories/venta_pedido_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final ventaPedidoRepositoryProvider = Provider<VentaPedidoRepository>(
  (ref) => VentaPedidoImpl(),
);

/// Si el usuario puede pedir (ejecutivo comercial o administrador), con qué
/// empresas y desde qué ciudad. `autoDispose`: se vuelve a preguntar al
/// entrar, así un cambio de asignación se ve sin reloguear.
final ventaPerfilProvider = FutureProvider.autoDispose<VentaPerfilEntity>(
  (ref) => ref.watch(ventaPedidoRepositoryProvider).perfil(),
);

/// Rango de fechas de "Mis pedidos" (días completos).
typedef RangoPedidos = ({DateTime desde, DateTime hasta});

/// Pedidos del usuario en el rango (el administrador ve todos). `autoDispose`:
/// al abrir "Mis pedidos" se vuelve a pedir, así el estado en SAP está al día.
final misPedidosProvider = FutureProvider.autoDispose
    .family<List<VentaPedidoEntity>, RangoPedidos>(
      (ref, r) => ref
          .watch(ventaPedidoRepositoryProvider)
          .listar(desde: r.desde, hasta: r.hasta),
    );

/// Las líneas de un pedido, para verlas sin abrirlo.
final detallePedidoProvider = FutureProvider.autoDispose
    .family<List<VentaPedidoDetalleEntity>, BigInt>(
      (ref, id) => ref.watch(ventaPedidoRepositoryProvider).detalle(id),
    );

/// Si la orden del pedido ya se facturó en SAP; se consulta al abrir el detalle.
final facturaPedidoProvider = FutureProvider.autoDispose
    .family<VentaFacturaEntity, BigInt>(
      (ref, id) => ref.watch(ventaPedidoRepositoryProvider).factura(id),
    );

/// Artículos del catálogo local de PRODUCTIVA que coinciden con el texto buscado.
final articulosManualProvider = FutureProvider.autoDispose
    .family<List<VentaArticuloEntity>, String>(
      (ref, buscar) =>
          ref.watch(ventaPedidoRepositoryProvider).articulos(buscar: buscar),
    );

/// Clientes de SAP de una empresa, para elegir a quién va el pedido.
final clientesVentaProvider = FutureProvider.autoDispose
    .family<List<VentaClienteEntity>, int>(
      (ref, codEmpresa) =>
          ref.watch(ventaPedidoRepositoryProvider).clientes(codEmpresa),
    );

/// Ejecutivos comerciales (tvta_VendedorUsuario) para la gestión de usuarios.
final vinculosVentaProvider =
    FutureProvider.autoDispose<List<VentaVinculoEntity>>(
      (ref) => ref.watch(ventaPedidoRepositoryProvider).vinculos(),
    );

/// Vendedores de SAP que se pueden vincular a un usuario.
final vendedoresVentaProvider =
    FutureProvider.autoDispose<List<VentaVinculoEntity>>(
      (ref) => ref.watch(ventaPedidoRepositoryProvider).vendedores(),
    );

/// El carrito: un pedido que aún no se envió. Es de **una sola empresa** y, si
/// se está cambiando una oferta ya enviada, trae sus datos en [oferta].
class CarritoVentaState {
  final int? codEmpresa;
  final VentaClienteEntity? cliente;

  /// `OF` (oferta) u `OV` (orden de venta).
  final String tipoDoc;
  final List<VentaPedidoDetalleEntity> lineas;

  /// Oferta que se está modificando; `null` si es un pedido nuevo.
  final VentaPedidoEntity? oferta;
  final String obs;

  const CarritoVentaState({
    this.codEmpresa,
    this.cliente,
    this.tipoDoc = 'OF',
    this.lineas = const [],
    this.oferta,
    this.obs = '',
  });

  bool get vacio => lineas.isEmpty;
  bool get enEdicion => oferta != null;
  double get total => lineas.fold(0, (s, l) => s + l.subtotal);

  CarritoVentaState copiar({
    int? codEmpresa,
    VentaClienteEntity? cliente,
    bool sinCliente = false,
    String? tipoDoc,
    List<VentaPedidoDetalleEntity>? lineas,
    String? obs,
  }) => CarritoVentaState(
    codEmpresa: codEmpresa ?? this.codEmpresa,
    cliente: sinCliente ? null : (cliente ?? this.cliente),
    tipoDoc: tipoDoc ?? this.tipoDoc,
    lineas: lineas ?? this.lineas,
    oferta: oferta,
    obs: obs ?? this.obs,
  );
}

class CarritoVentaNotifier extends StateNotifier<CarritoVentaState> {
  CarritoVentaNotifier() : super(const CarritoVentaState());

  /// Fija la empresa del pedido. `false` si ya hay líneas de otra: quien llama
  /// decide si vacía. Cambiar de empresa sin líneas suelta el cliente (cada
  /// empresa tiene su propia lista de clientes).
  bool elegirEmpresa(int codEmpresa) {
    if (state.codEmpresa == codEmpresa) return true;
    if (state.codEmpresa != null && !state.vacio) return false;
    state = state.copiar(codEmpresa: codEmpresa, sinCliente: true);
    return true;
  }

  void ponerCliente(VentaClienteEntity cliente) =>
      state = state.copiar(cliente: cliente);

  void ponerTipo(String tipoDoc) => state = state.copiar(tipoDoc: tipoDoc);

  /// Agrega o reemplaza la línea de ese artículo (SAP no admite el mismo
  /// artículo dos veces). `false` si el carrito es de otra empresa.
  bool agregar(int codEmpresa, VentaPedidoDetalleEntity linea) {
    if (!elegirEmpresa(codEmpresa)) return false;
    final otras = state.lineas.where((l) => l.codArticulo != linea.codArticulo);
    state = state.copiar(lineas: [...otras, linea]);
    return true;
  }

  void cambiar(String codArticulo, {int? cantidad, double? precio}) {
    state = state.copiar(
      lineas: [
        for (final l in state.lineas)
          l.codArticulo == codArticulo
              ? l.copyWith(cantidad: cantidad, precio: precio)
              : l,
      ],
    );
  }

  /// Pasa la línea a otro almacén; con stock conocido, la cantidad no pasa de lo que queda.
  void cambiarAlmacen(String codArticulo, VentaAlmacenStockEntity almacen) {
    state = state.copiar(
      lineas: [
        for (final l in state.lineas)
          l.codArticulo == codArticulo
              ? l.copyWith(
                codAlmacenSap: almacen.codAlmacenSap,
                almacen: almacen.almacen,
                disponibleNeto: almacen.disponibleNeto,
                cantidad:
                    almacen.disponibleNeto > 0 &&
                            l.cantidad > almacen.disponibleNeto
                        ? almacen.disponibleNeto
                        : null,
              )
              : l,
      ],
    );
  }

  void quitar(String codArticulo) =>
      state = state.copiar(
        lineas:
            state.lineas.where((l) => l.codArticulo != codArticulo).toList(),
      );

  void ponerObs(String obs) => state = state.copiar(obs: obs);

  /// Carga una oferta enviada para cambiarla; descarta lo que hubiera.
  void editarOferta(
    VentaPedidoEntity oferta,
    List<VentaPedidoDetalleEntity> lineas,
  ) =>
      state = CarritoVentaState(
        codEmpresa: oferta.codEmpresa,
        tipoDoc: 'OF',
        lineas: lineas,
        oferta: oferta,
        obs: oferta.obs,
      );

  void vaciar() => state = const CarritoVentaState();
}

final carritoVentaProvider =
    StateNotifierProvider<CarritoVentaNotifier, CarritoVentaState>(
      (ref) => CarritoVentaNotifier(),
    );
