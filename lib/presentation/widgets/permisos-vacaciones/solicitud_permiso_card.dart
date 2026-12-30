import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/solicitud_permiso_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_permiso_vacacion_entity.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:bosque_flutter/core/state/permisos_vacacion_provider.dart';

/// Tarjeta de una solicitud de permiso o vacación.
///
/// Se lee de arriba abajo en el orden en que se decide:
/// 1. **quién** pide y **qué** pide (cabecera);
/// 2. **cuándo**, **cuánto** y **con qué saldo** (panel de datos, con el motivo);
/// 3. lo que hay que tener presente (sin anticipación, rechazo);
/// 4. **en qué paso** está y cuándo se pidió (pie), y las acciones.
///
/// Los colores salen del `ColorScheme`: el usuario elige entre nueve semillas y
/// hay modo oscuro. Los textos ya formateados (`*Txt`) llegan del SQL y se
/// muestran tal cual, para que la app y el reporte digan lo mismo.
class SolicitudPermisoCard extends ConsumerWidget {
  final SolicitudPermisoEntity item;
  final bool showEmployeeInfo;
  final Widget? actionButtons;
  final Widget? topTrailingWidget;
  final Widget? statusWidget;
  final bool isCargando;

  /// Si se da, el nombre del empleado es un enlace (p. ej. a su ficha).
  final VoidCallback? onVerEmpleado;

  const SolicitudPermisoCard({
    super.key,
    required this.item,
    this.showEmployeeInfo = true,
    this.actionButtons,
    this.topTrailingWidget,
    this.statusWidget,
    this.isCargando = false,
    this.onVerEmpleado,
  });

  String get _nombre => (item.nombreEmpleado ?? '').trim();
  String get _cargo => (item.cargoEmpleado ?? '').trim();
  String get _paso => (item.pasoActual ?? '').trim();

  /// El listado de pendientes manda «Esperando Firma de Jefatura», «Esperando
  /// Autorización de RRHH» o, si RRHH firmó primero, «Esperando Firma de
  /// Jefatura (ya autorizó Recursos Humanos)» (en «mis solicitudes»: «… (ya
  /// autorizó RRHH)»). Fuera de esos (historial) no hay pasos que mostrar.
  bool get _hayPasos => _paso.contains('Jefatura') || _paso.contains('RRHH');

  /// RRHH firmó primero y falta la jefatura (o el otro RRHH / el gerente).
  bool get _rrhhPrimero => _esRrhhPrimero(_paso);

  /// La jefatura firmó y falta RRHH.
  bool get _enRrhh => _paso.contains('RRHH') && !_rrhhPrimero;

  bool get _conAutorizacionPrevia => tieneAutorizacionPrevia(item);

  static bool _esRrhhPrimero(String paso) => paso.contains('ya autorizó');

  /// Ya tiene una firma y espera la otra, sea cual sea el orden. El SQL pone
  /// esos pasos justamente cuando hay al menos una (`cantAprobaciones > 0`).
  /// La usa también el contador «con autorización previa» del listado.
  static bool tieneAutorizacionPrevia(SolicitudPermisoEntity s) {
    final paso = (s.pasoActual ?? '').trim();
    return paso.contains('RRHH') || _esRrhhPrimero(paso);
  }

  bool get _muestraSaldo {
    final t = item.tipoPermiso.toLowerCase();
    return item.diasDisponibles != null && (t == 'vac' || t == 'pva');
  }

  String? get _autorizadoPor {
    final a = (item.autorizador ?? '').trim();
    return a.isEmpty || a == '—' ? null : a;
  }

  /// Hace cuánto se pidió, en días de calendario: ayuda a atender primero lo
  /// que lleva más tiempo esperando.
  String? get _antiguedad {
    final f = item.fechaSolicitud;
    if (f == null) return null;
    final dias =
        DateUtils.dateOnly(
          DateTime.now(),
        ).difference(DateUtils.dateOnly(f)).inDays;
    if (dias <= 0) return 'hoy';
    if (dias == 1) return 'ayer';
    return 'hace $dias días';
  }

