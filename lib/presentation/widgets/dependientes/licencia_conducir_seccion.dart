import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/licencia_conducir_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_licencia_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_licencia_conducir.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LicenciaConducirSeccion extends ConsumerWidget {
  final int codPersona;
  final bool habilitarEdicion;

  /// Empleado dueño de la ficha. Con > 0 se muestran las alertas 'licencia'
  /// del servidor (LICENCIA_VENCIDA) y se refrescan al guardar o eliminar.
  final int codEmpleadoFicha;

  const LicenciaConducirSeccion({
    super.key,
    required this.codPersona,
    required this.habilitarEdicion,
    this.codEmpleadoFicha = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(registroEmpleadoRepositoryProvider);
    return FichaSeccionCard<LicenciaConducirEntity>(
      titulo: 'Licencias de conducir',
      icono: Icons.directions_car_outlined,
      etiquetaAgregar: 'Agregar licencia',
      datos: ref.watch(obtenerLicenciasConducirProvider(codPersona)),
      onReintentar:
          () => ref.invalidate(obtenerLicenciasConducirProvider(codPersona)),
      textoVacio: 'No hay licencias de conducir registradas',
      codEmpleadoFicha: codEmpleadoFicha,
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (l) => _abrirFormulario(context, ref, l),
      onEliminar: (l) => repo.eliminarLicenciaConducir(l.codLicencia),
      invalidarAlEliminar: [obtenerLicenciasConducirProvider(codPersona)],
      tituloEliminar: 'Eliminar Licencia',
      preguntaEliminar:
          '¿Está seguro que desea eliminar esta licencia de conducir?',
      mensajeEliminado: 'Licencia eliminada correctamente',
      itemBuilder: (context, l) => _LicenciaItem(licencia: l),
    );
  }

  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    LicenciaConducirEntity? licencia,
  ]) {
    final user = ref.read(userProvider);
    showFichaFormDialog(
      context: context,
      builder:
          (ctx) => FormularioLicenciaConducir(
            title:
                licencia == null
                    ? 'Agregar Licencia de Conducir'
                    : 'Editar Licencia de Conducir',
            licenciaInicial: licencia,
            codPersona: codPersona,
            audUsuario: user?.codUsuario ?? 0,
            isEditing: licencia != null,
            onSave: (l) async {
              await ref
                  .read(registroEmpleadoRepositoryProvider)
                  .registrarLicenciaConducir(l);
              ref.invalidate(obtenerLicenciasConducirProvider(codPersona));
              // El borrado ya lo refresca FichaSeccionCard con codEmpleadoFicha.
              if (codEmpleadoFicha > 0) {
                ref.invalidate(fichaCompletitudProvider(codEmpleadoFicha));
              }
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _LicenciaItem extends StatelessWidget {
  const _LicenciaItem({required this.licencia});

  final LicenciaConducirEntity licencia;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    final paleta = FichaPaleta.of(context);
    final error = Theme.of(context).colorScheme.error;
    // Lo decide p_list_Licencia con la fecha del servidor.
    final vencida = licencia.esVencida;
    return Row(
      children: [
        Icon(
          Icons.card_giftcard,
          color: vencida ? error : paleta.icono,
          size: desk ? 24 : 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: DisplayValue<TipoLicenciaEntity>(
                      code: licencia.categoria,
                      provider: obtenerTipoLicenciaConducirProvider,
                      getCode: (t) => t.codTipos,
                      getDescription: (t) => t.nombre,
                      fallback: licencia.categoria,
                      style: FichaDato.estiloValor(context, destacado: true),
                    ),
                  ),
                  if (vencida)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FichaChip(
                        texto: 'Vencida',
                        icono: Icons.error_outline,
                        color: error,
                      ),
                    ),
                ],
              ),
              Text(
                'Vence: ${FechaUtils.formatDate(licencia.fechaCaducidad)}',
                style: TextStyle(
                  fontSize: desk ? 14 : 13,
                  color: vencida ? error : paleta.textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
