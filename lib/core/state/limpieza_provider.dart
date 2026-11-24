import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/data/repositories/limpieza_impl.dart';
import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';
import 'package:bosque_flutter/domain/repositories/limpieza_repository.dart';

/// Repositorio del módulo. Lazy: las pruebas lo cambian con `overrideWithValue`.
final limpiezaRepoProvider = Provider<LimpiezaRepository>(
  (ref) => LimpiezaImpl(),
);

// ── Marcar la limpieza del día ─────────────────────────────────────────────

final misPrediosProvider = FutureProvider.autoDispose<List<PredioEntity>>(
  (ref) => ref.watch(limpiezaRepoProvider).misPredios(),
);

/// Los elementos de un predio con su marca, más lo que está en vuelo.
@immutable
class MarcacionEstado {
  const MarcacionEstado({
    this.items = const [],
    this.cargando = true,
    this.errorCarga,
    this.errorMarca,
    this.ocupados = const {},
  });

  final List<DetLimpiezaEntity> items;
  final bool cargando;
  final Object? errorCarga;

  /// Texto del servidor de la última marca rechazada (feriado, sin tarea...).
  final String? errorMarca;
  final Set<BigInt> ocupados;

  int get total => items.length;
  int get limpiados => items.where((i) => i.limpiado).length;

  MarcacionEstado copiar({
    List<DetLimpiezaEntity>? items,
    bool? cargando,
    Object? errorCarga,
    String? errorMarca,
    bool borrarErrorMarca = false,
    Set<BigInt>? ocupados,
  }) => MarcacionEstado(
    items: items ?? this.items,
    cargando: cargando ?? this.cargando,
    errorCarga: errorCarga,
    errorMarca: borrarErrorMarca ? null : (errorMarca ?? this.errorMarca),
    ocupados: ocupados ?? this.ocupados,
  );
}

/// Sin actualización optimista: el interruptor muestra lo que el servidor
/// aceptó, así un rechazo (feriado, sin tarea) no deja una marca falsa.
class MarcacionNotifier extends StateNotifier<MarcacionEstado> {
  MarcacionNotifier(this._repo, this._idPredio)
    : super(const MarcacionEstado()) {
    cargar();
  }

  final LimpiezaRepository _repo;
  final BigInt _idPredio;

  Future<void> cargar() async {
    state = state.copiar(cargando: true);
    try {
      final items = await _repo.obtenerMarcacion(_idPredio);
      if (mounted) state = state.copiar(items: items, cargando: false);
    } catch (e) {
      if (mounted) state = state.copiar(cargando: false, errorCarga: e);
    }
  }

  /// Devuelve true si el servidor aceptó la marca.
  Future<bool> marcar(
    DetLimpiezaEntity item,
    bool limpiado, {
    String? obs,
  }) async {
    if (state.ocupados.contains(item.idElemento)) return false;
    state = state.copiar(
      ocupados: {...state.ocupados, item.idElemento},
      borrarErrorMarca: true,
    );
    try {
      await _repo.marcarElemento(
        idPredio: _idPredio,
        idElemento: item.idElemento,
        limpiado: limpiado,
        obs: obs ?? item.obs,
      );
      final items = await _repo.obtenerMarcacion(_idPredio);
      if (mounted) {
        state = state.copiar(
          items: items,
          ocupados: {...state.ocupados}..remove(item.idElemento),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copiar(
          errorMarca: textoParaUsuario(e),
          ocupados: {...state.ocupados}..remove(item.idElemento),
        );
      }
      return false;
    }
  }
}

final marcacionProvider = StateNotifierProvider.autoDispose
    .family<MarcacionNotifier, MarcacionEstado, BigInt>(
      (ref, idPredio) =>
          MarcacionNotifier(ref.watch(limpiezaRepoProvider), idPredio),
    );

// ── Revisión mensual ───────────────────────────────────────────────────────

typedef FiltroRevision = ({int anio, int mes, int? codSucursal});

final resumenRevisionProvider = FutureProvider.autoDispose
    .family<List<RevisionMensualEntity>, FiltroRevision>(
      (ref, f) => ref
          .watch(limpiezaRepoProvider)
          .resumenRevision(
            anio: f.anio,
            mes: f.mes,
            codSucursal:
                f.codSucursal == null ? null : BigInt.from(f.codSucursal!),
          ),
    );

typedef PredioMes = ({BigInt idPredio, int anio, int mes});

/// Las limpiezas de un predio en el mes (de la fecha 1 al último día).
final limpiezasPredioMesProvider = FutureProvider.autoDispose
    .family<List<LimpiezaEntity>, PredioMes>((ref, k) {
      String dos(int n) => n.toString().padLeft(2, '0');
      final ultimo = DateTime(k.anio, k.mes + 1, 0).day;
      return ref
          .watch(limpiezaRepoProvider)
          .obtenerLimpiezas(
            idPredio: k.idPredio,
            fechaDesde: '${k.anio}-${dos(k.mes)}-01',
            fechaHasta: '${k.anio}-${dos(k.mes)}-${dos(ultimo)}',
          );
    });

final detalleLimpiezaProvider = FutureProvider.autoDispose
    .family<List<DetLimpiezaEntity>, BigInt>(
      (ref, idLimpieza) =>
          ref.watch(limpiezaRepoProvider).obtenerDetalleLimpieza(idLimpieza),
    );

// ── Configuración ──────────────────────────────────────────────────────────

final prediosConfigProvider = FutureProvider.autoDispose<List<PredioEntity>>(
  (ref) => ref.watch(limpiezaRepoProvider).obtenerPredios(),
);

final elementosConfigProvider =
    FutureProvider.autoDispose<List<ElementoEntity>>(
      (ref) => ref.watch(limpiezaRepoProvider).obtenerElementos(),
    );

final predioElementosProvider = FutureProvider.autoDispose
    .family<List<PredioElementoEntity>, BigInt>(
      (ref, idPredio) => ref
          .watch(limpiezaRepoProvider)
          .obtenerPredioElementos(idPredio: idPredio),
    );
