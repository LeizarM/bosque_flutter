import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/escenario_tipo_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/propuesta_tipo_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';

// Cambios de tipo en una propuesta (tpr_propuestaTipo). El repositorio es el de
// precios (preciosRepositoryProvider).

/// El cruce del escenario que se mira: por gramaje cambiado y familia. Sin
/// escenario elegido no hay nada que cruzar (no se pide).
final cruceEscenarioProvider =
    FutureProvider.autoDispose<List<CruceEscenarioEntity>>((ref) async {
      final nombre = ref.watch(escenarioNombreProvider);
      if (nombre.isEmpty) return const [];
      final lista = await ref
          .watch(preciosRepositoryProvider)
          .obtenerCruceEscenario(nombre);
      // Orden natural: grupo, gramaje, familia (las sin familia al final).
      return [...lista]..sort((a, b) {
        final g = compararNatural(a.grpFam, b.grpFam);
        if (g != 0) return g;
        final m = a.gramaje.compareTo(b.gramaje);
        if (m != 0) return m;
        return (a.codigoFamilia ?? 1 << 40).compareTo(
          b.codigoFamilia ?? 1 << 40,
        );
      });
    });

List<PropuestaTipoListadoEntity> _ordenados(
  List<PropuestaTipoListadoEntity> lista,
) => [...lista]..sort((a, b) {
  final p = a.idPropuesta.compareTo(b.idPropuesta);
  if (p != 0) return p;
  final g = compararNatural(a.grpFam, b.grpFam);
  return g != 0 ? g : a.gramaje.compareTo(b.gramaje);
});

/// Los cambios de tipo incluidos en una propuesta.
final cambiosTipoPropuestaProvider = FutureProvider.autoDispose
    .family<List<PropuestaTipoListadoEntity>, BigInt>((ref, idPropuesta) async {
      final lista = await ref
          .watch(preciosRepositoryProvider)
          .obtenerCambiosTipoPropuesta(idPropuesta);
      return _ordenados(lista);
    });

/// Los cambios de propuestas aprobadas que esperan que los apliquen.
final cambiosTipoPendientesProvider =
    FutureProvider.autoDispose<List<PropuestaTipoListadoEntity>>((ref) async {
      final lista =
          await ref
              .watch(preciosRepositoryProvider)
              .obtenerCambiosTipoPendientes();
      return _ordenados(lista);
    });

/// Lo que esta en vuelo, el ultimo error de negocio (se queda visible hasta
/// descartarlo) y el resultado de aplicar de cada propuesta.
@immutable
class EstadoPropuestaTipo {
  const EstadoPropuestaTipo({
    this.ocupado = false,
    this.aplicando,
    this.error,
    this.resultados = const {},
  });

  /// Hay una inclusion o un quitar en vuelo.
  final bool ocupado;

  /// La propuesta cuyos cambios se estan aplicando (puede tardar minutos).
  final BigInt? aplicando;
  final String? error;
  final Map<BigInt, ResultadoAplicarTipoEntity> resultados;

  EstadoPropuestaTipo copiar({
    bool? ocupado,
    BigInt? Function()? aplicando,
    String? Function()? error,
    Map<BigInt, ResultadoAplicarTipoEntity>? resultados,
  }) => EstadoPropuestaTipo(
    ocupado: ocupado ?? this.ocupado,
    aplicando: aplicando == null ? this.aplicando : aplicando(),
    error: error == null ? this.error : error(),
    resultados: resultados ?? this.resultados,
  );
}

/// Las escrituras. Cada metodo devuelve true si salio bien; si no, deja el
/// mensaje del servidor en [EstadoPropuestaTipo.error] y devuelve false.
class PropuestaTipoAcciones extends StateNotifier<EstadoPropuestaTipo> {
  PropuestaTipoAcciones(this._ref) : super(const EstadoPropuestaTipo());

  final Ref _ref;

  PreciosRepository get _repo => _ref.read(preciosRepositoryProvider);

  void descartarError() => state = state.copiar(error: () => null);

  Future<bool> _ejecutar(
    Future<Object?> Function() accion,
    void Function() alTerminar,
  ) async {
    if (state.ocupado) return false;
    state = state.copiar(ocupado: true, error: () => null);
    try {
      await accion();
      if (!mounted) return true;
      alTerminar();
      state = state.copiar(ocupado: false);
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copiar(ocupado: false, error: () => textoParaUsuario(e));
      }
      return false;
    }
  }

  /// Quita un cambio de la propuesta [idPropuesta].
  Future<bool> quitar({
    required BigInt idPropuesta,
    required BigInt idPropuestaTipo,
  }) => _ejecutar(() => _repo.quitarCambioTipo(idPropuestaTipo), () {
    _ref.invalidate(cambiosTipoPropuestaProvider(idPropuesta));
    _ref.invalidate(cruceEscenarioProvider);
  });

  /// Aplica (o simula) los cambios de una propuesta aprobada. Una propuesta a
  /// la vez; no bloquea el resto de la pantalla.
  Future<bool> aplicar({
    required BigInt idPropuesta,
    required bool simular,
  }) async {
    if (state.aplicando != null) return false;
    state = state.copiar(aplicando: () => idPropuesta, error: () => null);
    try {
      final r = await _repo.aplicarCambiosTipo(
        idPropuesta: idPropuesta,
        simular: simular,
      );
      if (!mounted) return true;
      if (!simular) {
        // Lo real cambio: pendientes, la propuesta y los gramajes por tipo.
        _ref.invalidate(cambiosTipoPendientesProvider);
        _ref.invalidate(cambiosTipoPropuestaProvider(idPropuesta));
        _ref.invalidate(gramajesTipoProvider);
        _ref.invalidate(escenarioGramajesProvider);
        _ref.invalidate(escenarioResultadoProvider);
        _ref.invalidate(escenarioArticulosProvider);
      }
      state = state.copiar(
        aplicando: () => null,
        resultados: {...state.resultados, idPropuesta: r},
      );
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copiar(
          aplicando: () => null,
          error: () => textoParaUsuario(e),
        );
      }
      return false;
    }
  }
}

final propuestaTipoAccionesProvider = StateNotifierProvider.autoDispose<
  PropuestaTipoAcciones,
  EstadoPropuestaTipo
>((ref) => PropuestaTipoAcciones(ref));
