import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/domain/repositories/ficha_trabajador_repository.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';

/// Los pasos de la ficha que el servidor revisa (`f_fichaAlertas`).
///
/// Flutter no decide si un paso está completo: un paso está **pendiente**
/// cuando el servidor mandó al menos una alerta suya, y completo cuando no.
/// Los cuatro primeros se muestran siempre; los demás solo aparecen cuando el
/// servidor los reclama: documentos (CHOFER sin licencia adjunta), licencia
/// vencida, la foto de perfil (FOTO_PERFIL, según fichaExigeFoto) y la
/// revisión periódica de dependientes / garantes / referencias.
enum PasoFicha {
  datos('Datos personales', Icons.badge_outlined, siempre: true),
  ubicacion('Ubicación', Icons.location_on_outlined, siempre: true),
  telefonos('Teléfonos', Icons.phone_outlined, siempre: true),
  correos('Correos', Icons.mail_outline, siempre: true),
  foto('Foto de perfil', Icons.photo_camera_outlined),
  documentos('Documentos', Icons.folder_outlined),
  licencia('Licencia', Icons.directions_car_outlined),
  referencias('Referencias', Icons.family_restroom);

  const PasoFicha(this.titulo, this.icono, {this.siempre = false});

  final String titulo;
  final IconData icono;
  final bool siempre;

  /// A qué paso pertenece una alerta del servidor.
  static PasoFicha de(FichaAlertaEntity alerta) {
    if (alerta.codigo == 'UBICACION') return ubicacion;
    return switch (alerta.seccion) {
      'telefono' => telefonos,
      'email' => correos,
      'foto' => foto,
      'documentos' => documentos,
      'licencia' => licencia,
      'referencias' => referencias,
      _ => datos,
    };
  }
}

/// Completitud de la ficha vista como pasos: cuáles están al día y cuáles
/// tienen alertas pendientes (con el texto del servidor, tal cual).
class ProgresoFicha {
  ProgresoFicha._(this.pendientes, this.pasos, this.esPropia);

  factory ProgresoFicha.de(FichaCompletitudEntity completitud) {
    final pendientes = <PasoFicha, List<FichaAlertaEntity>>{};
    for (final alerta in completitud.alertas) {
      pendientes.putIfAbsent(PasoFicha.de(alerta), () => []).add(alerta);
    }
    return ProgresoFicha._(pendientes, [
      for (final p in PasoFicha.values)
        if (p.siempre || pendientes.containsKey(p)) p,
    ], completitud.estado.esPropia);
  }

  /// Alertas del servidor por paso pendiente.
  final Map<PasoFicha, List<FichaAlertaEntity>> pendientes;

  /// La ficha es del usuario que mira (si no, es RRHH revisando una ajena).
  final bool esPropia;

  /// Pasos que se muestran, en orden.
  final List<PasoFicha> pasos;

  int get total => pasos.length;
  int get completos => total - pendientes.length;
  bool get completa => pendientes.isEmpty;
  double get fraccion => total == 0 ? 1 : completos / total;
  int get porcentaje => (fraccion * 100).round();
}

/// Tarjeta de completitud: cuánto falta, qué pasos están al día y un acceso
/// directo a cada pendiente. Es el único lugar de la ficha donde se listan
/// las alertas del servidor (las secciones ya no repiten el banner).
///
/// En la ficha propia le habla al trabajador ("Su ficha…") y ofrece "Tengo
/// todo al día" en los pasos de revisión periódica; vista por RRHH usa un
/// tono neutro y no ofrece ese botón (confirma la ficha del usuario logueado).
///
/// Con [compacta] es una sola franja (para las pestañas que no son la
/// principal): el avance y un toque para ir a ver los pendientes.
class FichaProgresoCard extends StatelessWidget {
  const FichaProgresoCard({
    super.key,
    required this.codEmpleado,
    required this.progreso,
    required this.onIrAPaso,
    this.compacta = false,
    this.onVerDetalle,
  });

  /// Ficha mostrada: la usa "Tengo todo al día" para refrescar las alertas.
  final int codEmpleado;
  final ProgresoFicha progreso;

  /// Lleva a la sección donde se completa (o se revisa) el paso.
  final ValueChanged<PasoFicha> onIrAPaso;
  final bool compacta;

  /// Solo en [compacta]: abre la tarjeta completa.
  final VoidCallback? onVerDetalle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = progreso;
    final faltan = p.pendientes.length;
    final acento = p.completa ? FichaEstadoActivo.verde(context) : cs.primary;

    final propia = p.esPropia;
    final titulo = switch ((p.completa, propia)) {
      (true, true) => '¡Excelente! Su ficha está completa',
      (true, false) => 'Ficha completa y al día',
      (false, true) => 'Su ficha está al ${p.porcentaje} %',
      (false, false) => 'Completitud de la ficha: ${p.porcentaje} %',
    };
    final faltanTexto = faltan == 1 ? 'falta 1 paso' : 'faltan $faltan pasos';
    final detalle = switch ((p.completa, propia)) {
      (true, true) =>
        'Gracias por mantener sus datos al día. Vuelva a revisarla '
            'cuando cambie de domicilio, teléfono o correo.',
      (true, false) => 'El trabajador no tiene datos pendientes.',
      (false, true) =>
        faltan == 1
            ? 'Solo falta 1 paso para tenerla al día.'
            : 'Faltan $faltan pasos para tenerla al día.',
      (false, false) =>
        faltan == 1
            ? 'Al trabajador le falta 1 paso por completar.'
            : 'Al trabajador le faltan $faltan pasos por completar.',
    };
    final textoCompacto =
        p.completa
            ? (propia
                ? 'Su ficha está completa y al día'
                : 'Ficha completa y al día')
            : '$titulo · $faltanTexto';

