import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/responsables_prestamo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';

/// Ancho del cajón desde el que la lista pasa de tarjetas a filas con columnas.
const double _anchoTabla = 720;

/// `tpre_Solicitud/Responsables`: quién aprueba solicitudes y quién entrega y
/// recibe los coches. Son permisos independientes; el SP exige que quien edite
/// sea aprobador y que siempre quede al menos uno.
class ResponsablesPrestamoScreen extends ConsumerWidget {
  const ResponsablesPrestamoScreen({super.key});

  Future<void> _guardar(
    BuildContext context,
    WidgetRef ref,
    ResponsablePrestamoEntity r,
  ) async {
    try {
      await ref.read(prestamoVehiculosProvider).registrarResponsable(r);
      ref
        ..invalidate(responsablesPrestamoProvider)
        // Si el cambio fue sobre uno mismo, los botones deben reflejarlo.
        ..invalidate(permisosPrestamoProvider);
      if (context.mounted) mostrarAviso(context, 'Responsable guardado');
    } catch (e) {
      if (context.mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    }
  }

  Future<void> _agregar(BuildContext context, WidgetRef ref) async {
    final nuevo = await showDialog<ResponsablePrestamoEntity>(
      context: context,
      builder: (_) => const _DialogoAgregar(),
    );
    if (nuevo != null && context.mounted) await _guardar(context, ref, nuevo);
  }

  Future<void> _editar(
    BuildContext context,
    WidgetRef ref,
    ResponsablePrestamoEntity r,
  ) async {
    final cambio = await showDialog<ResponsablePrestamoEntity>(
      context: context,
      builder: (_) => _DialogoPermisos(responsable: r),
    );
    if (cambio != null && context.mounted) await _guardar(context, ref, cambio);
  }

  Future<void> _quitar(
    BuildContext context,
    WidgetRef ref,
    ResponsablePrestamoEntity r,
  ) async {
    final si = await confirmar(
      context,
      titulo: 'Quitar responsable',
      detalle:
          '${r.nombreCompleto} dejará de aprobar y de entregar o recibir '
          'coches. Si vuelve a hacer falta, se agrega de nuevo.',
      textoConfirmar: 'Quitar',
      destructiva: true,
    );
    if (!si || !context.mounted) return;
    try {
      await ref.read(prestamoVehiculosProvider).eliminarResponsable(r.idResp);
      ref
        ..invalidate(responsablesPrestamoProvider)
        ..invalidate(permisosPrestamoProvider);
      if (context.mounted) mostrarAviso(context, 'Responsable quitado');
    } catch (e) {
      if (context.mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(responsablesPrestamoProvider);
    final permisos = ref.watch(permisosPrestamoProvider);
    // Mientras no se sabe, se asume que no puede: el SP igual lo valida.
    final puedeEditar = permisos.valueOrNull?.puedeAprobar ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Responsables del préstamo de vehículos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(responsablesPrestamoProvider),
          ),
        ],
      ),
      floatingActionButton:
          puedeEditar
              ? FloatingActionButton.extended(
                onPressed: () => _agregar(context, ref),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Agregar responsable'),
              )
              : null,
      body: LayoutBuilder(
        builder: (context, caja) {
          final ancho = caja.maxWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Esp.l, Esp.s, Esp.l, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NotaDelDato(
                      texto:
                          'Aprobar solicitudes y entregar o recibir coches son '
                          'permisos distintos: quien aprueba no es '
                          'necesariamente quien entrega. Los administradores '
                          'pueden hacer todo sin estar en esta lista. Siempre '
                          'debe quedar al menos un aprobador.',
                    ),
                    if (permisos.hasValue && !puedeEditar)
                      const NotaDelDato(
                        tono: TonoNota.aviso,
                        texto:
                            'Solo un aprobador o un administrador puede agregar, '
                            'cambiar o quitar responsables. Aquí puedes ver la '
                            'lista.',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Esp.s),
              if (lista.isLoading && lista.hasValue) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: lista.when(
                  loading: () => const EsqueletoLista(altoFila: 64),
                  error:
                      (e, _) => MensajeError(
                        error: e,
                        onReintentar:
                            () => ref.invalidate(responsablesPrestamoProvider),
                      ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const MensajeVacio(
                        icono: Icons.groups_outlined,
                        titulo: 'No hay responsables',
                        detalle:
                            'Nadie puede aprobar solicitudes ni entregar '
                            'coches. Agrega al menos un aprobador.',
                      );
                    }
                    return ancho >= _anchoTabla
                        ? _Tabla(
                          items: items,
                          puedeEditar: puedeEditar,
                          onEditar: (r) => _editar(context, ref, r),
                          onQuitar: (r) => _quitar(context, ref, r),
                        )
                        : _Tarjetas(
                          items: items,
                          puedeEditar: puedeEditar,
                          onEditar: (r) => _editar(context, ref, r),
                          onQuitar: (r) => _quitar(context, ref, r),
                        );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Las dos etiquetas de permisos de una persona.
class _Permisos extends StatelessWidget {
  const _Permisos(this.r);

  final ResponsablePrestamoEntity r;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Esp.xs + 2,
    runSpacing: Esp.xs,
    children: [
      if (r.puedeAprobar)
        const Etiqueta(texto: 'Aprueba', tono: TonoEtiqueta.exito),
      if (r.puedeEntregar)
        const Etiqueta(texto: 'Entrega y recibe', tono: TonoEtiqueta.aviso),
    ],
  );
}

/// Escritorio y tablet ancha: una fila por persona con sus columnas.
class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.items,
    required this.puedeEditar,
    required this.onEditar,
    required this.onQuitar,
  });

  final List<ResponsablePrestamoEntity> items;
  final bool puedeEditar;
  final ValueChanged<ResponsablePrestamoEntity> onEditar;
  final ValueChanged<ResponsablePrestamoEntity> onQuitar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Card(
      margin: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, Esp.l),
      elevation: 0,
      shape: contornoSuperficie(cs),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: cs.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(
              horizontal: Esp.l,
              vertical: Esp.m,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text('Empleado', style: context.tituloSeccion()),
                ),
                Expanded(
                  flex: 4,
                  child: Text('Permisos', style: context.tituloSeccion()),
                ),
                if (puedeEditar) const SizedBox(width: 96),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final r = items[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Esp.l,
                    vertical: Esp.s,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          r.nombreCompleto,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(flex: 4, child: _Permisos(r)),
                      if (puedeEditar)
                        SizedBox(
                          width: 96,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: 'Cambiar permisos',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => onEditar(r),
                              ),
                              IconButton(
                                tooltip: 'Quitar',
                                icon: Icon(
                                  Icons.person_remove_outlined,
                                  color: cs.error,
                                ),
                                onPressed: () => onQuitar(r),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Móvil: una tarjeta por persona, con las acciones en el menú ⋮.
class _Tarjetas extends StatelessWidget {
  const _Tarjetas({
    required this.items,
    required this.puedeEditar,
    required this.onEditar,
    required this.onQuitar,
  });

  final List<ResponsablePrestamoEntity> items;
  final bool puedeEditar;
  final ValueChanged<ResponsablePrestamoEntity> onEditar;
  final ValueChanged<ResponsablePrestamoEntity> onQuitar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return ListView.separated(
      // Deja sitio al botón flotante para que no tape la última tarjeta.
      padding: const EdgeInsets.fromLTRB(Esp.l, 0, Esp.l, 88),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: Esp.s),
      itemBuilder: (_, i) {
        final r = items[i];
        return Card(
          margin: EdgeInsets.zero,
          elevation: 0,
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
                        r.nombreCompleto,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: Esp.s),
                      _Permisos(r),
                    ],
                  ),
                ),
                if (puedeEditar)
                  PopupMenuButton<String>(
                    tooltip: 'Acciones',
                    onSelected: (v) => v == 'e' ? onEditar(r) : onQuitar(r),
                    itemBuilder:
                        (_) => const [
                          PopupMenuItem(
                            value: 'e',
                            child: Text('Cambiar permisos'),
                          ),
                          PopupMenuItem(value: 'q', child: Text('Quitar')),
                        ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Los dos permisos con su explicación, sin repetirla en cada diálogo.
class _SelectorPermisos extends StatelessWidget {
  const _SelectorPermisos({
    required this.aprobar,
    required this.entregar,
    required this.onAprobar,
    required this.onEntregar,
  });

  final bool aprobar;
  final bool entregar;
  final ValueChanged<bool> onAprobar;
  final ValueChanged<bool> onEntregar;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Aprueba solicitudes'),
        subtitle: const Text('Aprueba o rechaza las solicitudes de coche.'),
        value: aprobar,
        onChanged: onAprobar,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Entrega y recibe coches'),
        subtitle: const Text(
          'Entrega el coche aprobado y verifica su estado al devolverlo.',
        ),
        value: entregar,
        onChanged: onEntregar,
      ),
    ],
  );
}

/// Cambia los permisos de alguien que ya es responsable.
class _DialogoPermisos extends StatefulWidget {
  const _DialogoPermisos({required this.responsable});

  final ResponsablePrestamoEntity responsable;

  @override
  State<_DialogoPermisos> createState() => _DialogoPermisosState();
}

class _DialogoPermisosState extends State<_DialogoPermisos> {
  late bool _aprobar = widget.responsable.puedeAprobar;
  late bool _entregar = widget.responsable.puedeEntregar;

  @override
  Widget build(BuildContext context) {
    final r = widget.responsable;
    final valido = _aprobar || _entregar;
    return AlertDialog(
      title: Text(r.nombreCompleto),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SelectorPermisos(
                aprobar: _aprobar,
                entregar: _entregar,
                onAprobar: (v) => setState(() => _aprobar = v),
                onEntregar: (v) => setState(() => _entregar = v),
              ),
              if (!valido)
                const NotaDelDato(
                  tono: TonoNota.error,
                  texto: 'Marca al menos un permiso, o quita al responsable.',
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed:
              valido
                  ? () => Navigator.pop(
                    context,
                    ResponsablePrestamoEntity(
                      idResp: r.idResp,
                      codEmpleado: r.codEmpleado,
                      nombreCompleto: r.nombreCompleto,
                      puedeAprobar: _aprobar,
                      puedeEntregar: _entregar,
                    ),
                  )
                  : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Busca un empleado activo por nombre (mínimo 3 letras) y le asigna permisos.
class _DialogoAgregar extends ConsumerStatefulWidget {
  const _DialogoAgregar();

  @override
  ConsumerState<_DialogoAgregar> createState() => _DialogoAgregarState();
}

class _DialogoAgregarState extends ConsumerState<_DialogoAgregar> {
  final _texto = TextEditingController();
  Timer? _espera;
  List<ResponsablePrestamoEntity> _candidatos = [];
  ResponsablePrestamoEntity? _elegido;
  Object? _error;
  bool _buscando = false;
  bool _aprobar = false;
  bool _entregar = true;

  @override
  void dispose() {
    _espera?.cancel();
    _texto.dispose();
    super.dispose();
  }

  /// Espera a que se deje de escribir para no pedir una lista por cada letra.
  void _alEscribir(String valor) {
    _espera?.cancel();
    setState(() {
      _elegido = null;
      _error = null;
    });
    if (valor.trim().length < 3) {
      setState(() => _candidatos = []);
      return;
    }
    _espera = Timer(const Duration(milliseconds: 350), () => _buscar(valor));
  }

  Future<void> _buscar(String valor) async {
    setState(() => _buscando = true);
    try {
      final lista = await ref
          .read(prestamoVehiculosProvider)
          .lstCandidatos(valor.trim());
      // Una respuesta vieja no pisa lo que se escribió después.
      if (!mounted || _texto.text.trim() != valor.trim()) return;
      setState(() {
        _candidatos = lista;
        _buscando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _buscando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final valido = _elegido != null && (_aprobar || _entregar);
    return AlertDialog(
      title: const Text('Agregar responsable'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _texto,
                autofocus: true,
                onChanged: _alEscribir,
                decoration: const InputDecoration(
                  labelText: 'Buscar empleado por nombre',
                  helperText: 'Escribe al menos 3 letras.',
                  prefixIcon: Icon(Icons.search, size: 18),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: Esp.s),
              if (_buscando) const LinearProgressIndicator(minHeight: 2),
              if (_error != null)
                MensajeError(error: _error, compacto: true)
              else if (_elegido != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(_elegido!.nombreCompleto),
                  trailing: TextButton(
                    onPressed: () => setState(() => _elegido = null),
                    child: const Text('Cambiar'),
                  ),
                )
              else if (_candidatos.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in _candidatos)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(c.nombreCompleto),
                          onTap: () => setState(() => _elegido = c),
                        ),
                    ],
                  ),
                )
              else if (!_buscando && _texto.text.trim().length >= 3)
                const NotaDelDato(
                  texto:
                      'No hay empleados activos con ese nombre que no sean '
                      'ya responsables.',
                ),
              const SizedBox(height: Esp.s),
              _SelectorPermisos(
                aprobar: _aprobar,
                entregar: _entregar,
                onAprobar: (v) => setState(() => _aprobar = v),
                onEntregar: (v) => setState(() => _entregar = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed:
              valido
                  ? () => Navigator.pop(
                    context,
                    ResponsablePrestamoEntity(
                      idResp: 0,
                      codEmpleado: _elegido!.codEmpleado,
                      nombreCompleto: _elegido!.nombreCompleto,
                      puedeAprobar: _aprobar,
                      puedeEntregar: _entregar,
                    ),
                  )
                  : null,
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
