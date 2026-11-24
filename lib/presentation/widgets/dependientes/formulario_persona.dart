import 'dart:async';

import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/utils/formatear_fecha.dart';
import 'package:bosque_flutter/core/utils/validators.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/pais_ciudad_zona_fields.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/selector_ubicacion_mapa.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Datos de una persona (titular, dependiente o garante).
///
/// Con [showActions] = true es un formulario modal completo
/// ([FichaDialogWrapper]); con false solo dibuja los campos para incrustarlos
/// en otro formulario (p. ej. [DependienteForm], que lee [getPersona]).
///
/// Las reglas (C.I. duplicado, largos, caracteres, fechas, catálogos) las
/// valida `p_abm_Persona`: aquí solo se exige elegir los combos, porque la
/// entidad no admite esos campos nulos.
class FormularioPersona extends ConsumerStatefulWidget {
  final GlobalKey<FormState>? formKey;
  final String title;
  final PersonaEntity? persona;
  final int codPersona;
  final bool isEditing;

  /// Guarda en el backend. Debe lanzar si falla: el formulario muestra el
  /// mensaje y no se cierra. Si sale bien, el formulario se cierra solo.
  final Function(PersonaEntity) onSave;
  final VoidCallback onCancel;
  final bool showActions;

  const FormularioPersona({
    super.key,
    required this.title,
    this.formKey,
    this.persona,
    required this.codPersona,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
    this.showActions = true,
  });

  @override
  FormularioPersonaState createState() => FormularioPersonaState();
}

class FormularioPersonaState extends ConsumerState<FormularioPersona> {
  final FocusNode _focusNode = FocusNode();
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  late PersonaEntity _personaTemp;

  String? _ciExpedido;

  /// C.I. sin fecha de vencimiento. Quién puede usarlo (persona mayor o
  /// RRHH) lo decide p_abm_Persona.
  bool _ciIndefinido = false;

  /// "Sin Carnet" (recién nacidos, hijos): sin número ni vencimiento.
  bool get _sinCarnet => _ciExpedido == 'nn';

  String? _estadoCivil;
  String? _genero;
  int? _nacionalidad;
  int? _ciudad;
  int? _zona;
  // Arrancan en el punto "sin ubicación" que manda el servidor.
  late double _lat;
  late double _lng;

  // Búsqueda del C.I. mientras se escribe (solo para autocompletar).
  Timer? _debounce;
  String? _ciMensaje;
  PersonaEntity? _personaEncontrada;

