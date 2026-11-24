import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/relacion_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_relacion_laboral_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Relación laboral del empleado: solo lectura (se edita en Registro de
/// Empleado), así que no lleva acciones.
class RelacionLaboralSeccion extends ConsumerWidget {
  final int codEmpleado;

  const RelacionLaboralSeccion({super.key, required this.codEmpleado});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FichaSeccionCard<RelacionLaboralEntity>(
      titulo: 'Relación laboral',
      icono: Icons.business_center_outlined,
      datos: ref.watch(relacionLaboralProvider(codEmpleado)),
      onReintentar: () => ref.invalidate(relacionLaboralProvider(codEmpleado)),
      textoVacio: 'No hay relación laboral registrada',
      itemBuilder: (context, r) => _RelacionItem(rel: r),
    );
  }
}

class _RelacionItem extends StatelessWidget {
  const _RelacionItem({required this.rel});

  final RelacionLaboralEntity rel;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    return FichaDatosGrid(
      maxColumnas: 2,
      children: [
        FichaDato(
          icon: Icons.work_rounded,
          etiqueta: 'Cargo',
          valor: formatText(rel.cargo, desk),
          maxLines: 2,
        ),
        FichaDato(
          icon: Icons.calendar_today,
          etiqueta: 'Fecha de inicio',
          valor: FechaUtils.formatDate(rel.fechaIni),
        ),
        FichaDato(
          icon: Icons.business_rounded,
          etiqueta: 'Tipo',
          child: DisplayValue<TipoRelacionLaboralEntity>(
            code: rel.tipoRel,
            provider: getTipoRelacionLaboral,
            getCode: (t) => t.codTipos,
            getDescription: (t) => t.nombre,
            fallback: rel.tipoRel,
            style: FichaDato.estiloValor(context),
          ),
        ),
        FichaDato(
          icon: Icons.business_rounded,
          etiqueta: 'Empresa interna',
          valor: formatText(rel.empresaInterna, desk),
        ),
        FichaDato(
          icon: Icons.business_center_rounded,
          etiqueta: 'Empresa fiscal',
          valor: formatText(rel.empresaFiscal, desk),
        ),
        FichaDato(
          icon: Icons.location_on_rounded,
          etiqueta: 'Sucursal',
          valor: formatText(rel.sucursal, desk),
        ),
      ],
    );
  }
}