  /// Cuánto falta para que empiece: lo que vence antes se atiende antes. Sólo
  /// en pendientes; en el historial no dice nada útil. Las fechas vienen del
  /// SQL; aquí sólo se cuentan los días.
  (String, TonoEtiqueta)? get _cercania {
    if (!_hayPasos) return null;
    final hoy = DateUtils.dateOnly(DateTime.now());
    final desde = DateUtils.dateOnly(item.desde);
    final hasta = DateUtils.dateOnly(item.hasta);
    if (hasta.isBefore(hoy)) return ('Ya pasó', TonoEtiqueta.error);
    if (desde.isBefore(hoy)) return ('En curso', TonoEtiqueta.aviso);
    final dias = (desde.difference(hoy).inHours / 24).round();
    if (dias == 0) {
      return (desde == hasta ? 'Es hoy' : 'Empieza hoy', TonoEtiqueta.aviso);
    }
    if (dias == 1) return ('Mañana', TonoEtiqueta.aviso);
    return ('En $dias días', TonoEtiqueta.neutro);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final conAutorizacion = _conAutorizacionPrevia;
    final morado = moradoAutorizacion(context);

    // Con autorización previa la tarjeta lleva borde, franja a la izquierda y
    // un velo apenas perceptible en morado: RRHH distingue de un vistazo
    // cuáles ya tienen una firma, sea del jefe o de RRHH.
    final fondo =
        conAutorizacion
            ? Color.alphaBlend(morado.withValues(alpha: 0.05), cs.surface)
            : cs.surface;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: isCargando ? 0.55 : 1.0,
      child: Material(
        color: fondo,
        shape: contornoSuperficie(
          cs,
          color: conAutorizacion ? morado : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            _contenido(context, fondo),
            if (conAutorizacion)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(width: Esp.xs, color: morado),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context, Color fondo) {
    return Padding(
      padding: const EdgeInsets.all(Esp.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cabecera(context, fondo),
          const SizedBox(height: Esp.m),
          _panelDeDatos(context),

          // Pedida sin anticipación. El texto lo arma el SQL según quién
          // mira: a RRHH le pide regularizarla (de palabra) con el empleado.
          if (item.esImprevista &&
              (item.avisoImprevisto ?? '').trim().isNotEmpty)
            NotaDelDato(
              texto: item.avisoImprevisto!.trim(),
              tono: TonoNota.aviso,
              icono: Icons.schedule_rounded,
            ),

          if ((item.motivoRechazo ?? '').trim().isNotEmpty)
            NotaDelDato(
              texto:
                  item.estado == 4
                      ? 'Motivo de anulación: ${item.motivoRechazo!.trim()}'
                      : 'Motivo de rechazo: ${item.motivoRechazo!.trim()}',
              tono: item.estado == 4 ? TonoNota.info : TonoNota.error,
            ),

          if (statusWidget != null) ...[
            const SizedBox(height: Esp.s),
            statusWidget!,
          ],

          _pie(context),

          if (actionButtons != null) ...[
            const Divider(height: Esp.xl),
            actionButtons!,
          ],
        ],
      ),
    );
  }

  // ── Cabecera: quién y qué ──────────────────────────────────────────────────

  Widget _cabecera(BuildContext context, Color fondo) {
    final tipo = _PastillaTipo(item: item);
    final derecha = topTrailingWidget ?? tipo;

    if (!showEmployeeInfo) {
      return Row(
        children: [
          Expanded(child: Align(alignment: Alignment.centerLeft, child: tipo)),
          if (topTrailingWidget != null) ...[
            const SizedBox(width: Esp.s),
            topTrailingWidget!,
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder:
          (context, cajon) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                // Align: el área del enlace abarca a la persona, no todo el
                // ancho hasta la pastilla del tipo.
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _Persona(
                    nombre: _nombre,
                    cargo: _cargo,
                    conAutorizacion: _conAutorizacionPrevia,
                    fondo: fondo,
                    onTap: onVerEmpleado,
                  ),
                ),
              ),
              const SizedBox(width: Esp.s),
              // Tope de ancho: el nombre del tipo puede ser largo («Permiso a
              // cuenta de vacación») y en un teléfono no puede empujar al
              // nombre del empleado fuera de la tarjeta.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: cajon.maxWidth * 0.42),
                child: derecha,
              ),
            ],
          ),
    );
  }

  // ── Panel: cuándo, cuánto, con qué saldo y por qué ─────────────────────────

  Widget _panelDeDatos(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final saldoNegativo = (item.diasDisponibles ?? 0) < 0;
    final cercania = _cercania;
    final motivo = item.motivo.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.chica),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Esp.xl,
            runSpacing: Esp.m,
            children: [
              _Dato(
                rotulo: 'Fechas',
                texto: item.fechasTxt ?? 'Sin fechas',
                extra:
                    cercania == null
                        ? null
                        : Etiqueta(texto: cercania.$1, tono: cercania.$2),
              ),
              _Dato(
                rotulo: 'Duración',
                texto: item.diasSolicitadosTxt ?? '0 días',
                fuerte: true,
              ),
              if (_muestraSaldo)
                _Dato(
                  rotulo: 'Saldo disponible',
                  texto: item.diasDisponiblesTxt ?? '0 días',
                  // Sólo el color sale del número: el texto es el del SQL.
                  color: saldoNegativo ? cs.error : null,
                ),
            ],
          ),
          const SizedBox(height: Esp.m),
          Text(
            'Motivo',
            style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            motivo.isEmpty ? 'Sin motivo especificado' : motivo,
            style: t.bodyMedium?.copyWith(
              color: motivo.isEmpty ? cs.onSurfaceVariant : cs.onSurface,
              fontStyle: motivo.isEmpty ? FontStyle.italic : null,
            ),
          ),
        ],
      ),
    );
  }

  // ── Pie: en qué paso va, cuándo se pidió y quién autorizó ──────────────────

  Widget _pie(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final solicitado = (item.fechaSolicitudTxt ?? '').trim();
    final antiguedad = _antiguedad;
    final autorizadoPor = _autorizadoPor;

    if (!_hayPasos && solicitado.isEmpty && autorizadoPor == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: Esp.m),
      child: Wrap(
        spacing: Esp.l,
        runSpacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (_hayPasos)
            Tooltip(
              message: _paso,
              child: _Pasos(enRrhh: _enRrhh, rrhhPrimero: _rrhhPrimero),
            ),
          // Cuándo se pidió: no cambia aunque la modifiquen.
          if (solicitado.isNotEmpty)
            Tooltip(
              message: 'Fecha y hora en que se solicitó',
              child: _Meta(
                icono: Icons.history_rounded,
                texto:
                    antiguedad == null
                        ? 'Solicitado el $solicitado'
                        : 'Solicitado el $solicitado ($antiguedad)',
              ),
            ),
          if (autorizadoPor != null)
            _Meta(
              icono: Icons.how_to_reg_outlined,
              texto: 'Autorizado por $autorizadoPor',
              // Mismo color que el paso cumplido: es la firma que lo cumplió.
              colorIcono: cs.primary,
            ),
        ],
      ),
    );
  }
}

