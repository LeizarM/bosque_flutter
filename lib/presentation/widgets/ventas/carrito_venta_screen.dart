import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/venta_cliente_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_pedido_resultado_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_perfil_entity.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/linea_pedido_card.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/pedido_comun.dart';
import 'package:bosque_flutter/presentation/widgets/ventas/selector_articulo_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Arma y envía el pedido como en SAP: primero el tipo y el cliente, después los
/// artículos. Con una oferta ya enviada cargada (`enEdicion`) guarda los
/// cambios en la misma oferta. En escritorio va en dos columnas (pasos | resumen);
/// en celular, en una sola con la barra de envío abajo.
class CarritoVentaScreen extends ConsumerStatefulWidget {
  const CarritoVentaScreen({super.key});

  @override
  ConsumerState<CarritoVentaScreen> createState() => _CarritoVentaState();
}

class _CarritoVentaState extends ConsumerState<CarritoVentaScreen> {
  bool _enviando = false;
  late final TextEditingController _obs;

  @override
  void initState() {
    super.initState();
    _obs = TextEditingController(text: ref.read(carritoVentaProvider).obs);
  }

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  Future<void> _elegirCliente(int codEmpresa) async {
    final c = await showDialog<VentaClienteEntity>(
      context: context,
      builder: (_) => SelectorCliente(codEmpresa: codEmpresa),
    );
    if (c != null) ref.read(carritoVentaProvider.notifier).ponerCliente(c);
  }

  Future<void> _vaciar(CarritoVentaState c) async {
    final edicion = c.enEdicion;
    final ok = await confirmar(
      context,
      titulo: edicion ? 'Descartar cambios' : 'Vaciar el pedido',
      detalle:
          edicion
              ? 'La oferta en SAP queda como estaba.'
              : 'Se quitan el cliente y los artículos.',
      textoConfirmar: edicion ? 'Descartar' : 'Vaciar',
      destructiva: true,
    );
    if (!ok) return;
    ref.read(carritoVentaProvider.notifier).vaciar();
    _obs.clear();
    if (edicion && mounted) Navigator.pop(context);
  }

  Future<void> _cambiarEmpresa(int e) async {
    final n = ref.read(carritoVentaProvider.notifier);
    if (n.elegirEmpresa(e)) return;
    final ok = await confirmar(
      context,
      titulo: 'Cambiar de empresa',
      detalle:
          'Un pedido es de una sola empresa. Para pasar a ${nombreEmpresa(e)} '
          'hay que quitar los artículos del pedido.',
      textoConfirmar: 'Quitar y cambiar',
      destructiva: true,
    );
    if (!ok) return;
    n.vaciar();
    n.elegirEmpresa(e);
  }

