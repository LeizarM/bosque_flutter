import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/experiencia_laboral_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_experiencia_laboral.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExperienciaLaboralSeccion extends ConsumerWidget {
  final int codEmpleado;
  final bool habilitarEdicion;

  const ExperienciaLaboralSeccion({
    super.key,
    required this.codEmpleado,
    required this.habilitarEdicion,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    return FichaSeccionCard<ExperienciaLaboralEntity>(
      titulo: 'Experiencia Laboral',
      icono: Icons.work_outline,
      etiquetaAgregar: 'Agregar experiencia',
      datos: ref.watch(experienciaLaboralProvider(codEmpleado)),
      onReintentar:
          () => ref.invalidate(experienciaLaboralProvider(codEmpleado)),
      textoVacio: 'No hay experiencia laboral registrada',
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (e) => _abrirFormulario(context, ref, e),
      onEliminar: (e) => repo.eliminarExpLab(e.codExperienciaLaboral),
      invalidarAlEliminar: [experienciaLaboralProvider(codEmpleado)],
      tituloEliminar: 'Eliminar Experiencia Laboral',
      preguntaEliminar:
          '¿Está seguro que desea eliminar esta Experiencia Laboral?',
      mensajeEliminado: 'Experiencia laboral eliminada correctamente.',
      itemBuilder: (context, e) => _ExperienciaItem(exp: e),
    );
  }

  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    ExperienciaLaboralEntity? exp,
  ]) {
    showFichaFormDialog(
      context: context,
      completoEnMovil: true,
      builder:
          (ctx) => FormularioExperienciaLaboral(
            title:
                exp == null
                    ? 'Agregar Experiencia Laboral'
                    : 'Editar Experiencia Laboral',
            codEmpleado: codEmpleado,
            isEditing: exp != null,
            experienciaLaboral: exp,
            onSave: (e) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarExpLaboral(e);
              ref.invalidate(experienciaLaboralProvider(codEmpleado));
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _ExperienciaItem extends StatelessWidget {
  const _ExperienciaItem({required this.exp});

  final ExperienciaLaboralEntity exp;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FichaDato(
          icon: Icons.business_rounded,
          etiqueta: 'Empresa',
          valor: formatText(exp.nombreEmpresa, desk),
          destacado: true,
          maxLines: 2,
        ),
        const SizedBox(height: 8),
        FichaDatosGrid(
          children: [
            FichaDato(
              icon: Icons.work_rounded,
              etiqueta: 'Cargo',
              valor: formatText(exp.cargo, desk),
            ),
            FichaDato(
              icon: Icons.phone,
              etiqueta: 'Teléfono referencia',
              valor: exp.nroReferencia,
            ),
            FichaDato(
              icon: Icons.calendar_today,
              etiqueta: 'Fecha de inicio',
              valor: FechaUtils.formatDate(exp.fechaInicio),
            ),
            FichaDato(
              icon: Icons.calendar_today,
              etiqueta: 'Fecha de finalización',
              valor: FechaUtils.formatDate(exp.fechaFin),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FichaDato(
          icon: Icons.description,
          etiqueta: 'Descripción',
          valor: formatText(exp.descripcion, desk),
          maxLines: 5,
        ),
      ],
    );
  }
}
