import 'package:bosque_flutter/core/utils/validators.dart';
import 'package:bosque_flutter/domain/entities/email_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alta/edición de un correo. Formato, largo, duplicado y permisos los valida
/// p_abm_Email; si rechaza, su mensaje se muestra tal cual.
class FormularioEmail extends ConsumerStatefulWidget {
  final String title;
  final EmailEntity? email;
  final int codPersona;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(EmailEntity) onSave;
  final VoidCallback onCancel;

  const FormularioEmail({
    super.key,
    required this.title,
    this.email,
    required this.codPersona,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  FormularioEmailState createState() => FormularioEmailState();
}

class FormularioEmailState extends ConsumerState<FormularioEmail> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: widget.isEditing ? widget.email?.email ?? '' : '',
  );

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _guardar() {
    final email = EmailEntity(
      codEmail: widget.email?.codEmail ?? 0,
      codPersona: widget.codPersona,
      email: _emailController.text.trim(),
      audUsuario: 0, // el backend lo toma del token
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(email),
      successMessage:
          widget.isEditing
              ? 'Email actualizado correctamente'
              : 'Email agregado correctamente',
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
      child: TextFormField(
        controller: _emailController,
        decoration: fichaInputDecoration('Email'),
        keyboardType: TextInputType.emailAddress,
        // Solo "obligatorio": formato, largo y duplicado los valida p_abm_Email.
        validator:
            (v) =>
                (v == null || v.trim().isEmpty)
                    ? 'Ingrese el correo electrónico'
                    : null,
        inputFormatters: bloquearTodosLosEspacios,
      ),
    );
  }
}
