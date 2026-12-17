/// "Aprobar y aplicar a SAP": el dialogo de aprobar una propuesta que lleva
/// cambios de tipo incluidos. Hace dos cosas en orden, sin salir de aqui:
///
/// 1. aprueba la propuesta (aplica sus precios, `/resolverPropuesta`);
/// 2. si salio bien, aplica los cambios de tipo (`/propuesta-tipo/aplicar` con
///    simular en false): escribe el tipo en SAP real (3 empresas) y despues en
///    Bosque.
///
/// No hay casilla «Simular»: la confirmacion de este dialogo es la confirmacion.
/// Si la aprobacion falla, no se aplica nada. Si la aprobacion sale bien y el
/// tipo falla, el dialogo lo dice sin rodeos (la propuesta YA esta aprobada, el
/// tipo quedo pendiente) y deja reintentar solo el tipo. Quien aprueba pero no
/// tiene el permiso de aplicar solo aprueba: el tipo queda pendiente.
///
/// Dialogo en escritorio y tableta (600 px o mas); hoja inferior en telefono.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/config_sap_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/propuesta_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_en_autorizacion.dart';
import 'package:bosque_flutter/presentation/widgets/precios/seccion_aplicar_tipo.dart';

/// Abre el dialogo. Devuelve true si la propuesta quedo aprobada (aunque el tipo
/// haya quedado pendiente).
Future<bool> abrirAprobarConTipo(
  BuildContext context, {
  required PropuestaEnAutorizacion fila,
  required List<PropuestaTipoListadoEntity> cambios,
  required bool puedeAplicar,
}) async {
  final tam = MediaQuery.sizeOf(context);
  Widget contenido(bool hoja) => _Contenido(
    fila: fila,
    cambios: cambios,
    puedeAplicar: puedeAplicar,
    hoja: hoja,
  );
  final r =
      tam.width < 600
          ? await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            isDismissible: false,
            enableDrag: false,
            useSafeArea: true,
            builder:
                (_) =>
                    SizedBox(height: tam.height * 0.92, child: contenido(true)),
          )
          : await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder:
                (_) => Dialog(
                  insetPadding: const EdgeInsets.all(Esp.l),
                  child: SizedBox(
                    width: tam.width * 0.92 < 960 ? tam.width * 0.92 : 960,
                    height: tam.height * 0.9,
                    child: contenido(false),
                  ),
                ),
          );
  return r ?? false;
}

enum _Fase { confirmar, aprobando, aplicando, listo }

class _Contenido extends ConsumerStatefulWidget {
  const _Contenido({
    required this.fila,
    required this.cambios,
    required this.puedeAplicar,
    required this.hoja,
  });

  final PropuestaEnAutorizacion fila;
  final List<PropuestaTipoListadoEntity> cambios;
  final bool puedeAplicar;
  final bool hoja;

