import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/limpieza_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/presentation/widgets/limpieza/limpieza_comun.dart';

// ── Lista genérica: tabla (ancho) o tarjetas (móvil) ─────────────────────

class ColumnaCatalogo<T> {
  const ColumnaCatalogo(this.titulo, this.celda, {this.flex = 1, this.ancho});

  final String titulo;
  final String Function(T) celda;

  /// Con [ancho] la columna es fija; si no, reparte el resto por [flex].
  final int flex;
  final double? ancho;
}

class ListaCatalogo<T> extends StatelessWidget {
  const ListaCatalogo({
    super.key,
    required this.items,
    required this.columnas,
    required this.compacto,
    required this.vacio,
    required this.onEditar,
    required this.onEliminar,
  });

  final List<T> items;
  final List<ColumnaCatalogo<T>> columnas;
  final bool compacto;
  final String vacio;
  final void Function(T) onEditar;
  final void Function(T) onEliminar;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return VacioLimpieza(texto: vacio);
    final cs = context.cs;
    if (compacto) {
      // La primera columna es el título de la tarjeta; el resto, sus líneas.
      return Column(
        children: [
          for (final it in items)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: Esp.s),
              color: cs.surface,
              shape: contornoSuperficie(cs),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.xs, Esp.m),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            columnas.first.celda(it),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: Peso.dato,
                              color: cs.onSurface,
                            ),
                          ),
                          for (final col in columnas.skip(1))
                            if (col.celda(it).isNotEmpty)
                              Text(
                                '${col.titulo}: ${col.celda(it)}',
                                style: context.apagado(),
                              ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Acciones',
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected:
                          (v) => v == 'editar' ? onEditar(it) : onEliminar(it),
                      itemBuilder:
                          (_) => const [
                            PopupMenuItem(
                              value: 'editar',
                              child: Text('Editar'),
                            ),
                            PopupMenuItem(
                              value: 'eliminar',
                              child: Text('Eliminar'),
                            ),
                          ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    final k = escalaTexto(context);
    final estilo = context.tituloSeccion()?.copyWith(
      fontSize: 11,
      color: cs.onSurfaceVariant,
      letterSpacing: 0.4,
    );
    Widget celda(ColumnaCatalogo<T> c, Widget hijo) =>
        c.ancho == null
            ? Expanded(flex: c.flex, child: hijo)
            : SizedBox(width: c.ancho! * k, child: hijo);

    final tabla = Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: Esp.s,
            horizontal: Esp.m,
          ),
          child: Row(
            children: [
              for (final c in columnas)
                celda(c, Text(c.titulo.toUpperCase(), style: estilo)),
              const SizedBox(width: 96),
            ],
          ),
        ),
        const Divider(height: 1),
        for (final it in items)
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: Esp.m),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: cs.outlineVariant)),
            ),
            child: Row(
              children: [
                for (final c in columnas)
                  celda(
                    c,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Esp.s),
                      child: Text(
                        c.celda(it),
                        style: TextStyle(fontSize: 13, color: cs.onSurface),
                      ),
                    ),
                  ),
                SizedBox(
                  width: 96,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Editar',
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => onEditar(it),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: cs.error,
                        ),
                        onPressed: () => onEliminar(it),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    // Con menos ancho que el mínimo la tabla conserva el suyo y se desplaza.
    final fijo =
        columnas.fold<double>(0, (s, c) => s + (c.ancho ?? 0) * k) + 96 + 24;
    final minAncho =
        fijo + 140.0 * columnas.where((c) => c.ancho == null).length;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cs.surface,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth >= minAncho) return tabla;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: minAncho, child: tabla),
          );
        },
      ),
    );
  }
}

String _estadoTexto(int e) => e == 1 ? 'Activo' : 'Inactivo';

/// Barra superior de cada pestaña: botón de alta.
class _BarraAlta extends StatelessWidget {
  const _BarraAlta({required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Esp.m),
      child: Wrap(
        spacing: Esp.m,
        runSpacing: Esp.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.add, size: 18),
            label: Text(texto),
          ),
        ],
      ),
    );
  }
}