    final decoracion = BoxDecoration(
      color: Color.alphaBlend(
        acento.withValues(alpha: 0.07),
        FichaPaleta.fondoTarjeta(context),
      ),
      borderRadius: BorderRadius.circular(Esquina.media),
      border: Border.all(color: acento.withValues(alpha: 0.35)),
    );

    if (compacta) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onVerDetalle,
          borderRadius: BorderRadius.circular(Esquina.media),
          child: Ink(
            decoration: decoracion,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _Anillo(progreso: p, acento: acento, lado: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    textoCompacto,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!p.completa && onVerDetalle != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    'Ver',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(Icons.chevron_right, color: cs.primary, size: 20),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: decoracion,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Anillo(progreso: p, acento: acento, lado: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detalle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Pasos al día: pastillas compactas; un toque lleva a revisarlos.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final paso in p.pasos)
                if (!p.pendientes.containsKey(paso))
                  _PasoListo(
                    paso: paso,
                    color: FichaEstadoActivo.verde(context),
                    onTap: () => onIrAPaso(paso),
                  ),
            ],
          ),
          // Pasos pendientes: qué pide el servidor y el acceso para hacerlo.
          for (final paso in p.pasos)
            if (p.pendientes[paso] case final alertas?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _PasoPendiente(
                  paso: paso,
                  alertas: alertas,
                  onTap: () => onIrAPaso(paso),
                  accion: _alDia(paso, alertas),
                ),
              ),
        ],
      ),
    );
  }

  /// "Tengo todo al día" para los pasos de revisión periódica, solo en la
  /// ficha propia (el endpoint confirma la ficha del usuario logueado).
  Widget? _alDia(PasoFicha paso, List<FichaAlertaEntity> alertas) {
    if (!progreso.esPropia) return null;
    bool tiene(String codigo) => alertas.any((a) => a.codigo == codigo);
    final tipo = switch (paso) {
      PasoFicha.datos when tiene('DOMICILIO_DESACTUALIZADO') =>
        kConfirmarDomicilio,
      PasoFicha.referencias when tiene('REFERENCIAS_DESACTUALIZADAS') =>
        kConfirmarReferencias,
      _ => null,
    };
    return tipo == null
        ? null
        : BotonFichaAlDia(codEmpleado: codEmpleado, tipo: tipo);
  }
}

/// Avance en anillo, animado al aparecer y cada vez que cambia.
class _Anillo extends StatelessWidget {
  const _Anillo({
    required this.progreso,
    required this.acento,
    required this.lado,
  });

  final ProgresoFicha progreso;
  final Color acento;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: lado,
      height: lado,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progreso.fraccion),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder:
            (_, valor, __) => Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: valor,
                  strokeWidth: lado * 0.1,
                  strokeCap: StrokeCap.round,
                  backgroundColor: cs.surfaceContainerHighest,
                  color: acento,
                ),
                Center(
                  child:
                      progreso.completa
                          ? Icon(Icons.check, color: acento, size: lado * 0.46)
                          : Text(
                            '${progreso.completos}/${progreso.total}',
                            style: TextStyle(
                              fontSize: lado * 0.27,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                ),
              ],
            ),
      ),
    );
  }
}

class _PasoListo extends StatelessWidget {
  const _PasoListo({
    required this.paso,
    required this.color,
    required this.onTap,
  });

  final PasoFicha paso;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Esquina.pastilla),
        child: FichaChip(
          texto: paso.titulo,
          icono: Icons.check_circle,
          color: color,
        ),
      ),
    );
  }
}

/// Un paso pendiente: sus alertas y "Completar". Con [accion] ("Tengo todo
/// al día") la acción y el enlace van en una fila propia bajo el texto, que
/// se parte en dos líneas si no cabe (sin desbordes en móvil).
class _PasoPendiente extends StatelessWidget {
  const _PasoPendiente({
    required this.paso,
    required this.alertas,
    required this.onTap,
    this.accion,
  });

  final PasoFicha paso;
  final List<FichaAlertaEntity> alertas;
  final VoidCallback onTap;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Un paso con alguna alerta de nivel error pesa más que un aviso.
    final esError = alertas.any((a) => a.esError);
    final (fondo, frente) =
        esError
            ? (cs.errorContainer, cs.onErrorContainer)
            : (cs.tertiaryContainer, cs.onTertiaryContainer);

    final completar = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Completar',
          style: TextStyle(
            fontSize: 13,
            color: cs.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Icon(Icons.chevron_right, color: cs.primary, size: 20),
      ],
    );
    final accion = this.accion;

    return Material(
      color: FichaPaleta.fondoTarjeta(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          child: Row(
            children: [
              FichaInsignia(
                icono: paso.icono,
                lado: 36,
                fondo: fondo,
                color: frente,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paso.titulo,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final a in alertas)
                      Text(
                        a.mensaje,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.25,
                        ),
                      ),
                    if (accion != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [accion, completar],
                      ),
                    ],
                  ],
                ),
              ),
              if (accion == null) ...[const SizedBox(width: 6), completar],
            ],
          ),
        ),
      ),
    );
  }
}
