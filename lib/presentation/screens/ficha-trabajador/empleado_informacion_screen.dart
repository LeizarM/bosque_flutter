import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/permisos_vacacion_provider.dart';
import 'package:bosque_flutter/core/state/registro_empleado_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/presentation/screens/ficha-trabajador/dependiente_screen.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/email_seccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/empleados/empleados_listado.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/estado_bloqueo_ficha.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/experiencia_laboral_seccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/ficha_progreso.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formacion_secccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/licencia_conducir_seccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona_seccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/relacion_laboral_seccion.dart';
// La sección independiente se movió a _CabeceraEmpleado; se conserva comentada.
// import 'package:bosque_flutter/presentation/widgets/dependientes/seccion_foto.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_imagen_ampliada.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_revision_rrhh.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/telefono_secccion.dart';
import 'package:bosque_flutter/presentation/widgets/permisos-vacaciones/vacacion_resumen_widget.dart';
import 'package:bosque_flutter/presentation/widgets/permisos-vacaciones/ver_solicitud_individual.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';

/// Pestañas de la ficha. En pantallas anchas, "Información" ya incluye
/// contacto y datos laborales, así que esas dos no se muestran por separado.
enum _Tab {
  // Laboral antes que Contacto: misma prioridad que la columna derecha en web.
  info('Información', Icons.person_outline),
  laboral('Laboral', Icons.business_center_outlined),
  contacto('Contacto', Icons.contact_phone_outlined),
  formacion('Formación', Icons.school_outlined),
  experiencia('Experiencia', Icons.work_outline),
  permisos('Permisos', Icons.calendar_month_outlined);

  const _Tab(this.titulo, this.icono);

  final String titulo;
  final IconData icono;

  static const anchas = [info, formacion, experiencia, permisos];
}

/// Ancho máximo del contenido en monitores grandes.
const double _anchoMaximo = 1240;

/// Ficha de un empleado. Un solo layout para web y móvil: cabecera con quién
/// es, progreso de la ficha (si es propia o hay alertas), pestañas fijas
/// arriba y el contenido de la pestaña. Con el ancho solo cambia cómo se
/// reparten las secciones entre pestañas y columnas.
class InfoEmpleadoScreen extends ConsumerStatefulWidget {
  final int codEmpleado;

  /// Entra directo a la pestaña Permisos. Lo usa el atajo desde la bandeja de
  /// solicitudes pendientes: quien aprueba quiere ver el historial, no la
  /// ficha completa.
  final bool abrirEnPermisos;

  const InfoEmpleadoScreen({
    super.key,
    required this.codEmpleado,
    this.abrirEnPermisos = false,
  });

  @override
  ConsumerState<InfoEmpleadoScreen> createState() => _InfoEmpleadoScreenState();
}

class _InfoEmpleadoScreenState extends ConsumerState<InfoEmpleadoScreen> {
  _Tab _tab = _Tab.info;

  /// Anclas para llevar a la persona a la sección de un paso pendiente.
  final _keyPersona = GlobalKey();
  final _keyTelefono = GlobalKey();
  final _keyEmail = GlobalKey();
  final _keyLicencia = GlobalKey();
  final _keyFoto = GlobalKey();

  int get _cod => widget.codEmpleado;

