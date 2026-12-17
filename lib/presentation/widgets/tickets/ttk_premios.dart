/// Premios del bingo: asignarlos a los ganadores (panel en vivo), editarlos por
/// juego (configuración) y elegir qué ve la sala (matriz, fotos, juego).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/ttk_bingo_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_entity.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_juego_entity.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_premio_candidato_entity.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_premio_entity.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:bosque_flutter/presentation/widgets/tickets/ttk_bingo_encargado.dart';
import 'package:bosque_flutter/presentation/widgets/tickets/ttk_comun.dart';

String _nro(int n) => n.toString().padLeft(4, '0');

/// Premios del juego que el encargado elige (por defecto el que se juega):
/// asignar, cambiar, liberar y marcar la entrega, también tras cerrarlo.
class PremiosJuegoTtk extends ConsumerStatefulWidget {
  const PremiosJuegoTtk({super.key, required this.bingo});

  final TtkBingoEntity bingo;

  @override
  ConsumerState<PremiosJuegoTtk> createState() => _PremiosJuegoState();
}

class _PremiosJuegoState extends ConsumerState<PremiosJuegoTtk> {
  int? _nroJuego;

  BigInt get _cod => widget.bingo.codBingo!;

  /// El contenedor se toma antes de esperar: la pestaña puede desmontarse.
  Future<void> _correr(
    Future<bool> Function(BuildContext context) accion,
  ) async {
    final contenedor = ProviderScope.containerOf(context, listen: false);
    if (await accion(context)) {
      refrescarBingoEnTtk(contenedor, _cod);
    }
  }

  @override
  Widget build(BuildContext context) {
    final juegos = [
      for (final j
          in ref.watch(ttkJuegosProvider(_cod)).valueOrNull ??
              const <TtkBingoJuegoEntity>[])
        if (j.estado != 'PENDIENTE') j,
    ];
    final premios = ref.watch(ttkPremiosProvider(_cod));
    if (juegos.isEmpty) {
      return Text(
        'Los premios aparecen al comenzar el primer juego.',
        style: context.apagado(),
      );
    }
    final porDefecto =
        (juegos.where((j) => j.enCurso).firstOrNull ?? juegos.last).nroJuego;
    final nro =
        juegos.any((j) => j.nroJuego == _nroJuego) ? _nroJuego! : porDefecto;
    final juego = juegos.firstWhere((j) => j.nroJuego == nro);
    final lista = [
      for (final p in premios.valueOrNull ?? const <TtkBingoPremioEntity>[])
        if (p.nroJuego == nro) p,
    ];
    final repo = ref.read(ttkBingoRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: nro,
                isDense: true,
                decoration: const InputDecoration(
                  labelText: 'Premios del juego',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final j in juegos)
                    DropdownMenuItem(
                      value: j.nroJuego,
                      child: Text(
                        '${j.nroJuego} · ${j.nombre}${j.enCurso ? ' (en curso)' : ''}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _nroJuego = v),
              ),
            ),
            if (juego.estado != 'FINALIZADO')
              PermissionWidget(
                buttonName: BotonTtkBingo.confirmarGanador,
                child: IconButton(
                  tooltip: 'Agregar premio secundario',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _correr((c) => agregarPremioTtk(c, juego)),
                ),
              ),
          ],
        ),
        const SizedBox(height: Esp.s),
        if (premios.isLoading && lista.isEmpty) const LinearProgressIndicator(),
        if (juego.empatePendiente)
          Padding(
            padding: const EdgeInsets.only(bottom: Esp.s),
            child: NotaDelDato(
              tono: TonoNota.aviso,
              icono: Icons.balance_outlined,
              texto:
                  'Hay ${juego.ganadoresSinPremio} ganadores sin premio. Al asignar uno, '
                  'anota cómo se resolvió el desempate.',
            ),
          ),
        for (final p in lista)
          _FilaPremio(
            premio: p,
            alAsignar:
                () => _correr((c) => asignarPremioTtk(c, widget.bingo, p)),
            alCambiar:
                () => _correr((c) async {
                  // Libera y abre la asignación: si no elige a nadie, queda libre.
                  if (!await ejecutarTtk(
                    c,
                    () => repo.liberarPremio(p.codPremio!),
                  )) {
                    return false;
                  }
                  if (!c.mounted) return true;
                  ref.invalidate(ttkPremiosProvider(_cod));
                  final libre = TtkBingoPremioEntity(
                    codPremio: p.codPremio,
                    codJuego: p.codJuego,
                    nroJuego: p.nroJuego,
                    orden: p.orden,
                    etiqueta: p.etiqueta,
                  );
                  await asignarPremioTtk(c, widget.bingo, libre);
                  return true;
                }),
            alLiberar:
                () => _correr((c) async {
                  final ok = await confirmar(
                    c,
                    titulo: 'Liberar premio',
                    detalle: '«${p.etiqueta}» queda sin titular.',
                    textoConfirmar: 'Liberar',
                  );
                  if (!ok || !c.mounted) return false;
                  return ejecutarTtk(c, () => repo.liberarPremio(p.codPremio!));
                }),
            alEntregar:
                (v) => _correr(
                  (c) => ejecutarTtk(
                    c,
                    () => repo.entregarPremio(p.codPremio!, entregado: v),
                  ),
                ),
          ),
      ],
    );
  }
}