  @override
  void initState() {
    super.initState();
    final p = widget.persona;
    final def = ref.read(puntoGpsPorDefectoProvider);
    _lat = def.lat;
    _lng = def.lng;
    _personaTemp = p ?? PersonaEntity.vacio();
    _controllers = {
      for (final k in [
        'nombres',
        'apPaterno',
        'apMaterno',
        'direccion',
        'ciNumero',
        'lugarNacimiento',
        'ciFechaVencimiento',
        'fechaNacimiento',
      ])
        k: TextEditingController(),
    };
    if (p != null) _cargar(p);
    _ciudad = p?.ciudad?.codCiudad;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  static String _fecha(DateTime? f) =>
      f == null ? '' : FormatearFecha.formatearFecha(f);

  /// Copia los datos de [p] a los campos (sin setState).
  void _cargar(PersonaEntity p) {
    _controllers['nombres']!.text = p.nombres;
    _controllers['apPaterno']!.text = p.apPaterno;
    _controllers['apMaterno']!.text = p.apMaterno;
    _controllers['direccion']!.text = p.direccion;
    _controllers['ciNumero']!.text = p.ciNumero;
    _controllers['lugarNacimiento']!.text = p.lugarNacimiento;
    _controllers['ciFechaVencimiento']!.text = _fecha(p.ciFechaVencimiento);
    _controllers['fechaNacimiento']!.text = _fecha(p.fechaNacimiento);
    _ciExpedido = p.ciExpedido;
    _ciIndefinido =
        p.ciExpedido != 'nn' &&
        p.ciFechaVencimiento == null &&
        p.ciNumero.trim().isNotEmpty &&
        p.ciNumero != 'NO AUTORIZADO';
    _estadoCivil = p.estadoCivil;
    _nacionalidad = p.nacionalidad;
    _zona = p.codZona;
    _genero = p.sexo;
    final def = ref.read(puntoGpsPorDefectoProvider);
    _lat = p.lat ?? def.lat;
    _lng = p.lng ?? def.lng;
  }

  /// Búsqueda del C.I. mientras se escribe, SOLO como comodidad para
  /// autocompletar con una persona que ya existe. No es una validación: si el
  /// C.I. está repetido, quien lo rechaza es `p_abm_Persona` al guardar.
  void _buscarCi(String ciNumero) {
    if (widget.isEditing || _sinCarnet) return;
    setState(() {
      _ciMensaje = null;
      _personaEncontrada = null;
    });
    _debounce?.cancel();
    if (ciNumero.trim().length < 5) return;

    _debounce = Timer(const Duration(milliseconds: 700), () async {
      try {
        final existente = await ref.read(
          obtenerPersonaXCarnet(ciNumero).future,
        );
        if (!mounted || existente.codPersona == 0) return;
        if (_controllers['ciNumero']?.text != ciNumero) return;
        setState(() {
          _ciMensaje = 'Ya existe una persona registrada con este C.I.';
          _personaEncontrada = existente;
        });
      } catch (_) {
        // Sin sugerencia: el SP valida al guardar.
      }
    });
  }

  /// Carga una persona existente (autocompletar): guarda su codPersona para
  /// vincularla en lugar de crear otra.
  void loadPersona(PersonaEntity persona) {
    if (!mounted) return;
    setState(() {
      _personaTemp = persona;
      _cargar(persona);
      _ciudad = persona.ciudad?.codCiudad;
      _ciMensaje = null;
      _personaEncontrada = null;
    });
    if (_nacionalidad != null) {
      ref.invalidate(ciudadFichaProvider(_nacionalidad!));
    }
    if (_ciudad != null) ref.invalidate(zonaProvider(_ciudad!));
  }

  Future<PersonaEntity> getPersona() async {
    final codUsuario = await ref.read(userProvider.notifier).getCodUsuario();
    // Si se autocompletó una persona existente, _personaTemp trae su código.
    final codPersona =
        widget.isEditing
            ? widget.persona?.codPersona ?? _personaTemp.codPersona
            : _personaTemp.codPersona;
    String t(String k) => _controllers[k]!.text;
    // Sin fecha (Sin Carnet, indefinido o vacía) va null: parseFecha('')
    // lanzaría. Si falta y no corresponde, lo rechaza p_abm_Persona.
    final vencimiento = t('ciFechaVencimiento').trim();
    final sinVencimiento = _sinCarnet || _ciIndefinido || vencimiento.isEmpty;
    final nacimiento = t('fechaNacimiento').trim();
    return PersonaEntity(
      codPersona: codPersona,
      nombres: t('nombres'),
      apPaterno: t('apPaterno'),
      apMaterno: t('apMaterno'),
      direccion: t('direccion'),
      ciNumero: _sinCarnet ? '' : t('ciNumero'),
      ciExpedido: _ciExpedido!,
      estadoCivil: _estadoCivil!,
      nacionalidad: _nacionalidad!,
      codZona: _zona!,
      sexo: _genero!,
      ciFechaVencimiento:
          sinVencimiento ? null : FormatearFecha.parseFecha(vencimiento),
      fechaNacimiento:
          nacimiento.isEmpty ? null : FormatearFecha.parseFecha(nacimiento),
      lugarNacimiento: t('lugarNacimiento'),
      lat: _lat,
      lng: _lng,
      audUsuarioI: codUsuario,
    );
  }

  bool validate() => _formKey.currentState?.validate() ?? false;

  Future<void> _guardar() async {
    if (!validate()) return;
    final persona = await getPersona();
    if (!mounted) return;
    await guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async => await widget.onSave(persona),
      successMessage:
          widget.isEditing
              ? 'Datos actualizados correctamente'
              : 'Persona registrada correctamente',
      providersToInvalidate: [
        obtenerPersonaProvider(persona.codPersona),
        empleadosDependientesProvider,
        empleadoXJerarquiaProvider,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _subtitulo('Datos Personales'),
          FichaCamposGrid(
            children: [
              _texto('nombres', 'NOMBRES'),
              _texto('apPaterno', 'APELLIDO PATERNO'),
              _texto('apMaterno', 'APELLIDO MATERNO'),
            ],
          ),
          _subtitulo('Documentos'),
          FichaCamposGrid(
            children: [
              _combo(
                async: ref.watch(ciExpedidoProvider),
                label: 'C.I EXPEDIDO',
                valor: _ciExpedido,
                codigo: (e) => e.codTipos,
                nombre: (e) => e.nombre,
                onChanged: _alCambiarExpedido,
              ),
              _campoCi(),
              _campoVencimiento(),
            ],
          ),
          _subtitulo('Datos Adicionales'),
          FichaCamposGrid(
            fullWidth: const {4},
            children: [
              _combo(
                async: ref.watch(estadoCivilProvider),
                label: 'ESTADO CIVIL',
                valor: _estadoCivil,
                codigo: (e) => e.codTipos,
                nombre: (e) => e.nombre,
                onChanged: (v) => setState(() => _estadoCivil = v),
              ),
              DatePickerField(
                controller: _controllers['fechaNacimiento']!,
                labelText: 'FECHA DE NACIMIENTO',
              ),
              _texto('lugarNacimiento', 'LUGAR DE NACIMIENTO'),
              _texto('direccion', 'DIRECCIÓN'),
              PaisCiudadZonaFields(
                codPais: _nacionalidad,
                codCiudad: _ciudad,
                codZona: _zona,
                codPersona: widget.codPersona,
                onPaisChanged:
                    (v) => setState(() {
                      _nacionalidad = v;
                      _ciudad = null;
                      _zona = null;
                    }),
                onCiudadChanged:
                    (v) => setState(() {
                      _ciudad = v;
                      _zona = null;
                    }),
                onZonaChanged: (v) => setState(() => _zona = v),
              ),
              _combo(
                async: ref.watch(sexoProvider),
                label: 'GÉNERO',
                valor: _genero,
                codigo: (e) => e.codTipos,
                nombre: (e) => e.nombre,
                onChanged: (v) => setState(() => _genero = v),
              ),
            ],
          ),
          _subtitulo('Ubicación'),
          SelectorUbicacionMapa(
            lat: _lat,
            lng: _lng,
            onChanged:
                (p) => setState(() {
                  _lat = p.latitude;
                  _lng = p.longitude;
                }),
          ),
        ],
      ),
    );