  @override
  void initState() {
    super.initState();
    if (widget.abrirEnPermisos) _tab = _Tab.permisos;
    // Los providers de la ficha no son autoDispose: al entrar se descarta lo
    // que haya quedado en caché de una visita anterior.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _invalidarDatos();
    });
  }

  void _invalidarDatos() {
    final providers = <ProviderOrFamily>[
      obtenerPersonaProvider,
      telefonoProvider,
      emailProvider,
      obtenerLicenciasConducirProvider,
      formacionProvider(_cod),
      experienciaLaboralProvider(_cod),
      relacionLaboralProvider(_cod),
      todosLosDocumentosProvider(_cod),
      fichaCompletitudProvider(_cod),
      vacacionResumenProvider(_cod),
      misSolicitudesProvider,
      documentosPendientesProvider,
    ];
    for (final p in providers) {
      ref.invalidate(p);
    }
  }

  /// Botón "Refrescar" y gesto de deslizar: recarga todo y espera a que
  /// llegue el empleado (sin esperas fijas).
  Future<void> _refrescar() async {
    _invalidarDatos();
    ref.invalidate(empleadoXJerarquiaProvider);
    ref.read(imageVersionProvider.notifier).state++;
    final yo = ref.read(userProvider)?.codEmpleado;
    if (yo == null) return;
    try {
      await ref.read(empleadoXJerarquiaProvider((yo, _cod)).future);
    } catch (_) {
      // El error lo muestra el cuerpo de la pantalla.
    }
  }

  Future<void> _exportarPdf() async {
    try {
      ref.invalidate(jasperPdfProvider(_cod));
      final pdf = await ref.read(jasperPdfProvider(_cod).future);
      await Printing.layoutPdf(
        onLayout: (_) async => pdf,
        name: 'RptFichaTrabajador',
      );
    } catch (e) {
      console('Error al exportar la ficha: $e');
      if (!mounted) return;
      avisar(context, 'No se pudo descargar el reporte PDF', esError: true);
    }
  }

  /// Desbloqueo manual. El usuario del empleado ya viene en la completitud de
  /// la ficha (antes se bajaba la lista completa de usuarios para buscarlo).
  /// El SP exige admin o btnFichaVerTodos y su mensaje se muestra tal cual.
  Future<void> _desbloquear() {
    return executeABM(
      ref: ref,
      context: context,
      operation: () async {
        final completitud = await ref.read(
          fichaCompletitudProvider(_cod).future,
        );
        final codUsuario = completitud.estado.codUsuario;
        if (codUsuario <= 0) {
          throw Exception('No se encontró el usuario para este empleado');
        }
        await ref
            .read(fichaTrabajadorRepositoryProvider)
            .desbloquearUsuario(codUsuario: codUsuario);
      },
      providersToInvalidate: [fichaCompletitudProvider(_cod)],
      successMessage: 'Usuario desbloqueado correctamente.',
    );
  }

  /// Dependientes, garantes y referencias viven en su propia pantalla. Al
  /// volver, el servidor pudo renovar la revisión: se refrescan las alertas y,
  /// si es la ficha propia, el menú.
  Future<void> _abrirReferencias() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DependienteScreen(codEmpleado: _cod)),
    );
    if (!mounted) return;
    await refrescarFichaYMenu(ref, _cod);
  }

  /// Lleva a la pestaña y sección donde se completa [paso].
  void _irAPaso(PasoFicha paso, {required bool ancho}) {
    if (paso == PasoFicha.foto) {
      final ctx = _keyFoto.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.0,
        );
      }
      return;
    }
    if (paso == PasoFicha.referencias) {
      _abrirReferencias();
      return;
    }
    final (tab, ancla) = switch (paso) {
      PasoFicha.telefonos => (ancho ? _Tab.info : _Tab.contacto, _keyTelefono),
      PasoFicha.correos => (ancho ? _Tab.info : _Tab.contacto, _keyEmail),
      PasoFicha.licencia => (_Tab.info, _keyLicencia),
      _ => (_Tab.info, _keyPersona),
    };
    setState(() => _tab = tab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = ancla.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        // Que la sección no quede debajo de la barra de pestañas fija.
        alignment: 0.08,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProvider);
    final ancho = ResponsiveUtilsBosque.isDesktop(context);
    final editar =
        ref.watch(puedeEditarFichaProvider(_cod)).valueOrNull ?? false;
    // El reporte lo ve quien puede editar la ficha o Gerencia/RRHH, por el
    // botón btnFichaVerTodos. El backend aplica la misma regla en /pdf.
    final verReporte = editar || tienePermisoDeBoton(ref, 'btnFichaVerTodos');

    final tabs = ancho ? _Tab.anchas : _Tab.values;
    final tab = tabs.contains(_tab) ? _tab : _Tab.info;
    final AsyncValue<EmpleadoEntity> empleado =
        user == null
            ? const AsyncValue.loading()
            : ref.watch(empleadoXJerarquiaProvider((user.codEmpleado, _cod)));
    final completitud = ref.watch(fichaCompletitudProvider(_cod)).valueOrNull;

    return Scaffold(
      backgroundColor: FichaPaleta.fondoPagina(context),
      appBar: AppBar(
        title: const Text('Ficha del trabajador'),
        scrolledUnderElevation: 0,
        actions: [
          if (verReporte)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'Exportar PDF',
              onPressed: _exportarPdf,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refrescar',
            onPressed: _refrescar,
          ),
          // tb_vistaBtn (script 18). Quién desbloquea de verdad lo decide
          // p_abm_UsuarioBloqueado.
          PermissionWidget(
            buttonName: 'btnDesbloquearUsuarioFicha',
            child: IconButton(
              icon: const Icon(Icons.lock_open),
              tooltip: 'Desbloquear usuario',
              onPressed: _desbloquear,
            ),
          ),
        ],
      ),
      body: empleado.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => MensajeError(error: e, onReintentar: _refrescar),
        data: (emp) {
          final margen =
              ancho
                  ? EdgeInsets.symmetric(
                    horizontal: _margenAncho(context),
                    vertical: 0,
                  )
                  : const EdgeInsets.symmetric(horizontal: 12);
          return RefreshIndicator(
            onRefresh: _refrescar,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: margen.copyWith(top: ancho ? 20 : 12),
                  sliver: SliverToBoxAdapter(
                    child: KeyedSubtree(
                      key: _keyFoto,
                      child: _CabeceraEmpleado(
                        empleado: emp,
                        codEmpleado: _cod,
                        esPropia: completitud?.estado.esPropia ?? false,
                        habilitarEdicion: editar,
                        ancho: ancho,
                      ),
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _BarraTabsDelegate(
                    tabs: tabs,
                    actual: tab,
                    margen: margen,
                    fondo: FichaPaleta.fondoPagina(context),
                    onChanged: (t) => setState(() => _tab = t),
                  ),
                ),
                SliverPadding(
                  padding: margen.copyWith(top: 4, bottom: 32),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Revisión de RRHH (Permisos no se toca).
                        if (tab != _Tab.permisos)
                          PermissionWidget(
                            buttonName: 'btnFichaVerTodos',
                            child: PanelRevisionRrhh(codEmpleado: _cod),
                          ),
                        ..._progreso(tab, completitud, ancho: ancho),
                        _pagina(tab, emp, editar: editar, ancho: ancho),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Margen lateral que centra el contenido en monitores grandes.
  double _margenAncho(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final sobra = (w - _anchoMaximo) / 2;
    return sobra > 24 ? sobra : 24;
  }

  /// Tarjeta de completitud: completa en "Información" y una franja
  /// compacta en las demás pestañas (salvo Permisos, que no se toca).
  /// Se muestra si la ficha es propia o si el servidor mandó alertas.
  List<Widget> _progreso(
    _Tab tab,
    FichaCompletitudEntity? completitud, {
    required bool ancho,
  }) {
    if (completitud == null || tab == _Tab.permisos) return const [];
    if (!completitud.estado.esPropia && completitud.alertas.isEmpty) {
      return const [];
    }
    final progreso = ProgresoFicha.de(completitud);
    final compacta = tab != _Tab.info;
    return [
      FichaProgresoCard(
        codEmpleado: _cod,
        progreso: progreso,
        compacta: compacta,
        onIrAPaso: (p) => _irAPaso(p, ancho: ancho),
        onVerDetalle: compacta ? () => setState(() => _tab = _Tab.info) : null,
      ),
      const SizedBox(height: 16),
    ];
  }

  /// Contenido de una pestaña. Cada sección trae su propia tarjeta
  /// ([FichaTarjeta] / [FichaSeccionCard]); aquí no se envuelve ninguna.
  Widget _pagina(
    _Tab tab,
    EmpleadoEntity emp, {
    required bool editar,
    required bool ancho,
  }) {
    final codPersona = emp.codPersona;
    // SeccionFoto se unificó en _CabeceraEmpleado (web y móvil); se conserva
    // comentada para no duplicar la foto de perfil en la ficha.
    // final foto = KeyedSubtree(
    //   key: _keyFoto,
    //   child: SeccionFoto(codEmpleado: _cod, habilitarEdicion: editar),
    // );
    final personal = <Widget>[
      KeyedSubtree(
        key: _keyPersona,
        child: PersonaSection(
          empleado: emp,
          codPersona: codPersona,
          codEmpleado: _cod,
          habilitarEdicion: editar,
        ),
      ),
      KeyedSubtree(
        key: _keyLicencia,
        child: LicenciaConducirSeccion(
          codPersona: codPersona,
          codEmpleadoFicha: _cod,
          habilitarEdicion: editar,
        ),
      ),
    ];
    final contacto = <Widget>[
      KeyedSubtree(
        key: _keyTelefono,
        child: TelefonoSection(
          codPersona: codPersona,
          codEmpleadoFicha: _cod,
          habilitarEdicion: editar,
        ),
      ),
      KeyedSubtree(
        key: _keyEmail,
        child: EmailSeccion(
          codPersona: codPersona,
          codEmpleadoFicha: _cod,
          habilitarEdicion: editar,
        ),
      ),
    ];
    final laboral = <Widget>[
      RelacionLaboralSeccion(codEmpleado: _cod),
      // Widgets de Permisos y Vacaciones: no traen tarjeta, se la da la ficha.
      FichaTarjeta(
        padding: EdgeInsets.zero,
        child: VacacionResumenWidget(codEmpleado: _cod),
      ),
    ];
    final bloqueo = EstadoBloqueoFicha(codEmpleado: _cod);

    return switch (tab) {
      // Lo principal a la izquierda (se lee primero): datos personales y
      // licencias; a la derecha contacto, relación laboral y vacaciones.
      _Tab.info when ancho => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: _columna(personal, cabecera: bloqueo)),
          const SizedBox(width: 20),
          // Expanded(child: _columna([foto, ...contacto, ...laboral])),
          // Relación laboral y vacaciones arriba; teléfonos y correos debajo.
          Expanded(child: _columna([...laboral, ...contacto])),
        ],
      ),
      // _Tab.info => _columna([...personal, foto], cabecera: bloqueo),
      _Tab.info => _columna(personal, cabecera: bloqueo),
      _Tab.contacto => _columna(contacto),
      _Tab.formacion => FormacionSecccion(
        codEmpleado: _cod,
        habilitarEdicion: editar,
      ),
      _Tab.experiencia => ExperienciaLaboralSeccion(
        codEmpleado: _cod,
        habilitarEdicion: editar,
      ),
      _Tab.laboral => _columna(laboral),
      _Tab.permisos => FichaTarjeta(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: MisSolicitudesWidget(codEmpleado: _cod),
      ),
    };
  }

  /// Secciones apiladas con 16 px entre ellas. [cabecera] va arriba sin
  /// separación propia (el estado de bloqueo no ocupa lugar si no aplica).
  Widget _columna(List<Widget> secciones, {Widget? cabecera}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cabecera != null) cabecera,
        for (var i = 0; i < secciones.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          secciones[i],
        ],
      ],
    );
  }
}