Future<void> _eliminarConfirmado(
  BuildContext context, {
  required String titulo,
  required String detalle,
  required Future<void> Function() accion,
  required VoidCallback alTerminar,
}) async {
  final si = await confirmar(
    context,
    titulo: titulo,
    detalle: detalle,
    textoConfirmar: 'Eliminar',
    destructiva: true,
  );
  if (!si || !context.mounted) return;
  final ok = await ejecutarEscritura(context, accion, exito: 'Eliminado');
  if (ok) alTerminar();
}

// ── Pestaña de predios ────────────────────────────────────────────────────

class PestanaPredios extends ConsumerWidget {
  const PestanaPredios({super.key, required this.compacto});

  final bool compacto;

  Future<void> _abrir(
    BuildContext context,
    WidgetRef ref,
    PredioEntity? p,
  ) async {
    final ok = await mostrarFormularioLimpieza<bool>(
      context,
      compacto: compacto,
      builder: (_) => _FormPredio(editar: p),
    );
    if (ok == true) ref.invalidate(prediosConfigProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final datos = ref.watch(prediosConfigProvider);
    return datos.when(
      loading: () => const EsqueletoLista(),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar: () => ref.invalidate(prediosConfigProvider),
          ),
      data:
          (lista) => ListView(
            padding: EdgeInsets.all(compacto ? Esp.m : Esp.xl),
            children: [
              _BarraAlta(
                texto: 'Nuevo predio',
                onTap: () => _abrir(context, ref, null),
              ),
              ListaCatalogo<PredioEntity>(
                items: lista,
                compacto: compacto,
                vacio: 'Todavía no hay predios.',
                columnas: [
                  ColumnaCatalogo('Predio', (p) => p.nombre, flex: 3),
                  ColumnaCatalogo('Sucursal', (p) => p.nombreSucursal, flex: 2),
                  ColumnaCatalogo(
                    'Estado',
                    (p) => _estadoTexto(p.estado),
                    ancho: 90,
                  ),
                ],
                onEditar: (p) => _abrir(context, ref, p),
                onEliminar:
                    (p) => _eliminarConfirmado(
                      context,
                      titulo: 'Eliminar predio',
                      detalle:
                          '¿Eliminar "${p.nombre}"? Si ya tiene limpiezas registradas el servidor lo rechazará.',
                      accion:
                          () => ref
                              .read(limpiezaRepoProvider)
                              .eliminarPredio(p.idPredio!),
                      alTerminar: () => ref.invalidate(prediosConfigProvider),
                    ),
              ),
            ],
          ),
    );
  }
}

class _FormPredio extends ConsumerStatefulWidget {
  const _FormPredio({this.editar});

  final PredioEntity? editar;

  @override
  ConsumerState<_FormPredio> createState() => _FormPredioState();
}

class _FormPredioState extends ConsumerState<_FormPredio> {
  late final _nombre = TextEditingController(text: widget.editar?.nombre ?? '');
  late int? _sucursal = widget.editar?.codSucursal.toInt();
  late bool _activo = widget.editar?.activo ?? true;
  bool _ocupado = false;
  bool _intento = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _intento = true);
    if (_nombre.text.trim().isEmpty || _sucursal == null) return;
    setState(() => _ocupado = true);
    final ok = await ejecutarEscritura(
      context,
      () => ref
          .read(limpiezaRepoProvider)
          .registrarPredio(
            PredioEntity(
              idPredio: widget.editar?.idPredio,
              codSucursal: BigInt.from(_sucursal!),
              nombre: _nombre.text.trim(),
              estado: _activo ? 1 : 0,
            ),
          ),
      exito: 'Predio guardado',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarcoFormulario(
      titulo: widget.editar == null ? 'Nuevo predio' : 'Editar predio',
      ocupado: _ocupado,
      onGuardar: _guardar,
      children: [
        TextField(
          controller: _nombre,
          decoration: InputDecoration(
            labelText: 'Nombre',
            border: const OutlineInputBorder(),
            errorText:
                _intento && _nombre.text.trim().isEmpty ? 'Obligatorio' : null,
          ),
        ),
        const SizedBox(height: Esp.m),
        SelectorEmpresaSucursal(
          valor: _sucursal,
          onChanged: (v) => setState(() => _sucursal = v),
        ),
        if (_intento && _sucursal == null)
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs),
            child: Text(
              'Elige una sucursal',
              style: TextStyle(color: context.cs.error, fontSize: 12),
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Activo'),
          value: _activo,
          onChanged: (v) => setState(() => _activo = v),
        ),
      ],
    );
  }
}

