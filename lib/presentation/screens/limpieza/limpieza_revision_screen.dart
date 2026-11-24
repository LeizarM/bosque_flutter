import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_revision.dart';

/// Revisión mensual de limpieza (`tacTareas/RevisionLimpieza`): quien revisa
/// ve por predio lo esperado y lo cumplido, y lo aprueba u observa.
class LimpiezaRevisionScreen extends ConsumerStatefulWidget {
  const LimpiezaRevisionScreen({
    super.key,
    this.idBitTarea,
    this.fecha,
    this.nombreTarea,
  });

  /// Ocurrencia mensual del revisor; viaja en cada revisión para cerrar la tarea.
  final int? idBitTarea;

  /// `fechaPresentacion` de la tarea: se revisa el mes anterior a ella.
  final DateTime? fecha;
  final String? nombreTarea;

  @override
  ConsumerState<LimpiezaRevisionScreen> createState() =>
      _LimpiezaRevisionScreenState();
}

class _LimpiezaRevisionScreenState
    extends ConsumerState<LimpiezaRevisionScreen> {
  // Por defecto el mes anterior a la fecha de la tarea (o a hoy): el que se revisa.
  late int _anio;
  late int _mes;
  int? _sucursal;

  @override
  void initState() {
    super.initState();
    final base = widget.fecha ?? DateTime.now();
    final previo = DateTime(base.year, base.month - 1);
    _anio = previo.year;
    _mes = previo.month;
  }

  FiltroRevision get _filtro => (
    anio: _anio,
    mes: _mes,
    codSucursal: _sucursal,
  );

  void _refrescar() => ref.invalidate(resumenRevisionProvider(_filtro));

  Future<void> _revisar(RevisionMensualEntity r, bool compacto) async {
    final ok = await mostrarDialogoRevision(
      context,
      compacto: compacto,
      revision: r,
      idBitTarea:
          widget.idBitTarea == null ? null : BigInt.from(widget.idBitTarea!),
    );
    if (ok == true) _refrescar();
  }

  Future<void> _eliminar(RevisionMensualEntity r) async {
    final si = await confirmar(
      context,
      titulo: 'Eliminar revisión',
      detalle:
          'Se quita la revisión de ${r.nombrePredio} de '
          '${mesesLimpieza[(r.mes - 1).clamp(0, 11)]} ${r.anio}. '
          'El predio vuelve a quedar pendiente.',
      textoConfirmar: 'Eliminar',
      destructiva: true,
    );
    if (!si || !mounted) return;
    final ok = await ejecutarEscritura(
      context,
      () => ref.read(limpiezaRepoProvider).eliminarRevision(r.idRevision!),
      exito: 'Revisión eliminada',
    );
    if (ok) _refrescar();
  }

  @override
  Widget build(BuildContext context) {
    final datos = ref.watch(resumenRevisionProvider(_filtro));
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final compacto = Aire.de(c.maxWidth) == Aire.justo;
          return Column(
            children: [
              EncabezadoLimpieza(
                icono: Icons.fact_check_outlined,
                titulo: widget.nombreTarea ?? 'Revisión de limpieza',
                compacto: compacto,
                acciones: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _refrescar,
                  ),
                ],
                filtros: _Filtros(
                  compacto: compacto,
                  anio: _anio,
                  mes: _mes,
                  sucursal: _sucursal,
                  onAnio: (v) => setState(() => _anio = v),
                  onMes: (v) => setState(() => _mes = v),
                  onSucursal: (v) => setState(() => _sucursal = v),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: datos.when(
                  loading: () => const EsqueletoLista(),
                  error:
                      (e, _) =>
                          MensajeError(error: e, onReintentar: _refrescar),
                  data: (lista) {
                    if (lista.isEmpty) {
                      return const VacioLimpieza(
                        texto: 'No hay predios para revisar en este período.',
                        icono: Icons.fact_check_outlined,
                      );
                    }
                    return ListView(
                      padding: EdgeInsets.all(compacto ? Esp.m : Esp.xl),
                      children: [
                        _Resumen(lista: lista),
                        const SizedBox(height: Esp.m),
                        if (compacto)
                          for (final r in lista)
                            TarjetaRevisionMovil(
                              key: ValueKey(r.idPredio),
                              r: r,
                              onRevisar: () => _revisar(r, true),
                              onDetalle:
                                  () => mostrarDetallePredio(
                                    context,
                                    compacto: true,
                                    revision: r,
                                  ),
                              onEliminar: () => _eliminar(r),
                            )
                        else
                          Card(
                            elevation: 0,
                            margin: EdgeInsets.zero,
                            color: context.cs.surface,
                            shape: contornoSuperficie(context.cs),
                            clipBehavior: Clip.antiAlias,
                            child: TablaRevision(
                              lista: lista,
                              onRevisar: (r) => _revisar(r, false),
                              onDetalle:
                                  (r) => mostrarDetallePredio(
                                    context,
                                    compacto: false,
                                    revision: r,
                                  ),
                              onEliminar: _eliminar,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.compacto,
    required this.anio,
    required this.mes,
    required this.sucursal,
    required this.onAnio,
    required this.onMes,
    required this.onSucursal,
  });

  final bool compacto;
  final int anio;
  final int mes;
  final int? sucursal;
  final ValueChanged<int> onAnio;
  final ValueChanged<int> onMes;
  final ValueChanged<int?> onSucursal;

  @override
  Widget build(BuildContext context) {
    final actual = DateTime.now().year;
    final mesCampo = DropdownButtonFormField<int>(
      isExpanded: true,
      value: mes,
      decoration: const InputDecoration(
        labelText: 'Mes',
        border: OutlineInputBorder(),
      ),
      items: [
        for (var m = 1; m <= 12; m++)
          DropdownMenuItem(value: m, child: Text(mesesLimpieza[m - 1])),
      ],
      onChanged: (v) => v == null ? null : onMes(v),
    );
    final anioCampo = DropdownButtonFormField<int>(
      isExpanded: true,
      value: anio,
      decoration: const InputDecoration(
        labelText: 'Año',
        border: OutlineInputBorder(),
      ),
      items: [
        for (var y = actual - 3; y <= actual; y++)
          DropdownMenuItem(value: y, child: Text('$y')),
      ],
      onChanged: (v) => v == null ? null : onAnio(v),
    );
    final sucCampo = SelectorSucursal(
      valor: sucursal,
      todas: true,
      onChanged: onSucursal,
    );

    if (compacto) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(flex: 3, child: mesCampo),
              const SizedBox(width: Esp.s),
              Expanded(flex: 2, child: anioCampo),
            ],
          ),
          const SizedBox(height: Esp.s),
          sucCampo,
        ],
      );
    }
    return Row(
      children: [
        SizedBox(width: 170, child: mesCampo),
        const SizedBox(width: Esp.m),
        SizedBox(width: 120, child: anioCampo),
        const SizedBox(width: Esp.m),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: sucCampo,
          ),
        ),
      ],
    );
  }
}

/// Cuántos predios hay en cada estado: el filtro mental de quien revisa.
class _Resumen extends StatelessWidget {
  const _Resumen({required this.lista});

  final List<RevisionMensualEntity> lista;

  @override
  Widget build(BuildContext context) {
    int cuenta(int e) => lista.where((r) => r.estado == e).length;
    return Wrap(
      spacing: Esp.m,
      runSpacing: Esp.s,
      children: [
        for (final e in [
          RevisionMensualEntity.pendiente,
          RevisionMensualEntity.aprobado,
          RevisionMensualEntity.observado,
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InsigniaRevision(estado: e),
              const SizedBox(width: Esp.xs),
              Text('${cuenta(e)}', style: context.numero(fuerte: true)),
            ],
          ),
      ],
    );
  }
}