/// Encabezado de perfil: foto (con cambio/subida y alerta FOTO_PERFIL),
/// nombre, cargo, empresa/sucursal y estado.
class _CabeceraEmpleado extends ConsumerStatefulWidget {
  const _CabeceraEmpleado({
    required this.empleado,
    required this.codEmpleado,
    required this.esPropia,
    required this.habilitarEdicion,
    required this.ancho,
  });

  final EmpleadoEntity empleado;
  final int codEmpleado;
  final bool esPropia;
  final bool habilitarEdicion;
  final bool ancho;

  @override
  ConsumerState<_CabeceraEmpleado> createState() => _CabeceraEmpleadoState();
}

class _CabeceraEmpleadoState extends ConsumerState<_CabeceraEmpleado> {
  /// Imagen elegida y todavía no subida.
  Uint8List? _nueva;

  String get _heroTag => 'empleado-imagen-${widget.codEmpleado}';

  bool get _esMovil {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.android || p == TargetPlatform.iOS;
  }

  @override
  void didUpdateWidget(covariant _CabeceraEmpleado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.codEmpleado != widget.codEmpleado) {
      _nueva = null;
    }
  }

  Future<void> _elegir(ImageSource origen) async {
    try {
      final imagen = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (imagen == null) return;
      final bytes = await imagen.readAsBytes();
      if (mounted) setState(() => _nueva = bytes);
    } catch (e) {
      if (mounted) {
        avisar(context, 'No se pudo obtener la imagen.', esError: true);
      }
      console('Error al elegir imagen: $e');
    }
  }

  /// Sube la foto. Queda pendiente de aprobación, así que NO se incrementa
  /// imageVersionProvider: la foto visible sigue siendo la anterior.
  Future<void> _subir() async {
    final bytes = _nueva;
    if (bytes == null) return;
    final ok = await executeABM(
      ref: ref,
      context: context,
      operation:
          () => ref.read(
            subirFotoProvider((widget.codEmpleado, bytes)).future,
          ),
      providersToInvalidate: [documentosPendientesProvider],
      successMessage: 'Imagen subida correctamente, espere aprobación.',
    );
    if (ok && mounted) setState(() => _nueva = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final e = widget.empleado;
    final ancho = widget.ancho;
    final editar = widget.habilitarEdicion;
    final nueva = _nueva;

    // La falta de foto (alerta FOTO_PERFIL) ya no se repite aquí: está como
    // paso "Foto de perfil" en FichaProgresoCard, que trae hasta esta cabecera.

    final nombre =
        (e.persona.datoPersona ?? '').trim().isNotEmpty
            ? e.persona.datoPersona!.trim()
            : e.datoPersona.trim();
    final cargo =
        (e.empleadoCargo.cargoSucursal?.cargo?.descripcion ?? '').trim();
    final empresa = e.empresa.nombre.trim();
    final sucursal = e.sucursal.nombre.trim().toUpperCase();
    final activo = e.relEmpEmpr.esActivo == 1;

    // Sobre el fondo de color, las pastillas van claras y legibles.
    final chipFondo = cs.onPrimary.withValues(alpha: 0.16);
    Widget pastilla(IconData icono, String texto) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: chipFondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: cs.onPrimary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    Widget botonFoto({
      required IconData icono,
      required String texto,
      required String tooltip,
      required VoidCallback onTap,
      Color? fondo,
      Color? frente,
      Color? borde,
    }) {
      final fg = frente ?? cs.onPrimary;
      return Tooltip(
        message: tooltip,
        child: Material(
          color: fondo ?? chipFondo,
          shape: StadiumBorder(
            side: BorderSide(
              color: borde ?? cs.onPrimary.withValues(alpha: 0.35),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icono, size: 15, color: fg),
                  const SizedBox(width: 5),
                  Text(
                    texto,
                    style: TextStyle(
                      color: fg,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final lado = ancho ? 92.0 : 68.0;
    final avatar = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cs.onPrimary.withValues(alpha: 0.9),
      ),
      child:
          nueva != null
              ? Hero(
                tag: _heroTag,
                child: GestureDetector(
                  onTap:
                      () => mostrarImagenAmpliada(
                        context,
                        heroTag: _heroTag,
                        imagen: Image.memory(nueva, fit: BoxFit.contain),
                      ),
                  child: ClipOval(
                    child: Image.memory(
                      nueva,
                      width: lado,
                      height: lado,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              )
              : EmpleadoAvatar(
                codEmpleado: widget.codEmpleado,
                lado: lado,
                conHero: true,
              ),
    );

    final datos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          nombre,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w800,
            fontSize: ancho ? 24 : 18,
            height: 1.2,
          ),
        ),
        if (cargo.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            cargo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onPrimary.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    final pastillas = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                activo ? Icons.check_circle : Icons.cancel,
                size: 14,
                color: activo ? FichaEstadoActivo.verde(context) : cs.error,
              ),
              const SizedBox(width: 5),
              Text(
                activo ? 'Activo' : 'Inactivo',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: activo ? FichaEstadoActivo.verde(context) : cs.error,
                ),
              ),
            ],
          ),
        ),
        if (widget.esPropia) pastilla(Icons.person, 'Mi ficha'),
        if (empresa.isNotEmpty) pastilla(Icons.business_outlined, empresa),
        if (sucursal.isNotEmpty) pastilla(Icons.location_on_outlined, sucursal),
      ],
    );

    final Widget? accionesFoto =
        !editar
            ? null
            : Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (nueva != null) ...[
                  botonFoto(
                    icono: Icons.check,
                    texto: 'Guardar foto',
                    tooltip: 'Guardar',
                    onTap: _subir,
                    fondo: cs.surface,
                    frente: FichaEstadoActivo.verde(context),
                    borde: cs.surface,
                  ),
                  botonFoto(
                    icono: Icons.close,
                    texto: 'Cancelar',
                    tooltip: 'Cancelar',
                    onTap: () => setState(() => _nueva = null),
                    fondo: cs.errorContainer,
                    frente: cs.onErrorContainer,
                    borde: cs.errorContainer,
                  ),
                ] else ...[
                  botonFoto(
                    icono: Icons.photo_library_outlined,
                    texto: 'Cambiar foto',
                    tooltip: 'Seleccionar de galería',
                    onTap: () => _elegir(ImageSource.gallery),
                  ),
                  if (_esMovil)
                    botonFoto(
                      icono: Icons.camera_alt_outlined,
                      texto: 'Tomar foto',
                      tooltip: 'Tomar foto',
                      onTap: () => _elegir(ImageSource.camera),
                    ),
                ],
              ],
            );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary,
            Color.alphaBlend(cs.tertiary.withValues(alpha: 0.45), cs.primary),
          ],
        ),
      ),
      padding: EdgeInsets.all(ancho ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ancho)
            Row(
              children: [
                avatar,
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      datos,
                      const SizedBox(height: 12),
                      pastillas,
                      if (accionesFoto != null) ...[
                        const SizedBox(height: 10),
                        accionesFoto,
                      ],
                    ],
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                avatar,
                const SizedBox(width: 14),
                Expanded(child: datos),
              ],
            ),
            const SizedBox(height: 12),
            pastillas,
            if (accionesFoto != null) ...[
              const SizedBox(height: 10),
              accionesFoto,
            ],
          ],
        ],
      ),
    );
  }
}