/// Morado de «ya tiene una autorización» (borde, franja, velo e insignia).
///
/// Excepción pedida a la regla de colores del tema: es fijo y no cambia con la
/// semilla, para que se reconozca igual en cualquier tema. En oscuro va más
/// claro para que se lea sobre el fondo.
Color moradoAutorizacion(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFB39DDB)
        : const Color(0xFF7E57C2);

// ─────────────────────────────────────────────────────────────────────────────
// PIEZAS DE LA TARJETA
// ─────────────────────────────────────────────────────────────────────────────

/// Quién pide: iniciales, nombre y cargo.
///
/// Con [onTap] es un enlace: al pasar el mouse el nombre se subraya en el color
/// primario, y un ícono chico al lado avisa que lleva a otro lado (sin él, en
/// un teléfono nadie adivinaría que el nombre se toca). Toda la persona es el
/// área táctil, no sólo el texto: así llega a los 48 dp.
class _Persona extends StatefulWidget {
  const _Persona({
    required this.nombre,
    required this.cargo,
    required this.conAutorizacion,
    required this.fondo,
    this.onTap,
  });

  final String nombre;
  final String cargo;
  final bool conAutorizacion;
  final Color fondo;
  final VoidCallback? onTap;

  @override
  State<_Persona> createState() => _PersonaState();
}

