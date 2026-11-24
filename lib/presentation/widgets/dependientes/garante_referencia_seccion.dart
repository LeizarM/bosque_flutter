import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/domain/entities/garante_referencia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_garante_referencia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GaranteReferenciaSeccion extends ConsumerWidget {
  final int codEmpleado;
  final bool habilitarEdicion;

  /// 'gar' solo garantes, 'ref' solo referencias, cualquier otro valor ambos.
  final String filtroTipo;

  const GaranteReferenciaSeccion({
    super.key,
    required this.codEmpleado,
    required this.habilitarEdicion,
    this.filtroTipo = 'todos',
  });

  static bool _esGarante(GaranteReferenciaEntity g) => g.tipo == 'gar';
  static bool _esReferencia(GaranteReferenciaEntity g) => g.tipo == 'ref';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    final (grupos, vacio) = switch (filtroTipo) {
      'gar' => ({'GARANTES': _esGarante}, 'No hay garantes registrados.'),
      'ref' => (
        {'REFERENCIAS': _esReferencia},
        'No hay referencias registradas.',
      ),
      _ => (
        {'GARANTES': _esGarante, 'REFERENCIAS': _esReferencia},
        'No hay garantes ni referencias registrados.',
      ),
    };

    return FichaSeccionCard<GaranteReferenciaEntity>(
      titulo: 'Garante/Referencia',
      datos: ref.watch(obtenerGaranteReferenciaProvider(codEmpleado)),
      onReintentar:
          () => ref.invalidate(obtenerGaranteReferenciaProvider(codEmpleado)),
      grupos: grupos,
      textoVacio: vacio,
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (g) => _abrirFormulario(context, ref, g),
      // El SP renueva la revisión de referencias: alertas y menú al día.
      onEliminar: (g) async {
        await repo.eliminarGarRef(g.codGarante);
        await refrescarFichaYMenu(ref, codEmpleado);
      },
      invalidarAlEliminar: [obtenerGaranteReferenciaProvider(codEmpleado)],
      permisoEliminar: 'btnEliminarGaranteReferencia',
      icono: Icons.handshake_outlined,
      etiquetaAgregar: 'Agregar',
      tituloEliminar: 'Eliminar Garante/Referencia',
      preguntaEliminar:
          '¿Está seguro que desea eliminar esta Garante/Referencia?',
      mensajeEliminado: 'Garante o referencia eliminado correctamente.',
      itemBuilder: (context, g) => _GaranteItem(garante: g),
    );
  }

  /// Alta o edición. Si el SP rechaza (máximo 4, duplicado, permisos…), el
  /// formulario muestra el mensaje y no se cierra.
  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    GaranteReferenciaEntity? garante,
  ]) {
    showFichaFormDialog(
      context: context,
      completoEnMovil: true,
      builder:
          (ctx) => FormularioGaranteReferencia(
            title:
                garante == null
                    ? 'Agregar Garante/Referencia'
                    : 'Editar Garante/Referencia',
            codEmpleado: codEmpleado,
            isEditing: garante != null,
            garanteReferencia: garante,
            onSave: (g) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarGaranteReferencia(g);
              ref.invalidate(obtenerGaranteReferenciaProvider(codEmpleado));
              await refrescarFichaYMenu(ref, codEmpleado);
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _GaranteItem extends StatelessWidget {
  const _GaranteItem({required this.garante});

  final GaranteReferenciaEntity garante;

  @override
  Widget build(BuildContext context) {
    const sinRegistro = 'Sin registro';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FichaDato(
          icon: Icons.person_rounded,
          etiqueta: 'Nombre completo',
          valor: garante.nombreCompleto ?? sinRegistro,
          destacado: true,
          maxLines: 2,
        ),
        const SizedBox(height: 8),
        FichaDatosGrid(
          maxColumnas: 2,
          children: [
            FichaDato(
              icon: Icons.home,
              etiqueta: 'Domicilio',
              valor: garante.direccionDomicilio ?? sinRegistro,
              maxLines: 3,
            ),
            FichaDato(
              icon: Icons.work_rounded,
              etiqueta: 'Dirección de trabajo',
              valor: garante.direccionTrabajo,
              maxLines: 3,
            ),
            FichaDato(
              icon: Icons.business_rounded,
              etiqueta: 'Empresa',
              valor: garante.empresaTrabajo,
            ),
            FichaDato(
              icon: Icons.group_rounded,
              etiqueta: 'Tipo garante/referencia',
              child: DisplayValue(
                code: garante.tipo,
                provider: obtenerTipoGaranteReferenciaProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => t.nombre,
                fallback: 'No encontrado',
                style: FichaDato.estiloValor(context),
              ),
            ),
            FichaDato(
              icon: Icons.note_rounded,
              etiqueta: 'Observación',
              valor: garante.observacion,
              maxLines: 5,
            ),
            FichaDato(
              icon: Icons.person_rounded,
              etiqueta: 'Empleado',
              valor: garante.esEmpleado ?? sinRegistro,
            ),
            FichaDato(
              icon: Icons.phone,
              etiqueta: 'Teléfonos',
              valor: garante.telefonos ?? sinRegistro,
              maxLines: 2,
            ),
          ],
        ),
      ],
    );
  }
}
