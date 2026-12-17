import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/cerrar_ruta.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/domain/entities/tipo_renovacion_chip_tigo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/presentation/widgets/consumo_tigo/piezas_tigo.dart';
import 'package:bosque_flutter/domain/entities/cambio_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/chip_tigo_entity.dart';
import 'package:bosque_flutter/core/state/consumo_tigo_provider.dart';

class FormChipTigo extends ConsumerStatefulWidget {
  final ChipTigoEntity? entity;
  const FormChipTigo({super.key, this.entity});

  @override
  ConsumerState<FormChipTigo> createState() => _FormChipTigoState();
}

class _FormChipTigoState extends ConsumerState<FormChipTigo> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _telController;
  late TextEditingController _nombreController;
  late TextEditingController _fechaController;
  late TextEditingController _codigoController;

  // CORRECCIÓN: Variable de estado para el objeto seleccionado
  CambiosTigoEntity? _selectedEmployee;
  int? _seleccionadoCodEmpleado;
  String? _seleccionadoMotivo;

  /// Qué falta elegir, si se intentó guardar incompleto.
  String? _faltante;

  late final String _fechaInicial;
  bool _hayCambios = false;

  /// ¿Hay algo distinto de lo que se abrió? Decide si cerrar pregunta antes.
  bool _calcularHayCambios() =>
      _seleccionadoCodEmpleado != widget.entity?.codEmpleado ||
      _seleccionadoMotivo != widget.entity?.descripcion ||
      _fechaController.text != _fechaInicial ||
      _codigoController.text.trim() != (widget.entity?.codigo ?? '');

  void _revisarCambios() {
    final ahora = _calcularHayCambios();
    if (ahora != _hayCambios && mounted) setState(() => _hayCambios = ahora);
  }

  @override
  void initState() {
    super.initState();
    final isEdit = widget.entity != null;

    _telController = TextEditingController(text: widget.entity?.telefono ?? '');
    _nombreController = TextEditingController(
      text: widget.entity?.nombreCompleto ?? '',
    );

    final fechaInicial = widget.entity?.fechaSolicitud ?? DateTime.now();
    _fechaController = TextEditingController(
      text: FechaUtils.formatDate(fechaInicial),
    );
    _codigoController = TextEditingController(
      text: widget.entity?.codigo ?? '',
    );

    _seleccionadoCodEmpleado = widget.entity?.codEmpleado;
    _seleccionadoMotivo = widget.entity?.descripcion;

    _fechaInicial = _fechaController.text;
    // Los campos de texto no hacen setState al escribir; sin esto la guardia
    // de salida no se enteraría de que hay algo que perder.
    _fechaController.addListener(_revisarCambios);
    _codigoController.addListener(_revisarCambios);

    // Si es edición, inicializamos el objeto para que el DropdownSearch lo reconozca
    if (isEdit) {
      _selectedEmployee = CambiosTigoEntity(
        codEmpleado: widget.entity!.codEmpleado,
        nombreCompleto: widget.entity!.nombreCompleto,
        telefono: widget.entity!.telefono,
      );
    }
  }

  @override
  void dispose() {
    _telController.dispose();
    _nombreController.dispose();
    _fechaController.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.entity != null;
    final guardando = ref.watch(chipTigoProvider).guardando;
    // Aquí SÍ se mide la ventana: un diálogo es una ruta encima de todo, no
    // vive en el cajón del dashboard. (Y AlertDialog usa IntrinsicWidth, que
    // no admite un LayoutBuilder adentro.) Ancho máximo 560 —el estándar de
    // diálogo—, descontando el margen del diálogo (40) y su padding (24).
    final anchoVentana = MediaQuery.sizeOf(context).width;
    final ancho = (anchoVentana - 2 * 40 - 2 * 24).clamp(240.0, 560.0);
    // Dos columnas solo si cada campo queda de ~230 px o más.
    final bool isWeb = ancho >= 480;
    //listener global para mostrar SnackBar de éxito o error basado en el estado del provider
    //ref.listenMessages(chipTigoProvider, context);
    return GuardiaDeSalida(
      hayCambios: _hayCambios,
      child: _dialogo(context, isEdit, guardando, isWeb, ancho),
    );
  }

  Widget _dialogo(
    BuildContext context,
    bool isEdit,
    bool guardando,
    bool isWeb,
    double ancho,
  ) {
    return AlertDialog(
      title: Text(
        isEdit ? 'Editar reposición de chip' : 'Nueva reposición de chip',
      ),
      content: SizedBox(
        width: ancho,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Un solo campo: se escribe ahí mismo y se elige de la lista
                // que se despliega debajo (antes DropdownSearch abría un
                // segundo campo de búsqueda dentro del popup).
                _BuscadorLinea(
                  ancho: ancho,
                  inicial: _selectedEmployee,
                  onElegir:
                      (s) => setState(() {
                        _selectedEmployee = s;
                        _seleccionadoCodEmpleado = s.codEmpleado;
                        _telController.text = s.telefono;
                        _nombreController.text = s.nombreCompleto;
                        _faltante = null;
                        _hayCambios = _calcularHayCambios();
                      }),
                  // Se borró o se cambió el texto: ya no hay línea elegida.
                  // Sin esto quedaría elegida una que el campo ya no muestra.
                  onSoltar:
                      () => setState(() {
                        _selectedEmployee = null;
                        _seleccionadoCodEmpleado = null;
                        _telController.clear();
                        _nombreController.clear();
                        _hayCambios = _calcularHayCambios();
                      }),
                ),
                const SizedBox(height: Esp.l),

                // Nombre y teléfono no van como campos aparte: el buscador ya
                // muestra "NOMBRE · 78888274" y no se podían editar.
                if (isWeb) ...[
                  Row(
                    children: [
                      Expanded(child: _buildDatePicker()),
                      const SizedBox(width: Esp.l),
                      Expanded(child: _buildMotivoDropdown()),
                    ],
                  ),
                  const SizedBox(height: Esp.l),
                  _buildCodigoField(),
                ] else ...[
                  _buildDatePicker(),
                  const SizedBox(height: Esp.l),
                  _buildMotivoDropdown(),
                  const SizedBox(height: Esp.l),
                  _buildCodigoField(),
                ],
                if (_faltante != null)
                  NotaDelDato(texto: _faltante!, tono: TonoNota.error),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          // maybePop y no pop: así pasa por la guardia y pregunta si hay
          // cambios sin guardar.
          onPressed:
              guardando
                  ? null
                  : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.of(context).maybePop();
                  },
          child: const Text('Cancelar'),
        ),
        BotonAccion(
          etiqueta: isEdit ? 'Guardar cambios' : 'Registrar reposición',
          etiquetaOcupado: 'Guardando...',
          icono: Icons.save_outlined,
          ocupado: guardando,
          onPressed: _procesarGuardado,
        ),
      ],
    );
  }

  /// Campo de fecha propio y no `CustomDatePicker`: ese pinta el fondo con
  /// `Colors.white` fijo (en oscuro quedaba un recuadro blanco con letra
  /// ilegible) y lo comparten otros módulos, así que no se cambia allá.
  /// Este sigue el tema y tiene el mismo alto y letra que los demás campos.
  Widget _buildDatePicker() => TextFormField(
    controller: _fechaController,
    readOnly: true,
    validator: (v) => (v == null || v.isEmpty) ? 'Requerido' : null,
    decoration: const InputDecoration(
      labelText: 'Fecha de solicitud',
      border: OutlineInputBorder(),
      suffixIcon: Icon(Icons.calendar_today_outlined, size: 20),
    ),
    onTap: () async {
      // Desenfocar primero: en web el foco en el campo rompía el diálogo.
      FocusManager.instance.primaryFocus?.unfocus();
      final actual =
          FechaUtils.parseDate(_fechaController.text) ?? DateTime.now();
      final elegida = await showDatePicker(
        context: context,
        initialDate: actual,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (elegida == null || !mounted) return;
      setState(() => _fechaController.text = FechaUtils.formatDate(elegida));
    },
  );

  Widget _buildMotivoDropdown() => CustomDropdown<TipoRenovacionChipTigoEntity>(
    asyncValue: ref.watch(obtenerTipoRenovacionChip),
    label: "Motivo",
    currentValue: _seleccionadoMotivo,
    onChanged:
        (val) => setState(() {
          _seleccionadoMotivo = val;
          _faltante = null;
          _hayCambios = _calcularHayCambios();
        }),
    getName: (e) => e.nombre,
    getCode: (e) => e.codTipos,
  );

  Widget _buildCodigoField() => TextFormField(
    controller: _codigoController,
    decoration: InputDecoration(
      labelText: 'Código',
      hintText: 'Solo números y letras',
      border: const OutlineInputBorder(),
      isDense: true,
    ),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
    ],
    validator: (value) {
      if (value != null && value.isNotEmpty) {
        if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value)) {
          return 'Solo se permiten números y letras';
        }
      }
      return null;
    },
  );

  void _procesarGuardado() async {
    final formularioOk = _formKey.currentState!.validate();
    // Dentro de un diálogo un SnackBar queda tapado: lo que falta se dice en
    // el propio formulario, nombrando el campo.
    final faltan = [
      if (_seleccionadoCodEmpleado == null) 'el empleado o la línea',
      if (_seleccionadoMotivo == null) 'el motivo',
    ];
    setState(
      () =>
          _faltante =
              faltan.isEmpty ? null : 'Falta elegir ${faltan.join(' y ')}.',
    );
    if (!formularioOk || faltan.isNotEmpty) return;

    final fechaSeleccionada =
        FechaUtils.parseDate(_fechaController.text) ?? DateTime.now();

    final chip = ChipTigoEntity(
      codLinea: widget.entity?.codLinea ?? 0,
      codEmpleado: _seleccionadoCodEmpleado!,
      telefono: _telController.text,
      nombreCompleto: _nombreController.text,
      descripcion: _seleccionadoMotivo!, // Se envía el código (ej: 'PERD')
      codigo: _codigoController.text.trim(),
      fechaSolicitud: fechaSeleccionada,
      audUsuarioI: widget.entity?.audUsuarioI ?? 0,
      //audFechaI: widget.entity?.audFechaI ?? DateTime.now(),
    );

    final audUsuario = await ref.read(userProvider.notifier).getCodUsuario();
    final exito = await ref
        .read(chipTigoProvider.notifier)
        .registrarChip(chip, audUsuario);
    // cerrarRuta hace pop directo (no pasa por la guardia: ya se guardó) y
    // suelta el foco antes, que en web revienta si queda en un campo.
    if (exito && mounted) cerrarRuta(context, true);
  }
}