/// Barra de pestañas fija bajo la cabecera.
class _BarraTabsDelegate extends SliverPersistentHeaderDelegate {
  _BarraTabsDelegate({
    required this.tabs,
    required this.actual,
    required this.margen,
    required this.fondo,
    required this.onChanged,
  });

  final List<_Tab> tabs;
  final _Tab actual;
  final EdgeInsets margen;
  final Color fondo;
  final ValueChanged<_Tab> onChanged;

  static const double _alto = 64;

  @override
  double get minExtent => _alto;
  @override
  double get maxExtent => _alto;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: fondo,
        border:
            overlaps
                ? Border(bottom: BorderSide(color: cs.outlineVariant))
                : null,
      ),
      alignment: Alignment.centerLeft,
      child: _BarraTabs(
        tabs: tabs,
        actual: actual,
        margen: margen,
        onChanged: onChanged,
      ),
    );
  }

  @override
  bool shouldRebuild(_BarraTabsDelegate old) =>
      old.actual != actual ||
      old.tabs != tabs ||
      old.margen != margen ||
      old.fondo != fondo;
}

/// Pestañas en pastillas: desplazables en horizontal si no caben, con la
/// seleccionada siempre a la vista. Altas (44 px) para tocarlas con el
/// pulgar.
class _BarraTabs extends StatefulWidget {
  const _BarraTabs({
    required this.tabs,
    required this.actual,
    required this.margen,
    required this.onChanged,
  });