class _PersonaState extends State<_Persona> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enlace = widget.onTap != null;
    final resaltado = enlace && _encima;

    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Iniciales(
          nombre: widget.nombre,
          conAutorizacion: widget.conAutorizacion,
          fondo: widget.fondo,
        ),
        const SizedBox(width: Esp.m),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      widget.nombre.isEmpty ? '—' : widget.nombre,
                      style: context.tituloSeccion()?.copyWith(
                        color: resaltado ? cs.primary : null,
                        decoration: resaltado ? TextDecoration.underline : null,
                        decorationColor: cs.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (enlace) ...[
                    const SizedBox(width: Esp.xs),
                    Icon(
                      Icons.open_in_new_rounded,
                      size: 14,
                      color: resaltado ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              if (widget.cargo.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  widget.cargo,
                  style: context.apagado(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ],
    );

    if (!enlace) return contenido;

    return Tooltip(
      message: 'Ver sus permisos en la ficha',
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _encima = v),
        borderRadius: BorderRadius.circular(Esquina.chica),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Esp.xs),
          child: contenido,
        ),
      ),
    );
  }
}

/// Las iniciales del empleado: se reconoce a la persona antes de leer.
///
/// Con autorización previa lleva una insignia con un visto, que repite en la
/// cabecera lo que dicen la franja y el paso: alguien ya autorizó.
class _Iniciales extends StatelessWidget {
  const _Iniciales({
    required this.nombre,
    required this.conAutorizacion,
    required this.fondo,
  });

  final String nombre;
  final bool conAutorizacion;

  /// El fondo de la tarjeta: el aro de la insignia lo usa para recortarse
  /// limpio sobre el círculo.
  final Color fondo;

  String get _letras {
    final partes =
        nombre.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final primera = partes.first.characters.first;
    final segunda = partes.length > 1 ? partes[1].characters.first : '';
    return (primera + segunda).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final circulo = CircleAvatar(
      radius: 20,
      backgroundColor: cs.primaryContainer,
      child: Text(
        _letras,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: cs.onPrimaryContainer,
          fontWeight: Peso.titulo,
        ),
      ),
    );
    if (!conAutorizacion) return circulo;

    return Tooltip(
      message: 'Ya tiene una autorización',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          circulo,
          Positioned(
            right: -2,
            bottom: -2,
            // El visto toma el color del fondo: contrasta con el morado en
            // claro y en oscuro.
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: moradoAutorizacion(context),
                shape: BoxShape.circle,
                border: Border.all(color: fondo, width: 2),
              ),
              child: Icon(Icons.check_rounded, size: 11, color: fondo),
            ),
          ),
        ],
      ),
    );
  }
}

/// El tipo de permiso, con su ícono. Neutro: el tipo es una categoría, no un
/// estado; el color de la tarjeta lo lleva el paso.
class _PastillaTipo extends StatelessWidget {
  const _PastillaTipo({required this.item});

  final SolicitudPermisoEntity item;