  Future<void> _enviar(CarritoVentaState c) async {
    final edicion = c.oferta;
    final tipo = edicion != null ? 'OF' : c.tipoDoc;
    if (edicion == null && c.cliente == null) {
      mostrarAviso(context, 'Elige el cliente.', tono: TonoAviso.error);
      return;
    }
    if (c.lineas.any((l) => l.cantidad <= 0 || l.precio <= 0)) {
      mostrarAviso(
        context,
        'Todas las líneas necesitan cantidad y precio mayores que cero.',
        tono: TonoAviso.error,
      );
      return;
    }
    final ok = await confirmar(
      context,
      titulo:
          edicion != null
              ? 'Guardar cambios'
              : (tipo == 'OV' ? 'Crear orden de venta' : 'Crear oferta'),
      detalle:
          edicion != null
              ? 'Se actualiza la oferta N° ${edicion.docNumSap} en SAP.'
              : tipo == 'OV'
              ? 'La orden descuenta stock en SAP apenas se crea.'
              : 'Se crea la oferta en SAP. No descuenta stock.',
      textoConfirmar: edicion != null ? 'Guardar' : 'Enviar',
    );
    if (!ok || !mounted) return;

    setState(() => _enviando = true);
    try {
      final repo = ref.read(ventaPedidoRepositoryProvider);
      final obs = _obs.text.trim();
      final VentaPedidoResultadoEntity r =
          edicion != null
              ? await repo.modificar(
                idPedido: edicion.idPedido,
                obs: obs,
                lineas: c.lineas,
              )
              : await repo.enviar(
                codEmpresa: c.codEmpresa!,
                tipoDoc: tipo,
                codCliente: c.cliente!.codCliente,
                obs: obs,
                lineas: c.lineas,
              );
      ref.read(carritoVentaProvider.notifier).vaciar();
      ref.invalidate(misPedidosProvider);
      if (!mounted) return;
      await _terminado(r, tipo, edicion != null);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _terminado(
    VentaPedidoResultadoEntity r,
    String tipo,
    bool modificada,
  ) async {
    final ver = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            icon: Icon(
              Icons.check_circle_rounded,
              color: Colors.green.shade600,
              size: 40,
            ),
            title: Text(
              modificada
                  ? 'Oferta N° ${r.docNumSap} actualizada'
                  : '${nombreTipoDoc(tipo)} N° ${r.docNumSap} creada',
            ),
            content: Text(
              tipo == 'OF'
                  ? 'Ya puedes pasarle el PDF al cliente. Cuando dé el visto '
                      'bueno, genera la orden desde "Mis pedidos".'
                  : 'SAP ya descontó el stock.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cerrar'),
              ),
              if (tipo == 'OF')
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Ver PDF'),
                ),
            ],
          ),
    );
    if (ver == true && mounted) {
      await verPdfOferta(context, ref, r.idPedido, r.docNumSap);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(carritoVentaProvider);
    final perfil = ref.watch(ventaPerfilProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          c.enEdicion
              ? 'Modificar oferta N° ${c.oferta!.docNumSap}'
              : 'Nuevo pedido',
        ),
        actions: [
          if (!c.vacio || c.cliente != null || c.enEdicion)
            TextButton.icon(
              onPressed: _enviando ? null : () => _vaciar(c),
              icon: Icon(
                c.enEdicion ? Icons.undo_rounded : Icons.delete_sweep_outlined,
              ),
              label: Text(c.enEdicion ? 'Descartar' : 'Vaciar'),
            ),
          const SizedBox(width: Esp.s),
        ],
      ),
      body: perfil.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(Esp.xl),
                child: Text(textoParaUsuario(e)),
              ),
            ),
        data: (p) {
          if (!p.puedePedir) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(Esp.xl),
                child: Text('Tu usuario no puede hacer pedidos.'),
              ),
            );
          }
          // Una sola empresa: queda elegida sin preguntar.
          if (c.codEmpresa == null && p.empresas.length == 1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                ref
                    .read(carritoVentaProvider.notifier)
                    .elegirEmpresa(p.empresas.first);
              }
            });
          }
          return LayoutBuilder(
            builder: (context, box) {
              final ancho = box.maxWidth >= anchoEscritorio;
              final pasos = _pasos(context, c, p, box.maxWidth >= 1180);
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1480),
                  child:
                      ancho
                          ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: ListView(
                                  padding: const EdgeInsets.all(Esp.l),
                                  children: pasos,
                                ),
                              ),
                              SizedBox(
                                width: 340,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    0,
                                    Esp.l,
                                    Esp.l,
                                    Esp.l,
                                  ),
                                  child: ResumenPedido(
                                    estado: c,
                                    enviando: _enviando,
                                    onEnviar: () => _enviar(c),
                                  ),
                                ),
                              ),
                            ],
                          )
                          : Column(
                            children: [
                              Expanded(
                                child: ListView(
                                  padding: const EdgeInsets.all(Esp.m),
                                  children: pasos,
                                ),
                              ),
                              BarraEnvio(
                                estado: c,
                                enviando: _enviando,
                                onEnviar: () => _enviar(c),
                              ),
                            ],
                          ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<Widget> _pasos(
    BuildContext context,
    CarritoVentaState c,
    VentaPerfilEntity p,
    bool ancho,
  ) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(carritoVentaProvider.notifier);
    final edicion = c.enEdicion;
    final tipo = edicion ? 'OF' : c.tipoDoc;
    final puedeAgregar = c.codEmpresa != null && (edicion || c.cliente != null);

    return [
      if (edicion)
        CabeceraEdicion(
          empresa: nombreEmpresa(c.codEmpresa ?? 1),
          colorEmpresa: colorEmpresa(c.codEmpresa ?? 1),
          cliente: c.oferta!.datoCliente,
          codCliente: c.oferta!.codCliente,
          ciudad: p.nomCiudad,
        )
      else if (p.nomCiudad != null)
        Padding(
          padding: const EdgeInsets.only(bottom: Esp.m),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: cs.tertiaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(Esquina.pastilla),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: cs.onTertiaryContainer,
                  ),
                  const SizedBox(width: Esp.s),
                  Flexible(
                    child: Text(
                      'Pides con almacenes y precios de ${p.nomCiudad}',
                      style: TextStyle(
                        color: cs.onTertiaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      if (!edicion)
        PasoCard(
          completo: c.cliente != null,
          icono: Icons.assignment_rounded,
          titulo: 'Datos del pedido',
          color: cs.primary,
          child: DatosPedido(
            tipo: tipo,
            onTipo: notifier.ponerTipo,
            empresas: p.empresas,
            codEmpresa: c.codEmpresa,
            onEmpresa: _cambiarEmpresa,
            cliente:
                c.cliente == null
                    ? null
                    : (c.cliente!.datoCliente.isEmpty
                        ? c.cliente!.razonSocial
                        : c.cliente!.datoCliente),
            detalleCliente:
                c.cliente == null
                    ? null
                    : '${c.cliente!.codCliente} · NIT ${c.cliente!.nit}'
                        '${c.cliente!.datoCiudad.isEmpty ? '' : ' · ${c.cliente!.datoCiudad}'}',
            onCliente:
                c.codEmpresa == null
                    ? null
                    : () => _elegirCliente(c.codEmpresa!),
          ),
        ),
      PasoCard(
        completo: !c.vacio,
        icono: Icons.inventory_2_rounded,
        titulo: 'Artículos',
        color: Colors.deepPurple.shade600,
        accion: FilledButton.icon(
          onPressed:
              puedeAgregar
                  ? () => mostrarSelectorArticulo(context, c.codEmpresa!)
                  : null,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Agregar'),
        ),
        child:
            c.vacio
                ? VacioPedido(
                  icono: Icons.add_shopping_cart_rounded,
                  texto:
                      puedeAgregar
                          ? 'Aún no hay artículos. Toca "Agregar" para buscarlos.'
                          : 'Elige el cliente para poder agregar artículos.',
                )
                : Column(
                  children: [
                    if (ancho) const CabeceraLineas(),
                    for (final l in c.lineas)
                      LineaPedidoCard(
                        key: ValueKey(l.codArticulo),
                        linea: l,
                        precioEditable: true,
                        esOrden: tipo == 'OV',
                        color: colorEmpresa(c.codEmpresa ?? 1),
                        ancho: ancho,
                      ),
                  ],
                ),
      ),
      PasoCard(
        icono: Icons.notes_rounded,
        titulo: 'Observaciones',
        color: Colors.blueGrey.shade600,
        child: TextField(
          controller: _obs,
          maxLines: 2,
          maxLength: 254,
          decoration: const InputDecoration(
            hintText: 'Salen en el PDF y en SAP (opcional)',
            border: OutlineInputBorder(),
          ),
          onChanged: notifier.ponerObs,
        ),
      ),
    ];
  }
}