    if (!widget.showActions) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          form,
        ],
      );
    }

    // En web/escritorio, Enter guarda.
    final conTeclado =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS;

    return FichaDialogWrapper(
      title: widget.title,
      onCancelar: widget.onCancel,
      onGuardar: _guardar,
      child:
          conTeclado
              ? KeyboardListener(
                focusNode: _focusNode,
                autofocus: true,
                onKeyEvent: (event) {
                  if (event is KeyDownEvent &&
                      (event.logicalKey == LogicalKeyboardKey.enter ||
                          event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
                    _guardar();
                  }
                },
                child: form,
              )
              : form,
    );
  }

  Widget _subtitulo(String texto) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  // Sin validator: largos, caracteres y obligatorios los valida p_abm_Persona.
  Widget _texto(String clave, String label) => TextFormField(
    controller: _controllers[clave],
    decoration: fichaInputDecoration(label),
    inputFormatters: bloquearEspacios,
  );

  /// "Sin Carnet" vacía número y vencimiento y descarta la sugerencia.
  void _alCambiarExpedido(String? v) {
    setState(() {
      _ciExpedido = v;
      if (v == 'nn') {
        _debounce?.cancel();
        _controllers['ciNumero']!.clear();
        _controllers['ciFechaVencimiento']!.clear();
        _ciIndefinido = false;
        _ciMensaje = null;
        _personaEncontrada = null;
      }
    });
  }

  /// Vencimiento del C.I. con la opción "indefinido". Deshabilitado (y sin
  /// exigir fecha) con Sin Carnet o indefinido.
  Widget _campoVencimiento() {
    final sinFecha = _sinCarnet || _ciIndefinido;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DatePickerField(
          controller: _controllers['ciFechaVencimiento']!,
          labelText: 'FECHA DE VENCIMIENTO C.I',
          permitirFechaFutura: true,
          enabled: !sinFecha,
          hintText:
              _sinCarnet
                  ? 'No aplica (Sin Carnet)'
                  : _ciIndefinido
                  ? 'Indefinido'
                  : null,
        ),
        CheckboxListTile(
          value: _ciIndefinido,
          onChanged:
              _sinCarnet
                  ? null
                  : (v) => setState(() {
                    _ciIndefinido = v ?? false;
                    if (_ciIndefinido) {
                      _controllers['ciFechaVencimiento']!.clear();
                    }
                  }),
          title: const Text('C.I. indefinido (no caduca)'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          dense: true,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  /// Campo C.I. con la sugerencia de autocompletar si ya existe la persona.
  Widget _campoCi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: _controllers['ciNumero'],
          enabled: !_sinCarnet,
          decoration: fichaInputDecoration('NRO CARNET DE IDENTIDAD').copyWith(
            errorText: _ciMensaje,
            hintText: _sinCarnet ? 'No aplica (Sin Carnet)' : null,
            floatingLabelBehavior:
                _sinCarnet ? FloatingLabelBehavior.always : null,
          ),
          inputFormatters: bloquearEspacios,
          onChanged: _sinCarnet ? null : _buscarCi,
        ),
        if (_personaEncontrada != null && !widget.isEditing)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Autocompletar Campos Ahora'),
              onPressed: () => loadPersona(_personaEncontrada!),
            ),
          ),
      ],
    );
  }

  /// Combo de catálogo: obligatorio porque la entidad no admite nulos.
  Widget _combo<T>({
    required AsyncValue<List<T>> async,
    required String label,
    required String? valor,
    required String Function(T) codigo,
    required String Function(T) nombre,
    required ValueChanged<String?> onChanged,
  }) {
    final lista = async.valueOrNull ?? <T>[];
    return DropdownButtonFormField<String>(
      value: lista.any((e) => codigo(e) == valor) ? valor : null,
      isExpanded: true,
      decoration: fichaInputDecoration(label),
      items: [
        for (final e in lista)
          DropdownMenuItem(
            value: codigo(e),
            child: Text(nombre(e), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
      validator: (v) => validarDropdown(v, label.toLowerCase()),
    );
  }
}