  IconData get _icono {
    switch (item.tipoPermiso.toUpperCase()) {
      case 'VAC':
        return Icons.beach_access_rounded;
      case 'PVA':
        return Icons.monetization_on_outlined;
      default:
        return Icons.event_note_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: Esp.xs),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(Esquina.pastilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icono, size: 14, color: cs.onSecondaryContainer),
          const SizedBox(width: Esp.xs),
          Flexible(
            child: DisplayValue<TipoPermisoVacacionEntity>(
              code: item.tipoPermiso,
              provider: tiposPermisoProvider((
                codEmpleado: item.codEmpleado,
                codUsuarioLogueado: 0, // 0 = todos, sólo para el nombre
              )),
              getCode: (e) => e.codTipos,
              getDescription: (e) => e.nombre,
              fallback: item.tipoPermiso,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: cs.onSecondaryContainer,
                fontWeight: Peso.titulo,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un dato con su rótulo. Más compacto que la `Metrica` de RRHH: en la
/// tarjeta conviven tres y el rango de fechas puede traer horas.
class _Dato extends StatelessWidget {
  const _Dato({
    required this.rotulo,
    required this.texto,
    this.fuerte = false,
    this.color,
    this.extra,
  });

  final String rotulo;
  final String texto;
  final bool fuerte;
  final Color? color;

  /// Algo que va pegado al valor, como la etiqueta de cuánto falta.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final valor = Text(
      texto,
      style: t.bodyMedium?.copyWith(
        fontWeight: fuerte ? Peso.dato : Peso.titulo,
        fontFeatures: cifrasTabulares,
        color: color ?? cs.onSurface,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(rotulo, style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 2),
        if (extra == null)
          valor
        else
          Wrap(
            spacing: Esp.s,
            runSpacing: Esp.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [valor, extra!],
          ),
      ],
    );
  }
}

/// Dónde está la solicitud: Jefatura → RRHH, o RRHH → Jefatura si RRHH firmó
/// primero. Los pasos van en el orden en que se firmaron: se ve de un vistazo
/// qué falta.
class _Pasos extends StatelessWidget {
  const _Pasos({required this.enRrhh, required this.rrhhPrimero});

  /// La jefatura ya firmó y falta RRHH.
  final bool enRrhh;

  /// RRHH ya firmó y falta la jefatura.
  final bool rrhhPrimero;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final primeroHecho = enRrhh || rrhhPrimero;
    final (primero, segundo) =
        rrhhPrimero ? ('RRHH', 'Jefe inmediato') : ('Jefe inmediato', 'RRHH');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Paso(texto: primero, hecho: primeroHecho, actual: !primeroHecho),
        Container(
          width: Esp.l,
          height: 2,
          margin: const EdgeInsets.symmetric(horizontal: Esp.xs),
          decoration: BoxDecoration(
            color: primeroHecho ? cs.primary : cs.outlineVariant,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        _Paso(texto: segundo, hecho: false, actual: primeroHecho),
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.texto, required this.hecho, required this.actual});

  final String texto;
  final bool hecho;
  final bool actual;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activo = hecho || actual;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          hecho
              ? Icons.check_circle_rounded
              : actual
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: activo ? cs.primary : cs.outline,
        ),
        const SizedBox(width: Esp.xs),
        Text(
          texto,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: actual ? cs.onSurface : cs.onSurfaceVariant,
            fontWeight: actual ? Peso.titulo : Peso.normal,
          ),
        ),
      ],
    );
  }
}

/// Un dato secundario del pie, con su ícono.
class _Meta extends StatelessWidget {
  const _Meta({required this.icono, required this.texto, this.colorIcono});

  final IconData icono;
  final String texto;
  final Color? colorIcono;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: colorIcono ?? cs.onSurfaceVariant),
        const SizedBox(width: Esp.xs),
        Flexible(child: Text(texto, style: context.apagado())),
      ],
    );
  }
}