/// Campo que busca una línea (empleado o número) en el SP mientras se escribe
/// y la elige de la lista que se despliega debajo del mismo campo.
///
/// `Autocomplete` y no `DropdownSearch`: DropdownSearch abre un popup con un
/// SEGUNDO campo de búsqueda, así que elegir era tocar, escribir en otro lado
/// y volver. Aquí se escribe y se elige en el mismo lugar.
class _BuscadorLinea extends ConsumerStatefulWidget {
  const _BuscadorLinea({
    required this.inicial,
    required this.onElegir,
    required this.onSoltar,
    required this.ancho,
  });

  final CambiosTigoEntity? inicial;
  final ValueChanged<CambiosTigoEntity> onElegir;

  /// El texto dejó de ser el de la línea elegida (se borró o se editó).
  final VoidCallback onSoltar;

  /// Ancho del campo, para que la lista desplegada mida lo mismo. Viene de
  /// afuera porque AlertDialog mide con IntrinsicWidth y no admite un
  /// LayoutBuilder adentro.
  final double ancho;

  @override
  ConsumerState<_BuscadorLinea> createState() => _BuscadorLineaState();
}

class _BuscadorLineaState extends ConsumerState<_BuscadorLinea> {
  /// Cuenta las búsquedas: si llega la respuesta de una vieja (el usuario
  /// siguió escribiendo), se descarta en vez de pisar la lista nueva.
  int _ultimaBusqueda = 0;

