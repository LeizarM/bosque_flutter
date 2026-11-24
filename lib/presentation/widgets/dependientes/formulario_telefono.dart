import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/domain/entities/telefono_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Alta/edición de un teléfono. Formulario "tonto": arma la entidad y llama a
/// [onSave]; si el SP rechaza (formato, largo, duplicado, permisos), su mensaje
/// se muestra tal cual y el diálogo queda abierto.
class FormularioTelefono extends ConsumerStatefulWidget {
  final String title;
  final TelefonoEntity? telefono;
  final int codPersona;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(TelefonoEntity) onSave;
  final VoidCallback onCancel;

  const FormularioTelefono({
    super.key,
    required this.title,
    this.telefono,
    required this.codPersona,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  FormularioTelefonoState createState() => FormularioTelefonoState();
}

class FormularioTelefonoState extends ConsumerState<FormularioTelefono> {
  final _formKey = GlobalKey<FormState>();
  int? _tipoSeleccionado;
  String _codigoPais = 'BO';
  String _telefonoSoloNumero = '';
  String _telefonoCompleto = '';

  @override
  void initState() {
    super.initState();
    final tel = widget.isEditing ? widget.telefono : null;
    if (tel == null) return;
    _tipoSeleccionado = tel.codTipoTel;
    _telefonoCompleto = tel.telefono;
    try {
      final numero = PhoneNumber.parse(tel.telefono);
      _codigoPais = numero.isoCode.name;
      _telefonoSoloNumero = numero.nsn;
      _telefonoCompleto = numero.international;
    } catch (_) {
      _telefonoSoloNumero = tel.telefono;
    }
  }

  Future<void> _guardar() {
    final telefono = TelefonoEntity(
      codTelefono: widget.telefono?.codTelefono ?? 0,
      codPersona: widget.codPersona,
      telefono: _telefonoCompleto,
      // Sin tipo por defecto: si falta, lo rechaza p_abm_Telefono.
      codTipoTel: _tipoSeleccionado ?? 0,
      audUsuario: 0, // el backend lo toma del token
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(telefono),
      successMessage:
          widget.isEditing
              ? 'Teléfono actualizado correctamente'
              : 'Teléfono agregado correctamente',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tipos = ref.watch(tipoTelefonoProvider);
    return FichaDialogWrapper(
      title: widget.title,
      formKey: _formKey,
      maxWidth: 520,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntlPhoneField(
            initialValue: _telefonoSoloNumero,
            initialCountryCode: _codigoPais,
            decoration: fichaInputDecoration('Número de teléfono'),
            // Solo "obligatorio": largo y formato los valida p_abm_Telefono.
            validator:
                (value) =>
                    (value == null || value.number.trim().isEmpty)
                        ? 'Ingrese el número de teléfono'
                        : null,
            onChanged: (phone) {
              _codigoPais = phone.countryISOCode;
              _telefonoSoloNumero = phone.number;
              _telefonoCompleto = phone.completeNumber;
            },
            showDropdownIcon: true,
            dropdownIconPosition: IconPosition.trailing,
          ),
          const SizedBox(height: 4),
          tipos.when(
            data:
                (lista) => DropdownButtonFormField<int>(
                  value:
                      lista.any((t) => t.codTipoTel == _tipoSeleccionado)
                          ? _tipoSeleccionado
                          : null,
                  isExpanded: true,
                  decoration: fichaInputDecoration('Tipo de teléfono'),
                  items: [
                    for (final t in lista)
                      DropdownMenuItem(value: t.codTipoTel, child: Text(t.tipo)),
                  ],
                  onChanged: (v) => setState(() => _tipoSeleccionado = v),
                  validator:
                      (v) => v == null ? 'Seleccione el tipo de teléfono' : null,
                ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
          ),
        ],
      ),
    );
  }
}
