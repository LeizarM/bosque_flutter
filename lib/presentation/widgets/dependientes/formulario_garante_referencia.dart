import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/validators.dart';
import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/domain/entities/garante_referencia.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_persona.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alta/edición de un garante o referencia. Aquí no se valida ninguna regla de
/// negocio: máximo 4 por empleado, duplicado, "no a sí mismo ni a un
/// dependiente", mayoría de edad, largos/caracteres de los textos y permisos
/// los valida p_abm_GaranteReferencia, y su mensaje se muestra tal cual.
class FormularioGaranteReferencia extends ConsumerStatefulWidget {
  final String title;
  final GaranteReferenciaEntity? garanteReferencia;
  final int codEmpleado;
  final bool isEditing;

  /// Guarda en el backend y refresca lo necesario. Debe lanzar si falla.
  final Function(GaranteReferenciaEntity) onSave;
  final VoidCallback onCancel;

  const FormularioGaranteReferencia({
    super.key,
    required this.title,
    this.garanteReferencia,
    required this.codEmpleado,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
  });

  @override
  ConsumerState<FormularioGaranteReferencia> createState() =>
      _FormularioGaranteReferenciaState();
}

class _FormularioGaranteReferenciaState
    extends ConsumerState<FormularioGaranteReferencia> {
  final _formKey = GlobalKey<FormState>();
  late final GaranteReferenciaEntity? _inicial =
      widget.isEditing ? widget.garanteReferencia : null;
  late final _direccionTrabajo = TextEditingController(
    text: _inicial?.direccionTrabajo,
  );
  late final _empresaTrabajo = TextEditingController(
    text: _inicial?.empresaTrabajo,
  );
  late final _observacion = TextEditingController(text: _inicial?.observacion);
  late String? _tipo = _inicial?.tipo;
  late PersonaEntity? _persona = _inicial?.persona;
  String? _mensajeNuevaPersona;

  @override
  void initState() {
    super.initState();
    final codPersona = _inicial?.codPersona;
    if (codPersona == null) return;
    // La entidad no siempre trae la persona: se busca en la lista.
    ref.read(personaLstProvider.future).then((personas) {
      final i = personas.indexWhere((p) => p.codPersona == codPersona);
      if (i >= 0 && mounted) setState(() => _persona = personas[i]);
    });
  }

  @override
  void dispose() {
    _direccionTrabajo.dispose();
    _empresaTrabajo.dispose();
    _observacion.dispose();
    super.dispose();
  }

  Future<void> _guardar() {
    final garRef = GaranteReferenciaEntity(
      codGarante: _inicial?.codGarante ?? 0,
      // Sin persona va 0 y el SP responde "Debe seleccionar…".
      codPersona: _persona?.codPersona ?? 0,
      codEmpleado: widget.codEmpleado,
      direccionTrabajo: _direccionTrabajo.text.trim(),
      empresaTrabajo: _empresaTrabajo.text.trim(),
      tipo: _tipo ?? '',
      observacion: _observacion.text.trim(),
      audUsuario: 0, // el backend lo toma del token
    );
    return guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(garRef),
      successMessage:
          widget.isEditing
              ? 'Garante/Referencia actualizado correctamente'
              : 'Garante/Referencia agregado correctamente',
    );
  }

  /// Registra una persona nueva y la deja seleccionada. Si p_abm_Persona
  /// rechaza, el formulario de persona muestra el mensaje y no se cierra.
  Future<void> _nuevaPersona() {
    return showFichaFormDialog(
      context: context,
      completoEnMovil: true,
      builder:
          (ctx) => FormularioPersona(
            title: 'Registrar Nueva Persona',
            isEditing: false,
            codPersona: 0,
            onCancel: () => Navigator.pop(ctx),
            onSave: (persona) async {
              final nueva = await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarPersona(PersonaModel.fromEntity(persona));
              ref.invalidate(personaLstProvider);
              if (!mounted) return;
              setState(() {
                _persona = nueva;
                _mensajeNuevaPersona =
                    'Persona registrada correctamente. Complete los demás campos.';
              });
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FichaDialogWrapper(
      title: widget.title,
      formKey: _formKey,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: FichaCamposGrid(
        fullWidth: const {0, 3, 4},
        children: [
          _selectorPersona(),
          _texto(_direccionTrabajo, 'DIRECCIÓN DE TRABAJO'),
          _texto(_empresaTrabajo, 'EMPRESA DE TRABAJO'),
          _tipoGarante(),
          _texto(_observacion, 'OBSERVACIÓN', maxLines: 2),
        ],
      ),
    );
  }

  // Sin validator: obligatorios, largos y caracteres los decide el SP.
  Widget _texto(TextEditingController c, String label, {int maxLines = 1}) =>
      TextFormField(
        controller: c,
        decoration: fichaInputDecoration(label),
        maxLines: maxLines,
        inputFormatters: bloquearEspacios,
      );

  Widget _selectorPersona() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownSearch<PersonaEntity>(
                dropdownDecoratorProps: DropDownDecoratorProps(
                  dropdownSearchDecoration: fichaInputDecoration(
                    'SELECCIONAR PERSONA',
                  ),
                ),
                asyncItems: (filtro) async {
                  final personas = await ref.read(personaLstProvider.future);
                  if (filtro.isEmpty) return personas;
                  final f = filtro.toLowerCase();
                  return personas
                      .where((p) => (p.datoPersona ?? '').toLowerCase().contains(f))
                      .toList();
                },
                itemAsString: (p) => p.datoPersona ?? '',
                selectedItem: _persona,
                onChanged:
                    (p) => setState(() {
                      _persona = p;
                      _mensajeNuevaPersona = null;
                    }),
                validator: (v) => v == null ? 'Seleccione una persona' : null,
                popupProps: PopupProps.menu(
                  showSearchBox: true,
                  searchFieldProps: const TextFieldProps(
                    decoration: InputDecoration(
                      labelText: 'BUSCAR PERSONA',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _nuevaPersona,
              icon: const Icon(Icons.person_add),
              tooltip: 'Agregar nueva persona',
            ),
          ],
        ),
        if (_mensajeNuevaPersona != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _mensajeNuevaPersona!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _tipoGarante() {
    final tipos =
        ref.watch(obtenerTipoGaranteReferenciaProvider).valueOrNull ?? const [];
    return DropdownButtonFormField<String>(
      value: tipos.any((t) => t.codTipos == _tipo) ? _tipo : null,
      isExpanded: true,
      decoration: fichaInputDecoration('TIPO DE GARANTE/REFERENCIA'),
      items: [
        for (final t in tipos)
          DropdownMenuItem(
            value: t.codTipos,
            child: Text(t.nombre, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => _tipo = v),
      validator: (v) => validarDropdown(v, 'tipo de garante'),
    );
  }
}
