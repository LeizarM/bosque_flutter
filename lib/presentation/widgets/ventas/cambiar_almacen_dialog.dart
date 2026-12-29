import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/venta_almacen_stock_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_detalle_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Deja cambiar el almacén de una línea del pedido. Ofrece los de la misma
/// ciudad; en IPX y ESP solo los que tienen stock, en PRODPAP todos.
Future<VentaAlmacenStockEntity?> elegirAlmacenLinea(
  BuildContext context,
  WidgetRef ref, {
  required int codEmpresa,
  required VentaPedidoDetalleEntity linea,
}) {
  final futuro = ref
      .read(ventaPedidoRepositoryProvider)
      .almacenes(
        codEmpresa: codEmpresa,
        codArticulo: linea.codArticulo,
        codCiudad: linea.codCiudad,
      );
  return showDialog<VentaAlmacenStockEntity>(
    context: context,
    builder:
        (_) => AlertDialog(
          title: const Text('Cambiar almacén'),
          content: SizedBox(
            width: 420,
            child: FutureBuilder<List<VentaAlmacenStockEntity>>(
              future: futuro,
              builder: (ctx, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (s.hasError) return Text(textoParaUsuario(s.error!));
                final manual = codEmpresa == codEmpresaManual;
                final lista = s.data ?? const [];
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final x in lista)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.warehouse_rounded),
                          title: Text('${x.almacen} · ${x.codAlmacenSap}'),
                          subtitle:
                              manual
                                  ? null
                                  : Text(
                                    '${FormatoMoneda.entero.format(x.disponibleNeto)} disp.',
                                  ),
                          selected: x.codAlmacenSap == linea.codAlmacenSap,
                          enabled: manual || x.disponibleNeto > 0,
                          onTap: () => Navigator.pop(ctx, x),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          ],
        ),
  );
}