  @override
  ConsumerState<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends ConsumerState<_Contenido> {
  _Fase _fase = _Fase.confirmar;

  /// La aprobacion salio bien: pase lo que pase despues, ya no se deshace.
  bool _aprobada = false;

  /// Por que no se pudo aprobar (el dialogo sigue en la confirmacion).
  String? _errorAprobar;

  /// Por que no se pudo aplicar el tipo (la propuesta YA esta aprobada).
  String? _errorAplicar;
  ResultadoAplicarTipoEntity? _resultado;

  BigInt get _id => widget.fila.idPropuesta;
  bool get _trabajando => _fase == _Fase.aprobando || _fase == _Fase.aplicando;

  /// Lo que hay que refrescar tras cualquier resultado: los cambios de la
  /// propuesta, los pendientes de Parametros y el listado (estado).
  void _refrescar() {
    ref.invalidate(cambiosTipoPropuestaProvider(_id));
    ref.invalidate(cambiosTipoPendientesProvider);
    ref.invalidate(propuestasParaAutorizarProvider);
  }

  Future<void> _aprobarYAplicar() async {
    setState(() {
      _fase = _Fase.aprobando;
      _errorAprobar = null;
    });
    final notifier = ref.read(propuestaProvider.notifier);
    final ok = await notifier.resolverPropuesta(
      idPropuesta: _id,
      esAprobada: 1,
    );
    if (!mounted) return;
    if (!ok) {
      // No se aprobo: no se llama a aplicar.
      final error =
          ref.read(propuestaProvider).error ??
          'No se pudo aprobar la propuesta. Intente de nuevo.';
      notifier.limpiarError();
      setState(() {
        _fase = _Fase.confirmar;
        _errorAprobar = error;
      });
      return;
    }
    _aprobada = true;
    _refrescar();
    if (!widget.puedeAplicar) {
      setState(() => _fase = _Fase.listo);
      return;
    }
    await _aplicar();
  }

  /// Aplica el tipo. Es el mismo paso del reintento.
  Future<void> _aplicar() async {
    setState(() {
      _fase = _Fase.aplicando;
      _errorAplicar = null;
    });
    final notifier = ref.read(propuestaTipoAccionesProvider.notifier);
    final ok = await notifier.aplicar(idPropuesta: _id, simular: false);
    if (!mounted) return;
    final estado = ref.read(propuestaTipoAccionesProvider);
    final error =
        ok
            ? null
            : (estado.error ?? 'No se pudo aplicar el tipo. Intente de nuevo.');
    if (!ok) notifier.descartarError();
    _refrescar();
    setState(() {
      _fase = _Fase.listo;
      _errorAplicar = error;
      _resultado = ok ? estado.resultados[_id] : null;
    });
  }

  void _cerrar() => Navigator.pop(context, _aprobada);

  @override
  Widget build(BuildContext context) {
    // Se observa para que el estado de aplicar viva mientras el dialogo esta
    // abierto (autoDispose): sin esto el resultado se perderia.
    ref.watch(propuestaTipoAccionesProvider);
    // El ambiente de SAP (sin dato se asume el real).
    final ambiente = ref.watch(ambienteSapProvider);
    final cs = context.cs;
    final fila = widget.fila;
    final porAplicar = widget.puedeAplicar;
    final hayFallidos = (_resultado?.fallidos ?? 0) > 0;
    // Hay algo del tipo por (re)intentar: fallo del servidor o cambios fallidos.
    final tipoPendiente =
        _aprobada && porAplicar && (_errorAplicar != null || hayFallidos);

    return PopScope(
      canPop: !_trabajando,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Esp.l,
              widget.hoja ? 0 : Esp.m,
              Esp.l,
              Esp.s,
            ),
            child: Row(
              children: [
                Icon(Icons.gavel_outlined, color: cs.primary),
                const SizedBox(width: Esp.s),
                Expanded(
                  child: Text(
                    'Aprobar la propuesta ${fila.numero}',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: Peso.titulo),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 2,
            child:
                _trabajando
                    ? const LinearProgressIndicator(minHeight: 2)
                    : null,
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Esp.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '«${fila.titulo}»',
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontWeight: Peso.titulo),
                  ),
                  const SizedBox(height: Esp.xs),
                  Text(
                    '${fila.etiquetaTipo} · propuesta por '
                    '${fila.propuestoPor.trim().isEmpty ? 'un usuario que ya no figura' : fila.propuestoPor.trim()}'
                    ' el ${fila.fechaPropuesta}',
                    style: context.apagado(),
                  ),
                  const SizedBox(height: Esp.m),
                  if (_fase == _Fase.confirmar)
                    ..._avisos(porAplicar, ambiente),
                  if (_errorAprobar != null) ...[
                    const SizedBox(height: Esp.s),
                    NotaDelDato(
                      tono: TonoNota.error,
                      texto:
                          'No se pudo aprobar la propuesta. No se aplicó nada '
                          '(ni precios ni tipo): $_errorAprobar',
                    ),
                  ],
                  if (_fase != _Fase.confirmar) ...[
                    _Pasos(
                      fase: _fase,
                      aprobada: _aprobada,
                      porAplicar: porAplicar,
                      errorAplicar: _errorAplicar != null || hayFallidos,
                      ambiente: _resultado?.ambiente ?? '',
                    ),
                    const SizedBox(height: Esp.m),
                  ],
                  if (_fase == _Fase.listo) ..._resultadoFinal(tipoPendiente),
                  const SizedBox(height: Esp.m),
                  Text(
                    'Los cambios de tipo de esta propuesta',
                    style: context.tituloSeccion(),
                  ),
                  const SizedBox(height: Esp.s),
                  ListaCambiosTipo(filas: widget.cambios),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(Esp.m),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: Esp.s,
              runSpacing: Esp.s,
              children: _acciones(tipoPendiente),
            ),
          ),
        ],
      ),
    );
  }

  /// Los avisos de antes de confirmar: precios y, si corresponde, SAP real.
  List<Widget> _avisos(bool porAplicar, AmbienteSap ambiente) => [
    const NotaDelDato(
      tono: TonoNota.aviso,
      texto:
          'Al aprobar, los precios propuestos pasan a ser los precios de venta '
          'vigentes de toda la empresa. El cambio es inmediato y no se deshace '
          'desde el sistema.',
    ),
    const SizedBox(height: Esp.s),
    porAplicar
        ? NotaDelDato(
          // En PRUEBA no hay alarma: no toca el SAP real.
          tono: ambiente.esProduccion ? TonoNota.aviso : TonoNota.info,
          icono: Icons.cloud_upload_outlined,
          texto:
              'Además se escribirá el tipo en ${ambiente.textoSap}, en las tres '
              'empresas ($empresasSap), y luego en Bosque. Puede tardar varios '
              'minutos.',
        )
        : const NotaDelDato(
          tono: TonoNota.info,
          texto:
              'Usted puede aprobar, pero no aplicar el tipo (falta el permiso). '
              'El tipo quedará pendiente: alguien con el permiso debe aplicarlo '
              '(avise a Sistemas).',
        ),
  ];

  /// Lo que se dice al terminar, segun como salio cada paso.
  List<Widget> _resultadoFinal(bool tipoPendiente) => [
    if (_aprobada)
      NotaDelDato(
        tono: TonoNota.exito,
        texto:
            tipoPendiente
                ? 'La propuesta ${widget.fila.numero} YA quedó aprobada y sus '
                    'precios ya están aplicados. Eso no se deshace.'
                : 'Propuesta ${widget.fila.numero} aprobada y precios aplicados.',
      ),
    if (_aprobada && !widget.puedeAplicar) ...[
      const SizedBox(height: Esp.s),
      const NotaDelDato(
        tono: TonoNota.info,
        texto:
            'El tipo quedó pendiente: alguien con el permiso debe aplicarlo '
            '(avise a Sistemas).',
      ),
    ],
    if (_errorAplicar != null) ...[
      const SizedBox(height: Esp.s),
      NotaDelDato(
        tono: TonoNota.error,
        texto: 'El tipo NO se aplicó y quedó pendiente: $_errorAplicar',
      ),
      const SizedBox(height: Esp.s),
      const NotaDelDato(
        tono: TonoNota.info,
        texto:
            'Puede reintentarlo ahora. Si cierra este diálogo, avise a Sistemas '
            'para aplicarlo.',
      ),
    ],
    if (_resultado != null) ...[
      const SizedBox(height: Esp.s),
      if ((_resultado!.fallidos) > 0)
        const NotaDelDato(
          tono: TonoNota.aviso,
          texto:
              'Algunos cambios de tipo no se aplicaron. Reintente ahora; si cierra '
              'este diálogo, avise a Sistemas.',
        ),
      const SizedBox(height: Esp.s),
      ResultadoAplicarTipoVista(
        resultado: _resultado!,
        titulo: 'Resultado del tipo',
      ),
    ],
  ];

  List<Widget> _acciones(bool tipoPendiente) {
    switch (_fase) {
      case _Fase.confirmar:
        return [
          TextButton(onPressed: _cerrar, child: const Text('Cancelar')),
          FilledButton.icon(
            onPressed: _aprobarYAplicar,
            icon: Icon(
              widget.puedeAplicar
                  ? Icons.cloud_upload_outlined
                  : Icons.check_circle_outline,
              size: 18,
            ),
            label: Text(
              widget.puedeAplicar
                  ? 'Aprobar y aplicar a SAP'
                  : 'Aprobar (el tipo quedará pendiente)',
            ),
          ),
        ];
      case _Fase.aprobando:
      case _Fase.aplicando:
        // Sin botones mientras trabaja: se ve el progreso y la pantalla de
        // atras sigue sin bloquearse.
        return const [];
      case _Fase.listo:
        return [
          if (tipoPendiente)
            FilledButton.icon(
              onPressed: _aplicar,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar aplicar tipo'),
            ),
          tipoPendiente
              ? OutlinedButton(onPressed: _cerrar, child: const Text('Cerrar'))
              : FilledButton(onPressed: _cerrar, child: const Text('Cerrar')),
        ];
    }
  }
}