// ── Pestaña de elementos ──────────────────────────────────────────────────

class PestanaElementos extends ConsumerWidget {
  const PestanaElementos({super.key, required this.compacto});

  final bool compacto;

  Future<void> _abrir(
    BuildContext context,
    WidgetRef ref,
    ElementoEntity? e,
  ) async {
    final ok = await mostrarFormularioLimpieza<bool>(
      context,
      compacto: compacto,
      builder: (_) => _FormElemento(editar: e),
    );
    if (ok == true) ref.invalidate(elementosConfigProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final datos = ref.watch(elementosConfigProvider);
    return datos.when(
      loading: () => const EsqueletoLista(),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar: () => ref.invalidate(elementosConfigProvider),
          ),
      data:
          (lista) => ListView(
            padding: EdgeInsets.all(compacto ? Esp.m : Esp.xl),
            children: [
              _BarraAlta(
                texto: 'Nuevo elemento',
                onTap: () => _abrir(context, ref, null),
              ),
              ListaCatalogo<ElementoEntity>(
                items: lista,
                compacto: compacto,
                vacio: 'Todavía no hay elementos.',
                columnas: [
                  ColumnaCatalogo('Elemento', (e) => e.nombre, flex: 3),
                  ColumnaCatalogo(
                    'Estado',
                    (e) => _estadoTexto(e.estado),
                    ancho: 90,
                  ),
                ],
                onEditar: (e) => _abrir(context, ref, e),
                onEliminar:
                    (e) => _eliminarConfirmado(
                      context,
                      titulo: 'Eliminar elemento',
                      detalle:
                          '¿Eliminar "${e.nombre}"? Si ya está asignado a un predio el servidor lo rechazará.',
                      accion:
                          () => ref
                              .read(limpiezaRepoProvider)
                              .eliminarElemento(e.idElemento!),
                      alTerminar: () => ref.invalidate(elementosConfigProvider),
                    ),
              ),
            ],
          ),
    );
  }
}

class _FormElemento extends ConsumerStatefulWidget {
  const _FormElemento({this.editar});

  final ElementoEntity? editar;

  @override
  ConsumerState<_FormElemento> createState() => _FormElementoState();
}

class _FormElementoState extends ConsumerState<_FormElemento> {
  late final _nombre = TextEditingController(text: widget.editar?.nombre ?? '');
  late bool _activo = widget.editar?.activo ?? true;
  bool _ocupado = false;
  bool _intento = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _intento = true);
    if (_nombre.text.trim().isEmpty) return;
    setState(() => _ocupado = true);
    final ok = await ejecutarEscritura(
      context,
      () => ref
          .read(limpiezaRepoProvider)
          .registrarElemento(
            ElementoEntity(
              idElemento: widget.editar?.idElemento,
              nombre: _nombre.text.trim(),
              estado: _activo ? 1 : 0,
            ),
          ),
      exito: 'Elemento guardado',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarcoFormulario(
      titulo: widget.editar == null ? 'Nuevo elemento' : 'Editar elemento',
      ocupado: _ocupado,
      onGuardar: _guardar,
      children: [
        TextField(
          controller: _nombre,
          decoration: InputDecoration(
            labelText: 'Nombre (gradas, baños, oficinas...)',
            border: const OutlineInputBorder(),
            errorText:
                _intento && _nombre.text.trim().isEmpty ? 'Obligatorio' : null,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Activo'),
          value: _activo,
          onChanged: (v) => setState(() => _activo = v),
        ),
      ],
    );
  }
}

// ── Pestaña de elementos por predio ───────────────────────────────────────

class PestanaAsignacion extends ConsumerStatefulWidget {
  const PestanaAsignacion({super.key, required this.compacto});

  final bool compacto;

  @override
  ConsumerState<PestanaAsignacion> createState() => _PestanaAsignacionState();
}

class _PestanaAsignacionState extends ConsumerState<PestanaAsignacion> {
  BigInt? _predio;

