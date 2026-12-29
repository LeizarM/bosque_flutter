import 'package:bosque_flutter/core/state/articulo_ciudad_provider.dart';
import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/busqueda_articulos.dart';
import 'package:bosque_flutter/core/utils/formato_moneda.dart';
import 'package:bosque_flutter/domain/entities/articulos_ciudad_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/agregar_manual_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/agregar_pedido_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Busca un artículo del catálogo de [codEmpresa] (en la ciudad del ejecutivo)
/// y abre "Agregar al pedido". Queda abierto para agregar varios seguidos.
Future<void> mostrarSelectorArticulo(BuildContext context, int codEmpresa) {
  final tam = MediaQuery.sizeOf(context);
  final Widget contenido =
      codEmpresa == codEmpresaManual
          ? const SelectorArticuloManual()
          : _SelectorArticulo(codEmpresa: codEmpresa);
  if (tam.width < 640) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SizedBox(height: tam.height * 0.94, child: contenido),
    );
  }
  return showDialog<void>(
    context: context,
    builder:
        (_) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 680,
            height: tam.height * 0.88,
            child: contenido,
          ),
        ),
  );
}

class _SelectorArticulo extends ConsumerStatefulWidget {
  final int codEmpresa;
  const _SelectorArticulo({required this.codEmpresa});

  @override
  ConsumerState<_SelectorArticulo> createState() => _SelectorArticuloState();
}

class _SelectorArticuloState extends ConsumerState<_SelectorArticulo> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final perfil = ref.watch(ventaPerfilProvider).valueOrNull;
    final color = colorEmpresa(widget.codEmpresa);
    final db = widget.codEmpresa == 1 ? 'IPX' : 'ESP';
    // Administrador sin ciudad fija: 0 = todas las ciudades que ve.
    final articulos = ref.watch(
      articulosCiudadProvider(perfil?.codCiudad ?? 0),
    );
    final carrito = ref.watch(carritoVentaProvider);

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Agregar artículo',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '$db${perfil?.nomCiudad == null ? '' : ' · ${perfil!.nomCiudad}'}',
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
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
            data: (todas) {
              final grupos = <String, List<ArticulosxCiudadEntity>>{};
              final busqueda = BusquedaArticulos(_q);
              for (final f in todas) {
                if (f.db != db) continue;
                if (perfil?.codCiudad != null &&
                    ciudadVenta(f.codCiudad) != perfil!.codCiudad) {
                  continue;
                }
                grupos.putIfAbsent(f.codArticulo, () => []).add(f);
              }
              final codigos =
                  grupos.keys.where((c) {
                      final f = grupos[c]!.first;
                      return busqueda.vacia ||
                          busqueda.coincideNormalizado(
                            BusquedaArticulos.normalizar(
                              '${f.codArticulo} ${f.datoArt}',
                            ),
                          );
                    }).toList()
                    ..sort(
                      (a, b) => grupos[a]!.first.datoArt.compareTo(
                        grupos[b]!.first.datoArt,
                      ),
                    );
              if (codigos.isEmpty) {
                return const Center(child: Text('Sin resultados.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(Esp.m, 0, Esp.m, Esp.l),
                itemCount: codigos.length,
                separatorBuilder: (_, _) => const SizedBox(height: Esp.xs),
                itemBuilder: (_, i) {
                  final filas = grupos[codigos[i]]!;
                  final f = filas.first;
                  final stock = filas
                      .map((x) => x.disponible)
                      .fold<int>(0, (m, v) => v > m ? v : m);
                  final desde = filas
                      .map((x) => x.precio)
                      .reduce((a, b) => a < b ? a : b);
                  final enPedido = carrito.lineas.any(
                    (l) => l.codArticulo == f.codArticulo,
                  );
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            enPedido
                                ? Colors.green.shade600
                                : color.withValues(alpha: 0.14),
                        foregroundColor: enPedido ? Colors.white : color,
                        child: Icon(
                          enPedido ? Icons.check_rounded : Icons.add_rounded,
                        ),
                      ),
                      title: Text(
                        f.datoArt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${f.codArticulo} · ${FormatoMoneda.entero.format(stock)} disp.',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'desde',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            FormatoMoneda.bs(desde),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      onTap:
                          () => mostrarAgregarAlPedido(
                            context,
                            filas,
                            codEmpresa: widget.codEmpresa,
                          ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