  /// Texto de la línea elegida; null si no hay ninguna.
  late String? _textoElegido =
      widget.inicial == null ? null : _texto(widget.inicial!);

  void _alCambiarTexto(String texto) {
    if (_textoElegido != null && texto != _textoElegido) {
      _textoElegido = null;
      widget.onSoltar();
    }
  }

  static String _texto(CambiosTigoEntity s) =>
      '${s.nombreCompleto.trim()} · ${s.telefono}';

  Future<Iterable<CambiosTigoEntity>> _buscar(String texto) async {
    final numero = ++_ultimaBusqueda;
    // Espera corta: no pedir al SP una vez por tecla.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (numero != _ultimaBusqueda || !mounted) return const [];
    final filtro = texto.trim();
    final lista = await ref
        .read(consumoTigoRepositoryProvider)
        .listarNumerosAsignados(
          CambiosTigoEntity(
            search: filtro.isEmpty ? null : filtro,
            pagina: 1,
            tamanoPagina: 50,
          ),
        );
    if (numero != _ultimaBusqueda) return const [];
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Autocomplete<CambiosTigoEntity>(
      initialValue: TextEditingValue(
        text: widget.inicial == null ? '' : _texto(widget.inicial!),
      ),
      displayStringForOption: _texto,
      optionsBuilder: (valor) => _buscar(valor.text),
      onSelected: (s) {
        FocusManager.instance.primaryFocus?.unfocus();
        _textoElegido = _texto(s);
        widget.onElegir(s);
      },
      fieldViewBuilder:
          (context, controlador, foco, alEnviar) => TextFormField(
            controller: controlador,
            focusNode: foco,
            onChanged: _alCambiarTexto,
            onFieldSubmitted: (_) => alEnviar(),
            decoration: InputDecoration(
              labelText: 'Empleado o línea',
              hintText: 'Escribe el nombre o el número',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: ValueListenableBuilder(
                valueListenable: controlador,
                builder:
                    (_, valor, __) =>
                        valor.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                              tooltip: 'Borrar',
                              icon: const Icon(Icons.clear),
                              // clear() no dispara onChanged.
                              onPressed: () {
                                controlador.clear();
                                _alCambiarTexto('');
                              },
                            ),
              ),
            ),
          ),
      // La lista, del ancho del campo y con el tema.
      optionsViewBuilder:
          (context, alElegir, opciones) => Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(Esquina.chica),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.ancho,
                  maxHeight: 280,
                ),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: opciones.length,
                  itemBuilder: (context, i) {
                    final s = opciones.elementAt(i);
                    return ListTile(
                      dense: true,
                      title: Text(s.nombreCompleto.trim()),
                      subtitle: Text(
                        s.telefono,
                        style: context.numero(color: cs.onSurfaceVariant),
                      ),
                      trailing: etiquetaTipoSocio(s.tipoSocio),
                      onTap: () => alElegir(s),
                    );
                  },
                ),
              ),
            ),
          ),
    );
  }
}
