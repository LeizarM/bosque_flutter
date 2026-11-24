import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/formacion_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_formacion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FormacionSecccion extends ConsumerWidget {
  final int codEmpleado;
  final bool habilitarEdicion;

  const FormacionSecccion({
    super.key,
    required this.codEmpleado,
    required this.habilitarEdicion,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    return FichaSeccionCard<FormacionEntity>(
      titulo: 'Formación',
      icono: Icons.school_outlined,
      etiquetaAgregar: 'Agregar formación',
      datos: ref.watch(formacionProvider(codEmpleado)),
      onReintentar: () => ref.invalidate(formacionProvider(codEmpleado)),
      textoVacio: 'No hay formaciones registradas',
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (f) => _abrirFormulario(context, ref, f),
      onEliminar: (f) => repo.eliminarFormacion(f.codFormacion),
      invalidarAlEliminar: [formacionProvider(codEmpleado)],
      tituloEliminar: 'Eliminar Formación',
      preguntaEliminar: '¿Está seguro que desea eliminar esta Formación?',
      mensajeEliminado: 'Formación eliminada correctamente.',
      itemBuilder: (context, f) => _FormacionItem(formacion: f),
    );
  }

  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    FormacionEntity? formacion,
  ]) {
    showFichaFormDialog(
      context: context,
      completoEnMovil: true,
      builder:
          (ctx) => FormularioFormacion(
            title: formacion == null ? 'Agregar Formación' : 'Editar Formación',
            codEmpleado: codEmpleado,
            isEditing: formacion != null,
            formacion: formacion,
            onSave: (f) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarFormacion(f);
              ref.invalidate(formacionProvider(codEmpleado));
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _FormacionItem extends StatelessWidget {
  const _FormacionItem({required this.formacion});

  final FormacionEntity formacion;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    final estilo = FichaDato.estiloValor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FichaDato(
          icon: Icons.school,
          etiqueta: 'Descripción',
          valor: formatText(formacion.descripcion, desk),
          destacado: true,
          maxLines: 4,
        ),
        const SizedBox(height: 8),
        FichaDatosGrid(
          children: [
            FichaDato(
              icon: Icons.business,
              etiqueta: 'Institución',
              valor: formacion.institucion,
            ),
            FichaDato(
              icon: Icons.timer,
              etiqueta: 'Duración',
              valor: '${formacion.duracion}',
            ),
            FichaDato(
              icon: Icons.timelapse,
              etiqueta: 'Tipo duración',
              child: DisplayValue(
                code: formacion.tipoDuracion,
                provider: obtenerTipoDuracionFormacionProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => formatText(t.nombre, desk),
                fallback: '',
                style: estilo,
              ),
            ),
            FichaDato(
              icon: Icons.category,
              etiqueta: 'Tipo formación',
              child: DisplayValue(
                code: formacion.tipoFormacion,
                provider: obtenerTipoFormacionProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => formatText(t.nombre, desk),
                fallback: '',
                style: estilo,
              ),
            ),
            FichaDato(
              icon: Icons.calendar_today,
              etiqueta: 'Fecha de finalización',
              valor: FechaUtils.formatDate(formacion.fechaFormacion),
            ),
          ],
        ),
      ],
    );
  }
}
