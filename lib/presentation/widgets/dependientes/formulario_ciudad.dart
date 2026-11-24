import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/Ciudad_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/confirm_dialogs.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FormularioCiudad extends ConsumerStatefulWidget {
  final String title;
  final CiudadEntity? ciudad;
  final int codPais;
  final bool isEditing;
  final Function(CiudadEntity) onSave;
  final VoidCallback onCancel;

  const FormularioCiudad({
    super.key,
    required this.title,
    this.ciudad,
    required this.codPais,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  FormularioCiudadState createState() => FormularioCiudadState();
}

class FormularioCiudadState extends ConsumerState<FormularioCiudad> {
  final _formKey = GlobalKey<FormState>();
  final _ciudadController = TextEditingController();

  int? _paisSeleccionado;
  @override
  void initState() {
    super.initState();
    if (widget.isEditing && widget.ciudad != null) {
      _ciudadController.text = widget.ciudad!.ciudad;
      _paisSeleccionado = widget.ciudad!.codPais;
    } else {
      _paisSeleccionado = widget.codPais;
    }
  }

  @override
  void dispose() {
    _ciudadController.dispose();
    super.dispose();
  }

  /// Formulario "tonto": país, nombre, normalización y duplicado los valida
  /// p_abm_Ciudad; su mensaje se muestra tal cual y el diálogo no se cierra.
  void _handleSubmit() async {
    final ciudad = CiudadEntity(
      codCiudad:
          widget.isEditing && widget.ciudad != null ? widget.ciudad!.codCiudad : 0,
      codPais: _paisSeleccionado ?? 0,
      ciudad: _ciudadController.text.trim(),
      audUsuario: 0, // el backend lo toma del token
    );
    try {
      await widget.onSave(ciudad);
      if (!mounted) return;
      if (widget.isEditing) {
        AppSnackbarCustom.showEdit(context, 'Ciudad actualizada correctamente');
      } else {
        AppSnackbarCustom.showAdd(context, 'Ciudad agregada correctamente');
      }
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.showError(context, textoParaUsuario(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveUtilsBosque.isDesktop(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = ResponsiveUtilsBosque.getHorizontalPadding(
      context,
    );
    final verticalPadding = ResponsiveUtilsBosque.getVerticalPadding(context);

    return Container(
      width:
          isDesktop
              ? screenWidth *
                  0.4 // 40% del ancho en desktop
              : screenWidth * 0.9, // 90% del ancho en móvil
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context),
          SizedBox(height: verticalPadding),
          _buildForm(context),
          SizedBox(height: verticalPadding),
          _buildButtons(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Text(
      widget.title,
      style: ResponsiveUtilsBosque.getTitleStyle(context),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildForm(BuildContext context) {
    final spacing = ResponsiveUtilsBosque.getVerticalPadding(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPaisDropdown(),
          SizedBox(height: spacing),
          _buildCiudadInput(),
          SizedBox(height: spacing),
        ],
      ),
    );
  }

  Widget _buildCiudadInput() {
    return TextFormField(
      controller: _ciudadController,
      decoration: InputDecoration(
        labelText: 'Ciudad',
        border: const OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(
          horizontal: ResponsiveUtilsBosque.getHorizontalPadding(context),
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildPaisDropdown() {
    final paisesAsync = ref.watch(paisProvider);

    return paisesAsync.when(
      data:
          (paises) => DropdownButtonFormField<int>(
            value: _paisSeleccionado,
            decoration: const InputDecoration(
              labelText: 'País',
              border: OutlineInputBorder(),
            ),
            items:
                paises
                    .map(
                      (pais) => DropdownMenuItem(
                        value: pais.codPais,
                        child: Text(pais.pais),
                      ),
                    )
                    .toList(),
            onChanged: (value) {
              setState(() {
                _paisSeleccionado = value;
                // _ciudadSeleccionada = null; // Limpiar ciudad al cambiar país
              });
            },
          ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Text('Error: $error'),
    );
  }

  Widget _buildButtons(BuildContext context) {
    ResponsiveUtilsBosque.isDesktop(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: widget.onCancel,
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal:
                  ResponsiveUtilsBosque.getHorizontalPadding(context) / 2,
              vertical: 12,
            ),
          ),
          child: const Text('Cancelar'),
        ),
        SizedBox(
          width: ResponsiveUtilsBosque.getHorizontalPadding(context) / 2,
        ),
        ElevatedButton(
          onPressed: _handleSubmit,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal:
                  ResponsiveUtilsBosque.getHorizontalPadding(context) / 2,
              vertical: 12,
            ),
          ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
