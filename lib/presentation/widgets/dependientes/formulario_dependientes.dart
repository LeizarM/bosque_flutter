import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/banner_personalizado.dart';
import 'package:bosque_flutter/core/utils/validators.dart';
import 'package:bosque_flutter/domain/entities/dependiente_entity.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_persona.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alta/edición de un dependiente junto con los datos de su persona.
class DependienteForm extends ConsumerStatefulWidget {
  final String title;
  final DependienteEntity? dependiente;
  final PersonaEntity? persona;
  final int codEmpleado;

  /// Guarda en el backend. La persona llega solo cuando hay que crearla o
  /// actualizarla; si viene `null`, se vincula la persona por su codPersona.
  /// Debe lanzar la excepción del backend si falla: el formulario la muestra.
  final Future<void> Function(DependienteEntity, PersonaEntity?) onSave;
  final VoidCallback onCancel;
  final bool isEditing;

  const DependienteForm({
    super.key,
    required this.title,
    this.dependiente,
    this.persona,
    required this.codEmpleado,
    required this.onSave,
    required this.onCancel,
    this.isEditing = false,
  });

  @override
  ConsumerState<DependienteForm> createState() => _DependienteFormState();
}

class _DependienteFormState extends ConsumerState<DependienteForm> {
  final _formKey = GlobalKey<FormState>();
  final _personaKey = GlobalKey<FormularioPersonaState>();
  late String? _parentesco = widget.dependiente?.parentesco;
  late String? _esActivo = widget.dependiente?.esActivo;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return FichaDialogWrapper(
      title: widget.title,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Form(
            key: _formKey,
            child: FichaCamposGrid(
              children: [
                _combo(
                  label: 'Parentesco',
                  valor: _parentesco,
                  // Catálogo desde v_tipos.
                  opciones: [
                    for (final p
                        in ref.watch(parentescosProvider).valueOrNull ??
                            const [])
                      (p.codTipos, p.nombre),
                  ],
                  onChanged: (v) => setState(() => _parentesco = v),
                ),
                _combo(
                  label: 'Activo',
                  valor: _esActivo,
                  // Catálogo desde v_tipos (grupo 10: '1' = SI, '0' = NO).
                  opciones: [
                    for (final t
                        in ref.watch(tipoActivoProvider).valueOrNull ??
                            const [])
                      (t.codTipos, t.nombre),
                  ],
                  onChanged: (v) => setState(() => _esActivo = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FormularioPersona(
            key: _personaKey,
            title: 'Datos de la Persona',
            persona: widget.persona,
            codPersona: widget.persona?.codPersona ?? 0,
            isEditing: widget.isEditing,
            showActions: false,
            onSave: (_) {},
            onCancel: () {},
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: BannerCustom(
                message: _error!,
                color: Colors.red.shade600,
                icon: Icons.error_outline,
                onClose: () => setState(() => _error = null),
                maxLines: 5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _combo({
    required String label,
    required String? valor,
    required List<(String, String)> opciones,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: opciones.any((o) => o.$1 == valor) ? valor : null,
      isExpanded: true,
      decoration: fichaInputDecoration(label),
      items: [
        for (final (codigo, nombre) in opciones)
          DropdownMenuItem(value: codigo, child: Text(nombre)),
      ],
      onChanged: onChanged,
      validator: (v) => validarDropdown(v, label.toLowerCase()),
    );
  }

  /// Guarda el dependiente y su persona en UNA sola llamada.
  ///
  /// Aquí no se valida ninguna regla de negocio: "no a sí mismo", duplicado,
  /// C.I. ya registrado, empleado activo, catálogos y permisos los valida
  /// `p_abm_Dependiente` (que a su vez llama a `p_abm_Persona` en la misma
  /// transacción). Si el SP rechaza, se muestra su mensaje tal cual.
  Future<void> _guardar() async {
    final personaState = _personaKey.currentState;
    final depValido = _formKey.currentState?.validate() ?? false;
    final personaValida = personaState?.validate() ?? false;
    if (!depValido || !personaValida) return;

    setState(() => _error = null);
    if (!widget.isEditing) {
      final confirmado = await _confirmarAlta();
      if (confirmado != true || !mounted) return;
    }

    final persona = await personaState!.getPersona();
    final dependiente =
        widget.isEditing
            ? widget.dependiente!.copyWith(
              parentesco: _parentesco ?? widget.dependiente!.parentesco,
              esActivo: _esActivo ?? widget.dependiente!.esActivo,
            )
            : DependienteEntity(
              codEmpleado: widget.codEmpleado,
              codDependiente: 0,
              codPersona: persona.codPersona,
              parentesco: _parentesco ?? '',
              esActivo: _esActivo ?? '',
              nombreCompleto: '',
              audUsuario: 0, // el backend usa el usuario del token
              descripcion: '',
              edad: 0,
            );

    // Al editar se envían los datos de la persona para actualizarla. Al
    // agregar, solo si es una persona nueva: si se autocompletó una persona
    // existente se vincula por su codPersona sin modificar sus datos.
    final enviarPersona = widget.isEditing || persona.codPersona == 0;

    try {
      await widget.onSave(dependiente, enviarPersona ? persona : null);
      if (!mounted) return;
      avisar(
        context,
        widget.isEditing
            ? 'Dependiente actualizado correctamente.'
            : 'Dependiente registrado correctamente.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      // No usa executeABM: el mensaje del SP va en un banner dentro del
      // formulario porque puede venir seguido de la oferta de autocompletar.
      setState(() => _error = textoParaUsuario(e));
      if (!widget.isEditing && persona.codPersona == 0) {
        await _ofrecerAutocompletar(persona.ciNumero);
      }
    }
  }

  Future<bool?> _confirmarAlta() {
    return showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Confirmar registro'),
            content: const Text(
              '¿Está seguro de agregar este dependiente?\n\n'
              'Una vez registrado, no podrá eliminarlo desde la aplicación.\n'
              'Si necesita eliminar este dependiente en el futuro, deberá '
              'contactar con un administrador.',
            ),
            actions: [
              TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
              FilledButton(
                child: const Text('Agregar'),
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
    );
  }

  /// Comodidad, no validación: si ya existe una persona con [ciNumero],
  /// ofrece cargar sus datos.
  Future<void> _ofrecerAutocompletar(String ciNumero) async {
    if (ciNumero.trim().isEmpty) return;
    try {
      ref.invalidate(obtenerPersonaXCarnet(ciNumero));
      final existente = await ref.read(obtenerPersonaXCarnet(ciNumero).future);
      if (!mounted || existente.codPersona == 0) return;

      final usar = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder:
            (ctx) => AlertDialog(
              title: const Text('C.I. registrado'),
              content: Text(
                'Ya existe una persona con C.I. $ciNumero. '
                '¿Desea cargar sus datos y registrarla como dependiente?',
              ),
              actions: [
                TextButton(
                  child: const Text('No'),
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
                FilledButton(
                  child: const Text('Cargar datos'),
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
      );
      if (usar != true || !mounted) return;

      _personaKey.currentState?.loadPersona(existente);
      setState(() => _error = null);
      avisar(
        context,
        'Datos del C.I. $ciNumero cargados. Verifique el parentesco y presione Guardar.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = textoParaUsuario(e));
    }
  }
}