/// El avance por pasos: que se esta haciendo y cuales ya salieron.
class _Pasos extends StatelessWidget {
  const _Pasos({
    required this.fase,
    required this.aprobada,
    required this.porAplicar,
    required this.errorAplicar,
    this.ambiente = '',
  });

  /// El ambiente que uso el servidor al aplicar (vacio si no lo dijo).
  final String ambiente;

  final _Fase fase;
  final bool aprobada;
  final bool porAplicar;
  final bool errorAplicar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    Widget paso({required String texto, required _Estado estado}) {
      final (icono, color) = switch (estado) {
        _Estado.pendiente => (
          Icons.radio_button_unchecked,
          cs.onSurfaceVariant,
        ),
        _Estado.enCurso => (Icons.sync, cs.primary),
        _Estado.hecho => (Icons.check_circle, cs.primary),
        _Estado.fallo => (Icons.error_outline, cs.error),
      };
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Esp.xs),
        child: Row(
          children: [
            Icon(icono, size: 20, color: color),
            const SizedBox(width: Esp.s),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: estado == _Estado.enCurso ? Peso.titulo : null,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final p1 =
        fase == _Fase.aprobando
            ? _Estado.enCurso
            : aprobada
            ? _Estado.hecho
            : _Estado.pendiente;
    final p2 =
        fase == _Fase.aplicando
            ? _Estado.enCurso
            : fase == _Fase.listo && aprobada
            ? (errorAplicar ? _Estado.fallo : _Estado.hecho)
            : _Estado.pendiente;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        paso(
          texto:
              fase == _Fase.aprobando
                  ? 'Aprobando propuesta… (se aplican sus precios)'
                  : aprobada
                  ? 'Propuesta aprobada y precios aplicados'
                  : 'Aprobar la propuesta y aplicar sus precios',
          estado: p1,
        ),
        if (porAplicar)
          paso(
            texto:
                fase == _Fase.aplicando
                    ? 'Aplicando tipo en SAP… puede tardar varios minutos'
                    : fase == _Fase.listo && aprobada
                    ? (errorAplicar
                        ? 'El tipo no se aplicó del todo'
                        : ambiente.isEmpty
                        ? 'Tipo cambiado en SAP y en Bosque'
                        : 'Tipo cambiado en SAP ($ambiente) y en Bosque')
                    : 'Aplicar el tipo en SAP y en Bosque',
            estado: p2,
          ),
      ],
    );
  }
}

enum _Estado { pendiente, enCurso, hecho, fallo }