  final List<_Tab> tabs;
  final _Tab actual;
  final EdgeInsets margen;
  final ValueChanged<_Tab> onChanged;

  @override
  State<_BarraTabs> createState() => _BarraTabsState();
}

class _BarraTabsState extends State<_BarraTabs> {
  final _claves = {for (final t in _Tab.values) t: GlobalKey()};
  final _desplazamiento = ScrollController();

  @override
  void initState() {
    super.initState();
    // Si la ficha se abre en otra pestaña (el atajo a Permisos), en un
    // teléfono esa pastilla queda fuera de la vista. Se mueve SÓLO la barra:
    // `ensureVisible` también desplazaría la página y taparía la cabecera.
    if (widget.actual != widget.tabs.first) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final caja = _claves[widget.actual]?.currentContext?.findRenderObject();
        if (caja == null || !_desplazamiento.hasClients) return;
        final destino =
            RenderAbstractViewport.of(caja).getOffsetToReveal(caja, 0.5).offset;
        final p = _desplazamiento.position;
        _desplazamiento.jumpTo(
          destino.clamp(p.minScrollExtent, p.maxScrollExtent),
        );
      });
    }
  }

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _BarraTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actual != widget.actual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _claves[widget.actual]?.currentContext;
        if (ctx == null || !ctx.mounted) return;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          alignment: 0.5,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      controller: _desplazamiento,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(
        horizontal: widget.margen.left,
        vertical: 10,
      ),
      child: Row(
        children: [
          for (final t in widget.tabs)
            Padding(
              key: _claves[t],
              padding: const EdgeInsets.only(right: 8),
              child: _Pastilla(
                tab: t,
                seleccionada: t == widget.actual,
                cs: cs,
                onTap: () => widget.onChanged(t),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  const _Pastilla({
    required this.tab,
    required this.seleccionada,
    required this.cs,
    required this.onTap,
  });

  final _Tab tab;
  final bool seleccionada;
  final ColorScheme cs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final frente = seleccionada ? cs.onPrimary : cs.onSurfaceVariant;
    return Semantics(
      selected: seleccionada,
      button: true,
      child: Material(
        color: seleccionada ? cs.primary : FichaPaleta.fondoTarjeta(context),
        shape: StadiumBorder(
          side: BorderSide(
            color: seleccionada ? cs.primary : cs.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab.icono, size: 18, color: frente),
                const SizedBox(width: 7),
                Text(
                  tab.titulo,
                  style: TextStyle(
                    color: frente,
                    fontSize: 14,
                    fontWeight:
                        seleccionada ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