  Future<void> _abrir(PredioEntity predio, PredioElementoEntity? pe) async {
    final ok = await mostrarFormularioLimpieza<bool>(
      context,
      compacto: widget.compacto,
      builder: (_) => _FormAsignacion(predio: predio, editar: pe),
    );
    if (ok == true) ref.invalidate(predioElementosProvider(predio.idPredio!));
  }

  @override
  Widget build(BuildContext context) {
    final predios = ref.watch(prediosConfigProvider);
    return predios.when(
      loading: () => const EsqueletoLista(),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar: () => ref.invalidate(prediosConfigProvider),
          ),
      data: (lista) {
        if (lista.isEmpty) {
          return const VacioLimpieza(
            texto: 'Crea un predio primero para asignarle elementos.',
          );
        }
        final actual = lista.firstWhere(
          (p) => p.idPredio == _predio,
          orElse: () => lista.first,
        );
        return widget.compacto ? _movil(lista, actual) : _ancho(lista, actual);
      },
    );
  }

  Widget _contenido(PredioEntity actual) {
    final id = actual.idPredio!;
    final datos = ref.watch(predioElementosProvider(id));
    return datos.when(
      loading:
          () => const Padding(
            padding: EdgeInsets.all(Esp.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
      error:
          (e, _) => MensajeError(
            error: e,
            compacto: true,
            onReintentar: () => ref.invalidate(predioElementosProvider(id)),
          ),
      data:
          (items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BarraAlta(
                texto: 'Asignar elemento',
                onTap: () => _abrir(actual, null),
              ),
              ListaCatalogo<PredioElementoEntity>(
                items: items,
                compacto: widget.compacto,
                vacio: 'Este predio no tiene elementos asignados.',
                columnas: [
                  ColumnaCatalogo('Elemento', (e) => e.nombreElemento, flex: 3),
                  ColumnaCatalogo(
                    'Desde',
                    (e) => fechaCorta(e.fechaInicio),
                    ancho: 100,
                  ),
                  ColumnaCatalogo(
                    'Hasta',
                    (e) => e.fechaFin == null ? '' : fechaCorta(e.fechaFin),
                    ancho: 100,
                  ),
                  ColumnaCatalogo(
                    'Estado',
                    (e) => _estadoTexto(e.estado),
                    ancho: 90,
                  ),
                ],
                onEditar: (e) => _abrir(actual, e),
                onEliminar:
                    (e) => _eliminarConfirmado(
                      context,
                      titulo: 'Quitar elemento',
                      detalle:
                          '¿Quitar "${e.nombreElemento}" de "${actual.nombre}"?',
                      accion:
                          () => ref
                              .read(limpiezaRepoProvider)
                              .eliminarPredioElemento(e.idPredioElemento!),
                      alTerminar:
                          () => ref.invalidate(predioElementosProvider(id)),
                    ),
              ),
            ],
          ),
    );
  }

  Widget _movil(List<PredioEntity> lista, PredioEntity actual) {
    return ListView(
      padding: const EdgeInsets.all(Esp.m),
      children: [
        DropdownButtonFormField<BigInt>(
          isExpanded: true,
          value: actual.idPredio,
          decoration: const InputDecoration(
            labelText: 'Predio',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final p in lista)
              DropdownMenuItem(
                value: p.idPredio,
                child: Text(p.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => _predio = v),
        ),
        const SizedBox(height: Esp.m),
        _contenido(actual),
      ],
    );
  }

  Widget _ancho(List<PredioEntity> lista, PredioEntity actual) {
    final cs = context.cs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 240,
          child: ListView(
            padding: const EdgeInsets.all(Esp.m),
            children: [
              for (final p in lista)
                Padding(
                  padding: const EdgeInsets.only(bottom: Esp.xs),
                  child: ListTile(
                    dense: true,
                    selected: p.idPredio == actual.idPredio,
                    selectedTileColor: cs.secondaryContainer,
                    selectedColor: cs.onSecondaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Esquina.chica),
                    ),
                    title: Text(p.nombre),
                    subtitle:
                        p.nombreSucursal.isEmpty
                            ? null
                            : Text(p.nombreSucursal),
                    onTap: () => setState(() => _predio = p.idPredio),
                  ),
                ),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: cs.outlineVariant),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Esp.xl),
            children: [_contenido(actual)],
          ),
        ),
      ],
    );
  }
}

