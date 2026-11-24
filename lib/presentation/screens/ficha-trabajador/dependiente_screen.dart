import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/domain/entities/dependiente_entity.dart';
import 'package:bosque_flutter/domain/repositories/ficha_trabajador_repository.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/dependiente_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/garante_referencia_seccion.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qué se lista en la pantalla.
enum _Vista {
  dependientes('Referencias Personales', 'Personales', Icons.family_restroom),
  garantes('Garantes', 'Garantes', Icons.verified_user_outlined),
  referencias('Referencias Laborales', 'Laborales', Icons.work_outline);

  const _Vista(this.titulo, this.corto, this.icono);
  final String titulo;

  /// Etiqueta del selector en pantallas angostas.
  final String corto;
  final IconData icono;
}

/// Ancho máximo del contenido en pantallas grandes.
const double _anchoMaximo = 1000;

/// Dependientes (referencias personales), garantes y referencias laborales de
/// un empleado. Un solo layout para web y móvil.
class DependienteScreen extends ConsumerStatefulWidget {
  final int codEmpleado;
  const DependienteScreen({super.key, required this.codEmpleado});

  @override
  ConsumerState<DependienteScreen> createState() => _DependienteScreenState();
}

class _DependienteScreenState extends ConsumerState<DependienteScreen> {
  _Vista _vista = _Vista.dependientes;

  int get _cod => widget.codEmpleado;

  @override
  void initState() {
    super.initState();
    // Al entrar se descarta lo que haya quedado en caché.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _invalidar();
    });
  }

  void _invalidar() {
    ref.invalidate(dependientesProvider(_cod));
    ref.invalidate(obtenerGaranteReferenciaProvider(_cod));
    ref.invalidate(empleadosDependientesProvider);
    ref.invalidate(telefonoProvider);
    ref.invalidate(parentescosProvider);
    ref.invalidate(fichaCompletitudProvider(_cod));
  }

  /// Recarga y espera a que lleguen los dependientes (sin esperas fijas).
  Future<void> _refrescar() async {
    _invalidar();
    try {
      await ref.read(dependientesProvider(_cod).future);
    } catch (_) {
      // El error lo muestra la lista.
    }
  }

  @override
  Widget build(BuildContext context) {
    final editar =
        ref.watch(puedeEditarFichaProvider(_cod)).valueOrNull ?? false;
    final nombre =
        ref.watch(empleadoProvider(_cod)).valueOrNull?.persona.datoPersona ??
        '';

    return Scaffold(
      backgroundColor: FichaPaleta.fondoPagina(context),
      appBar: AppBar(
        title: const Text('Referencias'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refrescar',
            onPressed: _refrescar,
          ),
          // Los reportes globales de dependientes están en la lista de
          // empleados (ReportesDependientesMenu).
        ],
      ),
      body: Column(
        children: [
          _cabecera(nombre, editar),
          Expanded(
            child:
                _vista == _Vista.dependientes
                    ? _dependientes(editar)
                    : SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: _centrado(
                        GaranteReferenciaSeccion(
                          codEmpleado: _cod,
                          habilitarEdicion: editar,
                          filtroTipo: _vista == _Vista.garantes ? 'gar' : 'ref',
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _centrado(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _anchoMaximo),
      child: child,
    ),
  );

  /// De quién son las referencias, el selector de vista y "Agregar".
  Widget _cabecera(String nombre, bool editar) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final ancho = MediaQuery.sizeOf(context).width >= 600;
    final agregar = editar && _vista == _Vista.dependientes;
    void onAgregar() =>
        abrirFormularioDependiente(context, ref, codEmpleado: _cod);

    final selector = SegmentedButton<_Vista>(
      segments: [
        for (final v in _Vista.values)
          ButtonSegment(
            value: v,
            icon: ancho ? Icon(v.icono, size: 18) : null,
            label: Text(
              ancho ? v.titulo : v.corto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            tooltip: v.titulo,
          ),
      ],
      selected: {_vista},
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.comfortable,
        selectedBackgroundColor: cs.primary,
        selectedForegroundColor: cs.onPrimary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      onSelectionChanged: (s) => setState(() => _vista = s.first),
    );

    return Material(
      color: FichaPaleta.fondoTarjeta(context),
      shape: Border(bottom: BorderSide(color: cs.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: _centrado(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _vista.titulo,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (nombre.isNotEmpty)
                          Text(
                            nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (agregar) ...[
                    const SizedBox(width: 12),
                    FichaBotonAccion(
                      icono: Icons.add,
                      texto: 'Agregar',
                      onPressed: onAgregar,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              ancho
                  ? Align(alignment: Alignment.centerLeft, child: selector)
                  : selector,
              // Revisión periódica (REFERENCIAS_DESACTUALIZADAS): solo en la
              // ficha propia y mientras el servidor la mande.
              FichaAvisoAlDia(
                codEmpleado: _cod,
                codigo: 'REFERENCIAS_DESACTUALIZADAS',
                tipo: kConfirmarReferencias,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dependientes(bool editar) {
    final ancho = MediaQuery.sizeOf(context).width >= 900;
    return ref
        .watch(dependientesProvider(_cod))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => MensajeError(error: e, onReintentar: _refrescar),
          data:
              (List<DependienteEntity> lista) => RefreshIndicator(
                onRefresh: _refrescar,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: lista.isEmpty ? 1 : lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (lista.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: FichaVacio(
                          texto: 'El empleado no tiene referencias personales',
                          icono: Icons.family_restroom,
                        ),
                      );
                    }
                    final dep = lista[i];
                    return _centrado(
                      DependienteCard(
                        key: ValueKey(dep.codDependiente),
                        dependiente: dep,
                        codEmpleado: _cod,
                        habilitarEdicion: editar,
                        // En pantallas anchas el primero arranca desplegado.
                        expandido: ancho && i == 0,
                      ),
                    );
                  },
                ),
              ),
        );
  }
}
