import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/domain/entities/licencia_conducir_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_licencia_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alta/edición de una licencia de conducir. El rango de fechas y los
/// duplicados los valida p_abm_Licencia; si rechaza, su mensaje se muestra tal
/// cual y el diálogo queda abierto.
class FormularioLicenciaConducir extends ConsumerStatefulWidget {
  final String title;
  final LicenciaConducirEntity? licenciaInicial;
  final int codPersona;
  final int audUsuario;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(LicenciaConducirEntity) onSave;

  /// Cierra el diálogo.
  final VoidCallback onCancel;

  const FormularioLicenciaConducir({
    super.key,
    required this.title,
    this.licenciaInicial,
    required this.codPersona,
    required this.audUsuario,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  ConsumerState<FormularioLicenciaConducir> createState() =>
      _FormularioLicenciaConducirState();
}

class _FormularioLicenciaConducirState
    extends ConsumerState<FormularioLicenciaConducir> {
  final _formKey = GlobalKey<FormState>();
  late String? _categoria = widget.licenciaInicial?.categoria;
  late DateTime? _fechaCaducidad = widget.licenciaInicial?.fechaCaducidad;
  late final _fechaController = TextEditingController(
    text: FechaUtils.formatDate(_fechaCaducidad),
  );

  @override
  void dispose() {
    _fechaController.dispose();
    super.dispose();
  }

  Future<void> _guardar() {
    FocusManager.instance.primaryFocus?.unfocus();
    final licencia = LicenciaConducirEntity(
      codLicencia: widget.licenciaInicial?.codLicencia ?? 0,
      codPersona: widget.codPersona,
      categoria: _categoria!.trim(),
      fechaCaducidad: _fechaCaducidad!,
      audUsuario: widget.audUsuario,
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(licencia),
      successMessage:
          widget.isEditing
              ? 'Licencia actualizada correctamente'
              : 'Licencia registrada correctamente',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FichaDialogWrapper(
      title: widget.title,
      formKey: _formKey,
      maxWidth: 520,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // La entidad exige categoría y fecha: por eso son obligatorias aquí.
          CustomDropdown<TipoLicenciaEntity>(
            asyncValue: ref.watch(obtenerTipoLicenciaConducirProvider),
            label: 'Categoría *',
            currentValue: _categoria,
            onChanged: (v) => setState(() => _categoria = v),
            getName: (e) => e.nombre,
            getCode: (e) => e.codTipos,
            validator:
                (v) => (v == null || v.isEmpty) ? 'Seleccione una categoría' : null,
          ),
          const SizedBox(height: 16),
          CustomDatePicker(
            controller: _fechaController,
            label: 'Fecha de Caducidad *',
            // Se admiten licencias ya vencidas (carga de historial); el rango
            // válido lo decide p_abm_Licencia.
            firstDate: DateTime(1950),
            lastDate: DateTime(2100),
            onDateSelected: (d) => setState(() => _fechaCaducidad = d),
            validator:
                (v) =>
                    (v == null || v.isEmpty || _fechaCaducidad == null)
                        ? 'Seleccione una fecha válida'
                        : null,
          ),
        ],
      ),
    );
  }
}