class _FormAsignacion extends ConsumerStatefulWidget {
  const _FormAsignacion({required this.predio, this.editar});

  final PredioEntity predio;
  final PredioElementoEntity? editar;

  @override
  ConsumerState<_FormAsignacion> createState() => _FormAsignacionState();
}

class _FormAsignacionState extends ConsumerState<_FormAsignacion> {
  late BigInt? _elemento = widget.editar?.idElemento;
  late String? _inicio = widget.editar?.fechaInicio ?? fechaIso(DateTime.now());
  late String? _fin = widget.editar?.fechaFin;
  late bool _activo = widget.editar?.activo ?? true;
  bool _ocupado = false;
  bool _intento = false;

  String? get _errorFechas =>
      (_inicio != null && _fin != null && _fin!.compareTo(_inicio!) < 0)
          ? 'La fecha fin no puede ser anterior al inicio'
          : null;

  Future<void> _guardar() async {
    setState(() => _intento = true);
    if (_elemento == null || _inicio == null || _errorFechas != null) return;
    setState(() => _ocupado = true);
    final ok = await ejecutarEscritura(
      context,
      () => ref
          .read(limpiezaRepoProvider)
          .registrarPredioElemento(
            PredioElementoEntity(
              idPredioElemento: widget.editar?.idPredioElemento,
              idPredio: widget.predio.idPredio!,
              idElemento: _elemento!,
              fechaInicio: _inicio!,
              fechaFin: _fin,
              estado: _activo ? 1 : 0,
            ),
          ),
      exito: 'Asignación guardada',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final elementos =
        ref.watch(elementosConfigProvider).valueOrNull ?? const [];
    final visibles =
        elementos.where((e) => e.activo || e.idElemento == _elemento).toList();
    final existe = visibles.any((e) => e.idElemento == _elemento);
    return MarcoFormulario(
      titulo: widget.editar == null ? 'Asignar elemento' : 'Editar asignación',
      ocupado: _ocupado,
      onGuardar: _guardar,
      children: [
        Text(widget.predio.nombre, style: context.apagado()),
        const SizedBox(height: Esp.m),
        DropdownButtonFormField<BigInt>(
          isExpanded: true,
          value: existe ? _elemento : null,
          decoration: InputDecoration(
            labelText: 'Elemento',
            border: const OutlineInputBorder(),
            errorText:
                _intento && _elemento == null ? 'Elige un elemento' : null,
          ),
          items: [
            for (final e in visibles)
              DropdownMenuItem(
                value: e.idElemento,
                child: Text(e.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => _elemento = v),
        ),
        const SizedBox(height: Esp.m),
        _CampoFecha(
          etiqueta: 'Vigente desde',
          valor: _inicio,
          onChanged: (v) => setState(() => _inicio = v),
        ),
        const SizedBox(height: Esp.m),
        _CampoFecha(
          etiqueta: 'Vigente hasta (opcional)',
          valor: _fin,
          opcional: true,
          error: _errorFechas,
          onChanged: (v) => setState(() => _fin = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Activo'),
          value: _activo,
          onChanged: (v) => setState(() => _activo = v),
        ),
      ],
    );
  }
}

class _CampoFecha extends StatelessWidget {
  const _CampoFecha({
    required this.etiqueta,
    required this.valor,
    required this.onChanged,
    this.opcional = false,
    this.error,
  });

  final String etiqueta;
  final String? valor;
  final ValueChanged<String?> onChanged;
  final bool opcional;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Esquina.chica),
      onTap: () async {
        final inicial = DateTime.tryParse(valor ?? '') ?? DateTime.now();
        final d = await showDatePicker(
          context: context,
          initialDate: inicial,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (d != null) onChanged(fechaIso(d));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          border: const OutlineInputBorder(),
          errorText: error,
          suffixIcon:
              opcional && valor != null
                  ? IconButton(
                    tooltip: 'Quitar fecha',
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => onChanged(null),
                  )
                  : const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(valor == null ? 'Sin fecha' : fechaCorta(valor)),
      ),
    );
  }
}