class _FilaPremio extends StatelessWidget {
  const _FilaPremio({
    required this.premio,
    required this.alAsignar,
    required this.alCambiar,
    required this.alLiberar,
    required this.alEntregar,
  });

  final TtkBingoPremioEntity premio;
  final VoidCallback alAsignar;
  final VoidCallback alCambiar;
  final VoidCallback alLiberar;
  final ValueChanged<bool> alEntregar;

  @override
  Widget build(BuildContext context) {
    final p = premio;
    final cs = Theme.of(context).colorScheme;
    final titular =
        p.tieneTitular
            ? 'N° ${_nro(p.nroCarton ?? 0)} · ${ttkOGuion(p.nombreTitular)}'
            : 'Sin titular';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Esp.xs),
      child: Material(
        color: cs.surfaceContainerLow,
        shape: contornoSuperficie(cs),
        child: Padding(
          padding: const EdgeInsets.all(Esp.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    p.esPrincipal
                        ? Icons.emoji_events_outlined
                        : Icons.redeem_outlined,
                    size: 18,
                    color: cs.primary,
                  ),
                  const SizedBox(width: Esp.s),
                  Expanded(
                    child: Text(
                      ttkOGuion(p.etiqueta),
                      style: context.tituloSeccion(),
                    ),
                  ),
                  if (p.entregado)
                    const Etiqueta(
                      texto: 'Entregado',
                      tono: TonoEtiqueta.exito,
                    ),
                ],
              ),
              const SizedBox(height: Esp.xs),
              Text(titular, style: p.tieneTitular ? null : context.apagado()),
              if (p.observacion != null)
                Text(p.observacion!, style: context.apagado()),
              PermissionWidget(
                buttonName: BotonTtkBingo.confirmarGanador,
                child: Padding(
                  padding: const EdgeInsets.only(top: Esp.s),
                  child: Wrap(
                    spacing: Esp.s,
                    runSpacing: Esp.xs,
                    children: [
                      if (p.puedeAsignar)
                        FilledButton.tonalIcon(
                          onPressed: alAsignar,
                          icon: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 18,
                          ),
                          label: const Text('Asignar'),
                        ),
                      if (p.puedeLiberar)
                        OutlinedButton(
                          onPressed: alCambiar,
                          child: const Text('Cambiar'),
                        ),
                      if (p.puedeLiberar)
                        TextButton(
                          onPressed: alLiberar,
                          child: const Text('Liberar'),
                        ),
                      if (p.puedeEntregar)
                        FilterChip(
                          label: const Text('Entregado'),
                          selected: p.entregado,
                          onSelected: alEntregar,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Agrega un premio secundario al juego; devuelve si se guardó.
Future<bool> agregarPremioTtk(
  BuildContext context,
  TtkBingoJuegoEntity juego,
) async {
  final contenedor = ProviderScope.containerOf(context, listen: false);
  final texto = await _pedirTexto(
    context,
    titulo: 'Premio secundario del juego ${juego.nroJuego}',
  );
  if (texto == null || !context.mounted) return false;
  return ejecutarTtk(
    context,
    () => contenedor
        .read(ttkBingoRepositoryProvider)
        .guardarPremio(
          TtkBingoPremioEntity(codJuego: juego.codJuego, descripcion: texto),
        ),
  );
}

/// Pide un texto corto (hasta 150) y lo devuelve; null si cancela.
Future<String?> _pedirTexto(
  BuildContext context, {
  required String titulo,
  String inicial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _DialogoTexto(titulo: titulo, inicial: inicial),
);

/// Dueño del controlador: se libera al desmontarse, no antes de que termine la animación de cierre.
class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({required this.titulo, required this.inicial});
  final String titulo;
  final String inicial;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final _c = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _guardar() {
    final v = _c.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: TextField(
      controller: _c,
      autofocus: true,
      maxLength: 150,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        labelText: 'Qué se gana',
        border: OutlineInputBorder(),
      ),
      onSubmitted: (_) => _guardar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _guardar, child: const Text('Guardar')),
    ],
  );
}

/// Elige a quién se asigna [premio] entre los ganadores. Con empate pide cómo
/// se resolvió; si la persona ya tenía otro premio, el SP pregunta y se reenvía.
Future<bool> asignarPremioTtk(
  BuildContext context,
  TtkBingoEntity bingo,
  TtkBingoPremioEntity premio,
) async =>
    (await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoAsignar(bingo: bingo, premio: premio),
    )) ??
    false;

class _DialogoAsignar extends ConsumerStatefulWidget {
  const _DialogoAsignar({required this.bingo, required this.premio});

  final TtkBingoEntity bingo;
  final TtkBingoPremioEntity premio;

  @override
  ConsumerState<_DialogoAsignar> createState() => _DialogoAsignarState();
}

class _DialogoAsignarState extends ConsumerState<_DialogoAsignar> {
  late final Future<List<TtkBingoPremioCandidatoEntity>> _candidatos = ref
      .read(ttkBingoRepositoryProvider)
      .candidatosPremio(widget.premio.codPremio!);
  final _motivo = TextEditingController();
  BigInt? _elegido;
  bool _guardando = false;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar(TtkBingoPremioCandidatoEntity c) async {
    final contenedor = ProviderScope.containerOf(context, listen: false);
    setState(() => _guardando = true);
    final ok = await ejecutarTtkConfirmable(
      context,
      (cambiar) => contenedor
          .read(ttkBingoRepositoryProvider)
          .asignarPremio(
            widget.premio.codPremio!,
            c.codGanador!,
            motivoDesempate:
                c.empato && c.esDelJuego ? _motivo.text.trim() : null,
            cambiar: cambiar,
          ),
      titulo: 'Cambiar de premio',
      textoConfirmar: 'Sí, cambiar',
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      HapticFeedback.mediumImpact();
      refrescarBingoEnTtk(contenedor, widget.bingo.codBingo!);
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Asignar «${ttkOGuion(widget.premio.etiqueta)}»'),
    content: SizedBox(
      width: 480,
      child: FutureBuilder<List<TtkBingoPremioCandidatoEntity>>(
        future: _candidatos,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (s.hasError) return MensajeError(error: s.error, compacto: true);
          final lista = s.data ?? const [];
          if (lista.isEmpty) {
            return Text(
              'No hay ganadores sin premio. Confirma primero al ganador.',
              style: context.apagado(),
            );
          }
          final c = lista.where((x) => x.codGanador == _elegido).firstOrNull;
          final regla = widget.bingo.reglaEmpate ?? '';
          final pideMotivo = c != null && c.empato && c.esDelJuego;
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (lista.any((x) => x.empato && x.esDelJuego) &&
                    regla.isNotEmpty) ...[
                  NotaDelDato(
                    icono: Icons.balance_outlined,
                    texto: 'Regla anunciada: $regla',
                  ),
                  const SizedBox(height: Esp.s),
                ],
                for (final x in lista)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: x.codGanador == _elegido,
                    leading: Icon(
                      x.codGanador == _elegido
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    title: Text(ttkOGuion(x.nombreEmpleado)),
                    subtitle: Text(
                      'Cartón N° ${_nro(x.nroCarton)} · juego ${x.nroJuego}'
                      '${x.premioActual == null ? '' : '\nYa tiene: ${x.premioActual}'}',
                    ),
                    onTap: () => setState(() => _elegido = x.codGanador),
                  ),
                if (pideMotivo) ...[
                  const SizedBox(height: Esp.s),
                  TextField(
                    controller: _motivo,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 300,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Cómo se resolvió el desempate',
                      hintText:
                          'Por ejemplo: sacó 6 en el dado; el otro sacó 4.',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: _guardando ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FutureBuilder<List<TtkBingoPremioCandidatoEntity>>(
        future: _candidatos,
        builder: (context, s) {
          final c =
              (s.data ?? const <TtkBingoPremioCandidatoEntity>[])
                  .where((x) => x.codGanador == _elegido)
                  .firstOrNull;
          final listo =
              c != null &&
              (!(c.empato && c.esDelJuego) || _motivo.text.trim().isNotEmpty);
          return BotonAccion(
            etiqueta: 'Asignar premio',
            etiquetaOcupado: 'Guardando…',
            ocupado: _guardando,
            onPressed: listo ? () => _guardar(c) : null,
          );
        },
      ),
    ],
  );
}

/// Qué ve la sala: matriz de bolillos, fotos de los ganadores y, con [conJuego],
/// qué juego se muestra (uno anterior o el que se juega).
class PantallaPublicaTtk extends ConsumerWidget {
  const PantallaPublicaTtk({
    super.key,
    required this.bingo,
    this.conJuego = true,
  });

  final TtkBingoEntity bingo;
  final bool conJuego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(ttkBingoRepositoryProvider);
    final contenedor = ProviderScope.containerOf(context, listen: false);
    Future<void> cambiar({bool? tablero, bool? ganadores, int? juego}) async {
      if (await ejecutarTtk(
        context,
        () => repo.guardarVista(
          bingo.codBingo!,
          verTablero: tablero,
          verGanadores: ganadores,
          nroJuegoPantalla: juego,
        ),
      )) {
        refrescarBingoEnTtk(contenedor, bingo.codBingo!);
      }
    }

    final juegos =
        conJuego
            ? [
              for (final j
                  in ref
                          .watch(ttkJuegosProvider(bingo.codBingo!))
                          .valueOrNull ??
                      const <TtkBingoJuegoEntity>[])
                if (j.estado != 'PENDIENTE') j,
            ]
            : const <TtkBingoJuegoEntity>[];
    final elegido =
        juegos.any((j) => j.nroJuego == bingo.nroJuegoPantalla)
            ? bingo.nroJuegoPantalla!
            : 0;
    return PermissionWidget(
      buttonName: conJuego ? BotonTtkBingo.marcar : BotonTtkBingo.configurar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Mostrar matriz de bolillos'),
            value: bingo.verTablero,
            onChanged: (v) => cambiar(tablero: v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Mostrar ganadores con foto'),
            value: bingo.verGanadores,
            onChanged: (v) => cambiar(ganadores: v),
          ),
          if (conJuego && juegos.isNotEmpty) ...[
            const SizedBox(height: Esp.s),
            DropdownButtonFormField<int>(
              value: elegido,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Juego en la sala',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: 0, child: Text('Juego actual')),
                for (final j in juegos)
                  DropdownMenuItem(
                    value: j.nroJuego,
                    child: Text(
                      '${j.nroJuego} · ${j.nombre}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => v == null ? null : cambiar(juego: v),
            ),
          ],
        ],
      ),
    );
  }
}

/// Premios de un juego en la configuración: texto del principal, secundarios
/// que se agregan, editan o quitan. Mientras el juego no termine.
Future<void> editarPremiosTtk(
  BuildContext context,
  TtkBingoEntity bingo,
  TtkBingoJuegoEntity juego,
) => mostrarDialogoTtk<void>(
  context,
  titulo: 'Premios del juego ${juego.nroJuego}',
  contenido: (ctx) => _PremiosConfig(bingo: bingo, juego: juego),
  acciones:
      (ctx) => [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cerrar'),
        ),
      ],
);

class _PremiosConfig extends ConsumerWidget {
  const _PremiosConfig({required this.bingo, required this.juego});

  final TtkBingoEntity bingo;
  final TtkBingoJuegoEntity juego;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cod = bingo.codBingo!;
    final repo = ref.read(ttkBingoRepositoryProvider);
    final contenedor = ProviderScope.containerOf(context, listen: false);
    final lista = [
      for (final p
          in ref.watch(ttkPremiosProvider(cod)).valueOrNull ??
              const <TtkBingoPremioEntity>[])
        if (p.codJuego == juego.codJuego) p,
    ];
    Future<void> hacer(Future<bool> Function() a) async {
      if (await a()) refrescarBingoEnTtk(contenedor, cod);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lista.isEmpty) const LinearProgressIndicator(),
        for (final p in lista)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              p.esPrincipal
                  ? Icons.emoji_events_outlined
                  : Icons.redeem_outlined,
            ),
            title: Text(p.tipoTexto),
            subtitle: Text(
              p.descripcion ?? 'Sin premio anotado',
              style: p.descripcion == null ? context.apagado() : null,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.puedeEditar)
                  IconButton(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed:
                        () => hacer(() async {
                          final t = await _pedirTexto(
                            context,
                            titulo: 'Premio ${p.tipoTexto.toLowerCase()}',
                            inicial: p.descripcion ?? '',
                          );
                          if (t == null || !context.mounted) return false;
                          return ejecutarTtk(
                            context,
                            () => repo.guardarPremio(
                              TtkBingoPremioEntity(
                                codPremio: p.codPremio,
                                codJuego: p.codJuego,
                                descripcion: t,
                              ),
                            ),
                          );
                        }),
                  ),
                if (p.puedeQuitar)
                  IconButton(
                    tooltip: 'Quitar',
                    icon: const Icon(Icons.delete_outline),
                    onPressed:
                        () => hacer(
                          () => ejecutarTtk(
                            context,
                            () => repo.eliminarPremio(p.codPremio!),
                          ),
                        ),
                  ),
              ],
            ),
          ),
        if (juego.puedeEditarPremio)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => hacer(() => agregarPremioTtk(context, juego)),
              icon: const Icon(Icons.add),
              label: const Text('Agregar secundario'),
            ),
          ),
      ],
    );
  }
}
