import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/domain/entities/dependiente_entity.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_dependientes.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_ubicacion_mapa.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/telefono_secccion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Abre el formulario de alta (sin [dependiente]) o edición de un dependiente.
///
/// Persona y dependiente se guardan en una sola transacción
/// (p_abm_Dependiente). Si el SP rechaza, el formulario muestra su mensaje y
/// no se cierra.
Future<void> abrirFormularioDependiente(
  BuildContext context,
  WidgetRef ref, {
  required int codEmpleado,
  DependienteEntity? dependiente,
  PersonaEntity? persona,
}) {
  final editando = dependiente != null;
  return showFichaFormDialog(
    context: context,
    completoEnMovil: true,
    builder:
        (ctx) => DependienteForm(
          title: editando ? 'Editar Dependiente' : 'Nuevo Dependiente',
          dependiente: dependiente,
          persona: persona,
          codEmpleado: codEmpleado,
          isEditing: editando,
          onSave: (dep, per) async {
            await ref
                .read(fichaTrabajadorRepositoryProvider)
                .registrarDependiente(dep, persona: per);
            if (!context.mounted) return;
            ref.invalidate(dependientesProvider(codEmpleado));
            ref.invalidate(empleadosDependientesProvider);
            if (editando) {
              ref.invalidate(obtenerPersonaProvider(dep.codPersona));
            }
            // p_abm_Dependiente renovó la revisión de referencias.
            await refrescarFichaYMenu(ref, codEmpleado);
          },
          onCancel: () => Navigator.of(ctx).pop(),
        ),
  );
}

/// Tarjeta de un dependiente, igual en web y móvil: cabecera con sus datos y
/// acciones, y al desplegarla sus teléfonos ([TelefonoSection]) y su ubicación
/// (en dos columnas si hay ancho, apilados si no).
class DependienteCard extends ConsumerStatefulWidget {
  const DependienteCard({
    super.key,
    required this.dependiente,
    required this.codEmpleado,
    required this.habilitarEdicion,
    this.expandido = false,
  });

  final DependienteEntity dependiente;
  final int codEmpleado;
  final bool habilitarEdicion;

  /// Si arranca desplegada.
  final bool expandido;

  @override
  ConsumerState<DependienteCard> createState() => _DependienteCardState();
}

class _DependienteCardState extends ConsumerState<DependienteCard> {
  late bool _abierta = widget.expandido;

  DependienteEntity get _dep => widget.dependiente;

  /// Nombre de un código de catálogo (v_tipos); el código mismo si no carga.
  String _nombre<T>(
    AsyncValue<List<T>> catalogo,
    String codigo,
    String Function(T) cod,
    String Function(T) nombre,
  ) {
    for (final t in catalogo.valueOrNull ?? <T>[]) {
      if (cod(t) == codigo) return nombre(t);
    }
    return codigo;
  }

  Future<void> _editar() async {
    try {
      final persona = await ref.read(
        obtenerPersonaProvider(_dep.codPersona).future,
      );
      if (!mounted) return;
      await abrirFormularioDependiente(
        context,
        ref,
        codEmpleado: widget.codEmpleado,
        dependiente: _dep,
        persona: persona,
      );
    } catch (e) {
      if (mounted) avisar(context, textoParaUsuario(e), esError: true);
    }
  }

  /// Quién puede eliminar lo decide p_abm_Dependiente; si rechaza, executeABM
  /// muestra su mensaje tal cual.
  Future<void> _eliminar() {
    return executeABM(
      ref: ref,
      context: context,
      requireConfirmation: true,
      confirmationTitle: 'Confirmar eliminación',
      confirmationMessage: '¿Está seguro de eliminar este dependiente?',
      confirmButtonText: 'Eliminar',
      // El menú se recarga dentro de la operación: después la tarjeta se
      // desmonta (la lista ya no la trae) y su ref deja de servir.
      operation: () async {
        await ref
            .read(fichaTrabajadorRepositoryProvider)
            .eliminarDependiente(_dep.codDependiente);
        await refrescarFichaYMenu(ref, widget.codEmpleado);
      },
      providersToInvalidate: [
        dependientesProvider(widget.codEmpleado),
        empleadosDependientesProvider,
        fichaCompletitudProvider(widget.codEmpleado),
      ],
      successMessage: 'Dependiente eliminado correctamente.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = FichaPaleta.of(context);
    final activo = _dep.esActivo == '1';
    final parentesco = _nombre(
      ref.watch(parentescosProvider),
      _dep.parentesco,
      (t) => t.codTipos,
      (t) => t.nombre.toUpperCase(),
    );
    final estado = _nombre(
      ref.watch(tipoActivoProvider),
      _dep.esActivo,
      (t) => t.codTipos,
      (t) => t.nombre,
    );
    // Solo se edita la persona de un dependiente que no es empleado activo.
    final puedeEditar =
        widget.habilitarEdicion &&
        (_dep.empActivo == null || _dep.empActivo == 0);

    final cs = Theme.of(context).colorScheme;
    final inicial =
        _dep.nombreCompleto.trim().isEmpty
            ? '?'
            : _dep.nombreCompleto.trim()[0].toUpperCase();

    return FichaTarjeta(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => setState(() => _abierta = !_abierta),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: cs.primaryContainer,
                      foregroundColor: cs.onPrimaryContainer,
                      child: Text(
                        inicial,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _dep.nombreCompleto,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FichaDato.estiloValor(
                              context,
                              destacado: true,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              FichaChip(
                                texto: parentesco,
                                icono: Icons.family_restroom,
                              ),
                              FichaChip(
                                texto: '${_dep.edad} años',
                                icono: Icons.cake_outlined,
                              ),
                              FichaChip(
                                texto: estado,
                                icono:
                                    activo ? Icons.check_circle : Icons.cancel,
                                color:
                                    activo
                                        ? FichaEstadoActivo.verde(context)
                                        : cs.error,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    FichaAccionesItem(
                      onEditar: puedeEditar ? _editar : null,
                      onEliminar: _eliminar,
                      permisoEliminar: 'btnEliminarReferencia',
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AnimatedRotation(
                        turns: _abierta ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.expand_more,
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_abierta) ...[
            Divider(height: 1, color: FichaPaleta.divisor(context)),
            Padding(padding: const EdgeInsets.all(12), child: _detalle()),
          ],
        ],
      ),
    );
  }

  /// Teléfonos y ubicación. Solo se construye (y consulta) al desplegar.
  Widget _detalle() {
    final telefonos = TelefonoSection(
      codPersona: _dep.codPersona,
      habilitarEdicion: widget.habilitarEdicion,
      conTarjeta: false,
    );
    final ubicacion = FichaTarjeta(
      titulo: 'Ubicación',
      icono: Icons.location_on_outlined,
      conTarjeta: false,
      child: ref
          .watch(obtenerPersonaProvider(_dep.codPersona))
          .when(
            data: (p) => FichaUbicacionMapa(lat: p.lat, lng: p.lng, alto: 200),
            loading:
                () => const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                ),
            error:
                (e, _) => MensajeError(
                  error: e,
                  compacto: true,
                  onReintentar:
                      () => ref.invalidate(
                        obtenerPersonaProvider(_dep.codPersona),
                      ),
                ),
          ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [telefonos, const SizedBox(height: 16), ubicacion],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: telefonos),
            const SizedBox(width: 24),
            Expanded(flex: 3, child: ubicacion),
          ],
        );
      },
    );
  }
}
