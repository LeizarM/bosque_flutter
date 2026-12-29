import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/ciudad_venta_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alta, cambio y baja del ejecutivo comercial de un usuario
/// (`tvta_VendedorUsuario`): con qué vendedor de SAP y desde qué ciudad hace
/// pedidos. Sin esta marca, el usuario no ve los botones de pedido (salvo admin).
class EjecutivoComercialPanel extends ConsumerStatefulWidget {
  final LoginEntity usuario;
  final List<CiudadVentaEntity> ciudades;
  const EjecutivoComercialPanel({
    super.key,
    required this.usuario,
    required this.ciudades,
  });

  @override
  ConsumerState<EjecutivoComercialPanel> createState() =>
      _EjecutivoComercialPanelState();
}

class _EjecutivoComercialPanelState
    extends ConsumerState<EjecutivoComercialPanel> {
  bool _editando = false;
  bool _guardando = false;
  int? _idVendedor;
  int? _codCiudad;

  void _editar(VentaVinculoEntity? v) => setState(() {
    _editando = true;
    _idVendedor = v?.idVendedor;
    _codCiudad = v?.codCiudad;
  });

  Future<void> _guardar(VentaVinculoEntity? actual) async {
    if (_idVendedor == null || _codCiudad == null) {
      mostrarAviso(
        context,
        'Elige el vendedor y la ciudad.',
        tono: TonoAviso.error,
      );
      return;
    }
    setState(() => _guardando = true);
    try {
      await ref
          .read(ventaPedidoRepositoryProvider)
          .guardarVinculo(
            idVU: actual?.idVU,
            codUsuario: widget.usuario.codUsuario,
            idVendedor: _idVendedor!,
            codCiudad: _codCiudad!,
          );
      ref.invalidate(vinculosVentaProvider);
      if (!mounted) return;
      setState(() => _editando = false);
      mostrarAviso(context, 'Permiso de pedidos guardado.');
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _quitar(VentaVinculoEntity v) async {
    final ok = await confirmar(
      context,
      titulo: 'Quitar permiso de pedidos',
      detalle:
          'El usuario deja de poder crear pedidos de venta en SAP. '
          'Sus pedidos anteriores no se tocan.',
      textoConfirmar: 'Quitar',
      destructiva: true,
    );
    if (!ok) return;
    setState(() => _guardando = true);
    try {
      await ref.read(ventaPedidoRepositoryProvider).eliminarVinculo(v.idVU!);
      ref.invalidate(vinculosVentaProvider);
      if (mounted) mostrarAviso(context, 'Permiso de pedidos quitado.');
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final vinculos = ref.watch(vinculosVentaProvider);
    final color = Colors.teal.shade700;

    return Container(
      margin: const EdgeInsets.only(top: Esp.l),
      padding: const EdgeInsets.all(Esp.l),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Esquina.media),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_rounded, color: color),
              const SizedBox(width: Esp.s),
              Expanded(
                child: Text(
                  'Pedidos de venta en SAP',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Esp.xs),
          Text(
            'Permite crear ofertas de venta y órdenes de venta en SAP. Se '
            'necesita su vendedor de SAP y la única ciudad con la que pide.',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: Esp.m),
          vinculos.when(
            loading:
                () => const Padding(
                  padding: EdgeInsets.all(Esp.m),
                  child: LinearProgressIndicator(),
                ),
            error: (e, _) => Text(textoParaUsuario(e)),
            data: (lista) {
              final v =
                  lista
                      .where((x) => x.codUsuario == widget.usuario.codUsuario)
                      .firstOrNull;
              if (_editando) return _formulario(v);
              if (v == null) return _sinVinculo();
              return _resumen(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _sinVinculo() => Wrap(
    spacing: Esp.m,
    runSpacing: Esp.s,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text('No puede crear ofertas ni órdenes de venta.'),
      FilledButton.tonalIcon(
        onPressed: () => _editar(null),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Permitir ofertas y órdenes de venta'),
      ),
    ],
  );

  Widget _resumen(VentaVinculoEntity v) {
    final cs = Theme.of(context).colorScheme;
    Widget dato(IconData i, String t, String valor) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(i, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: Esp.s),
          Text('$t  ', style: TextStyle(color: cs.onSurfaceVariant)),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Esp.s),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: Colors.green.shade700,
              ),
              const SizedBox(width: Esp.s),
              Text(
                'Puede crear ofertas y órdenes de venta',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.green.shade800,
                ),
              ),
            ],
          ),
        ),
        dato(Icons.person_pin_rounded, 'Vendedor SAP', v.nomVenSAP),
        dato(
          Icons.apartment_rounded,
          'Código en SAP',
          'IPX ${v.codVenIMPEXPAP ?? 'sin código'}  ·  ESP ${v.codVenESPPAPEL ?? 'sin código'}  ·  PRODPAP ${v.codVenPRODPAP ?? 'sin código'}',
        ),
        dato(
          Icons.location_on_rounded,
          'Ciudad',
          v.nomCiudad.isEmpty ? 'Sin ciudad' : v.nomCiudad,
        ),
        const SizedBox(height: Esp.m),
        Wrap(
          spacing: Esp.s,
          children: [
            OutlinedButton.icon(
              onPressed: _guardando ? null : () => _editar(v),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Cambiar'),
            ),
            TextButton.icon(
              onPressed: _guardando ? null : () => _quitar(v),
              style: TextButton.styleFrom(foregroundColor: cs.error),
              icon: const Icon(Icons.person_remove_rounded, size: 18),
              label: const Text('Quitar'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _formulario(VentaVinculoEntity? actual) {
    final cs = Theme.of(context).colorScheme;
    final vendedores = ref.watch(vendedoresVentaProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        vendedores.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(textoParaUsuario(e)),
          data: (lista) {
            final elegido =
                lista.where((x) => x.idVendedor == _idVendedor).firstOrNull;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownMenu<int>(
                  expandedInsets: EdgeInsets.zero,
                  enableFilter: true,
                  requestFocusOnTap: true,
                  label: const Text('Vendedor de SAP'),
                  leadingIcon: const Icon(Icons.person_pin_rounded),
                  initialSelection: _idVendedor,
                  dropdownMenuEntries: [
                    for (final x in lista)
                      DropdownMenuEntry(
                        value: x.idVendedor,
                        label: x.nomVenSAP,
                      ),
                  ],
                  onSelected: (v) => setState(() => _idVendedor = v),
                ),
                if (elegido != null &&
                    (elegido.codVenIMPEXPAP == null ||
                        elegido.codVenESPPAPEL == null ||
                        elegido.codVenPRODPAP == null))
                  Padding(
                    padding: const EdgeInsets.only(top: Esp.xs),
                    child: Text(
                      'Sin código en ${[if (elegido.codVenIMPEXPAP == null) 'IPX', if (elegido.codVenESPPAPEL == null) 'ESP', if (elegido.codVenPRODPAP == null) 'PRODPAP'].join(', ')}: no podrá pedir en esa empresa.',
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: Esp.m),
        DropdownMenu<int>(
          expandedInsets: EdgeInsets.zero,
          label: const Text('Ciudad con la que pide'),
          leadingIcon: const Icon(Icons.location_on_rounded),
          initialSelection: _codCiudad,
          dropdownMenuEntries: [
            for (final c in widget.ciudades)
              DropdownMenuEntry(value: c.codCiudad, label: c.ciudad),
          ],
          onSelected: (v) => setState(() => _codCiudad = v),
        ),
        const SizedBox(height: Esp.l),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed:
                  _guardando ? null : () => setState(() => _editando = false),
              child: const Text('Cancelar'),
            ),
            const SizedBox(width: Esp.s),
            FilledButton.icon(
              onPressed: _guardando ? null : () => _guardar(actual),
              icon:
                  _guardando
                      ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.onPrimary,
                        ),
                      )
                      : const Icon(Icons.save_rounded),
              label: const Text('Guardar'),
            ),
          ],
        ),
      ],
    );
  }
}
