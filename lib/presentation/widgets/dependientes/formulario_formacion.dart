import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/formatear_fecha.dart';
import 'package:bosque_flutter/domain/entities/formacion_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Formulario "tonto" de formación: arma la entidad con lo que haya y la manda.
/// Obligatorios, catálogos, tope de duración por unidad (tb_parametro
/// 'formDur') y la fecha los valida p_abm_Formacion; si rechaza, su mensaje se
/// muestra tal cual y el diálogo no se cierra.
class FormularioFormacion extends ConsumerStatefulWidget {
  final String title;
  final FormacionEntity? formacion;
  final int codEmpleado;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(FormacionEntity) onSave;
  final VoidCallback onCancel;

  const FormularioFormacion({
    super.key,
    required this.title,
    this.formacion,
    required this.codEmpleado,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  FormularioFormacionState createState() => FormularioFormacionState();
}

class FormularioFormacionState extends ConsumerState<FormularioFormacion> {
  late final FormacionEntity? _inicial = widget.isEditing ? widget.formacion : null;
  late final _descripcion = TextEditingController(text: _inicial?.descripcion);
  late final _institucion = TextEditingController(text: _inicial?.institucion);
  late final _duracion = TextEditingController(
    text: _inicial == null ? '' : '${_inicial.duracion}',
  );
  late final _fechaFin = TextEditingController(
    text:
        _inicial?.fechaFormacion == null
            ? ''
            : FormatearFecha.formatearFecha(_inicial!.fechaFormacion!),
  );
  late String? _tipoFormacion = _inicial?.tipoFormacion;
  late String? _tipoDuracion = _inicial?.tipoDuracion;

  @override
  void dispose() {
    _descripcion.dispose();
    _institucion.dispose();
    _duracion.dispose();
    _fechaFin.dispose();
    super.dispose();
  }

  Future<void> _guardar() {
    final fecha = _fechaFin.text.trim();
    final formacion = FormacionEntity(
      codFormacion: _inicial?.codFormacion ?? 0,
      codEmpleado: widget.codEmpleado,
      descripcion: _descripcion.text.trim(),
      institucion: _institucion.text.trim(),
      duracion: int.tryParse(_duracion.text.trim()) ?? 0,
      tipoDuracion: _tipoDuracion ?? '',
      tipoFormacion: _tipoFormacion ?? '',
      fechaFormacion: fecha.isEmpty ? null : FormatearFecha.parseFecha(fecha),
      audUsuario: 0, // el backend lo toma del token
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(formacion),
      successMessage:
          widget.isEditing
              ? 'Formación actualizada correctamente'
              : 'Formación agregada correctamente',
    );
  }

  /// Combo de catálogo (v_tipos): valor nulo si el actual no está en la lista.
  Widget _combo<T>({
    required AsyncValue<List<T>> async,
    required String label,
    required String? valor,
    required String Function(T) codigo,
    required String Function(T) nombre,
    required ValueChanged<String?> onChanged,
  }) {
    return async.when(
      data:
          (lista) => DropdownButtonFormField<String>(
            value: lista.any((t) => codigo(t) == valor) ? valor : null,
            isExpanded: true,
            decoration: fichaInputDecoration(label),
            items: [
              for (final t in lista)
                DropdownMenuItem(
                  value: codigo(t),
                  child: Text(nombre(t), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onChanged,
          ),
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FichaDialogWrapper(
      title: widget.title,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: FichaCamposGrid(
        fullWidth: const {0, 1, 2, 5},
        children: [
          TextFormField(
            controller: _institucion,
            decoration: fichaInputDecoration('INSTITUCIÓN'),
            maxLines: null,
          ),
          TextFormField(
            controller: _descripcion,
            decoration: fichaInputDecoration('DESCRIPCIÓN DE LA FORMACIÓN'),
            maxLines: null,
          ),
          _combo(
            async: ref.watch(obtenerTipoFormacionProvider),
            label: 'TIPO DE FORMACIÓN',
            valor: _tipoFormacion,
            codigo: (t) => t.codTipos,
            nombre: (t) => t.nombre,
            onChanged: (v) => setState(() => _tipoFormacion = v),
          ),
          _combo(
            async: ref.watch(obtenerTipoDuracionFormacionProvider),
            label: 'TIPO DE DURACIÓN',
            valor: _tipoDuracion,
            codigo: (t) => t.codTipos,
            nombre: (t) => t.nombre,
            onChanged: (v) => setState(() => _tipoDuracion = v),
          ),
          TextFormField(
            controller: _duracion,
            decoration: fichaInputDecoration('DURACIÓN'),
            keyboardType: TextInputType.number,
            // Solo dígitos: es el formato del campo, no una regla. El tope por
            // unidad lo valida p_abm_Formacion contra tb_parametro.
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          // Sin validación local: obligatoria / no futura la decide el SP.
          DatePickerField(
            controller: _fechaFin,
            labelText: 'FECHA DE FINALIZACIÓN',
            validator: (_) => null,
          ),
        ],
      ),
    );
  }
}
