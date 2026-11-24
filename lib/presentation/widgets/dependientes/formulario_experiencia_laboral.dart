import 'package:bosque_flutter/core/utils/formatear_fecha.dart';
import 'package:bosque_flutter/domain/entities/experiencia_laboral_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Formulario "tonto" de experiencia laboral. Solo exige las dos fechas porque
/// la entidad no admite fechas nulas; obligatorios, orden y rango de fechas y
/// el formato del número de referencia los valida p_abm_ExperienciaLaboral,
/// cuyo mensaje se muestra tal cual (el diálogo no se cierra).
class FormularioExperienciaLaboral extends ConsumerStatefulWidget {
  final String title;
  final ExperienciaLaboralEntity? experienciaLaboral;
  final int codEmpleado;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(ExperienciaLaboralEntity) onSave;
  final VoidCallback onCancel;

  const FormularioExperienciaLaboral({
    super.key,
    required this.title,
    this.experienciaLaboral,
    required this.codEmpleado,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  FormularioExperienciaLaboralState createState() =>
      FormularioExperienciaLaboralState();
}

class FormularioExperienciaLaboralState
    extends ConsumerState<FormularioExperienciaLaboral> {
  final _formKey = GlobalKey<FormState>();
  late final ExperienciaLaboralEntity? _inicial =
      widget.isEditing ? widget.experienciaLaboral : null;
  late final _empresa = TextEditingController(text: _inicial?.nombreEmpresa);
  late final _cargo = TextEditingController(text: _inicial?.cargo);
  late final _descripcion = TextEditingController(text: _inicial?.descripcion);
  late final _nroReferencia = TextEditingController(
    text: _inicial?.nroReferencia,
  );
  late final _fechaInicio = TextEditingController(
    text:
        _inicial == null
            ? ''
            : FormatearFecha.formatearFecha(_inicial.fechaInicio),
  );
  late final _fechaFin = TextEditingController(
    text: _inicial == null ? '' : FormatearFecha.formatearFecha(_inicial.fechaFin),
  );

  @override
  void dispose() {
    for (final c in [
      _empresa,
      _cargo,
      _descripcion,
      _nroReferencia,
      _fechaInicio,
      _fechaFin,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() {
    final exp = ExperienciaLaboralEntity(
      codExperienciaLaboral: _inicial?.codExperienciaLaboral ?? 0,
      codEmpleado: widget.codEmpleado,
      nombreEmpresa: _empresa.text.trim(),
      cargo: _cargo.text.trim(),
      fechaInicio: FormatearFecha.parseFecha(_fechaInicio.text),
      fechaFin: FormatearFecha.parseFecha(_fechaFin.text),
      descripcion: _descripcion.text.trim(),
      nroReferencia: _nroReferencia.text.trim(),
      audUsuario: 0, // el backend lo toma del token
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(exp),
      successMessage:
          widget.isEditing
              ? 'Experiencia Laboral actualizada correctamente'
              : 'Experiencia Laboral agregada correctamente',
    );
  }

  /// Solo "hay fecha": se necesita para armar la entidad. Que no sea futura y
  /// el orden inicio/fin los decide el SP.
  static String? _fechaRequerida(String? value) =>
      (value == null || value.trim().isEmpty) ? 'La fecha es obligatoria' : null;

  // Sin validator: obligatorios, largos y formato los decide el SP.
  Widget _texto(
    TextEditingController c,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) => TextFormField(
    controller: c,
    decoration: fichaInputDecoration(label),
    maxLines: maxLines,
    keyboardType: keyboardType,
  );

  @override
  Widget build(BuildContext context) {
    return FichaDialogWrapper(
      title: widget.title,
      formKey: _formKey,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: FichaCamposGrid(
        fullWidth: const {4, 5},
        children: [
          _texto(_empresa, 'EMPRESA'),
          _texto(_cargo, 'CARGO'),
          DatePickerField(
            controller: _fechaInicio,
            labelText: 'FECHA DE INICIO',
            validator: _fechaRequerida,
          ),
          DatePickerField(
            controller: _fechaFin,
            labelText: 'FECHA DE FINALIZACIÓN',
            validator: _fechaRequerida,
          ),
          _texto(_descripcion, 'DESCRIPCIÓN', maxLines: 2),
          _texto(
            _nroReferencia,
            'NÚMERO DE REFERENCIA',
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }
}
