import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/data/repositories/ban_bancarizacion_impl.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';
import 'package:bosque_flutter/domain/repositories/ban_bancarizacion_repository.dart';

/// Repositorio de bancarización. Las pruebas lo cambian con `overrideWithValue`.
final banBancarizacionRepositoryProvider = Provider<BanBancarizacionRepository>(
  (ref) => BanBancarizacionImpl(),
);

/// Lo que muestra la pantalla: la consulta vigente y, por reporte, sus filas
/// con las correcciones hechas en pantalla. Un reporte que no está en
/// [reportes] todavía no se pidió: se carga al abrir su pestaña.
class BanEstado {
  const BanEstado({
    this.consulta,
    this.reportes = const {},
    this.generacion = 0,
    this.revisiones = const {},
  });

  final BanConsulta? consulta;
  final Map<BanReporte, AsyncValue<List<BanFilaEntity>>> reportes;

  /// Sube con cada consulta, aunque se repita la misma base y el mismo mes.
  final int generacion;

  /// Por reporte, sube cuando sus filas se reemplazan enteras (llegan,
  /// se recargan o se descartan las correcciones), no al corregir una celda:
  /// la tabla se rearma solo entonces y mientras tanto conserva su filtro, su
  /// orden y su desplazamiento.
  final Map<BanReporte, int> revisiones;

  AsyncValue<List<BanFilaEntity>>? de(BanReporte r) => reportes[r];

  /// Identidad de la tabla de [r]: cambia cuando hay que rearmarla.
  (int, BanReporte, int) claveTabla(BanReporte r) => (
    generacion,
    r,
    revisiones[r] ?? 0,
  );

  /// Filas de [r] con al menos una celda corregida.
  int corregidas(BanReporte r) =>
      reportes[r]?.valueOrNull?.where((f) => f.tieneEdiciones).length ?? 0;

  int get totalCorregidas =>
      BanReporte.values.fold(0, (suma, r) => suma + corregidas(r));

  BanEstado _con(
    BanReporte r,
    AsyncValue<List<BanFilaEntity>> valor, {
    bool rearmar = false,
  }) => BanEstado(
    consulta: consulta,
    reportes: {...reportes, r: valor},
    generacion: generacion,
    revisiones:
        rearmar ? {...revisiones, r: (revisiones[r] ?? 0) + 1} : revisiones,
  );
}

/// Estado de la pantalla de bancarización. Se descarta al salir de ella: las
/// correcciones no se guardan en ningún lado, solo viajan en el Excel.
final banBancarizacionProvider =
    NotifierProvider.autoDispose<BanBancarizacionNotifier, BanEstado>(
      BanBancarizacionNotifier.new,
    );

class BanBancarizacionNotifier extends AutoDisposeNotifier<BanEstado> {
  /// Pedidos en vuelo de la consulta vigente: dos toques no piden dos veces.
  final Map<BanReporte, Future<void>> _enCurso = {};

  /// Sube con cada consulta; la respuesta de una consulta vieja se descarta.
  int _generacion = 0;
  bool _vivo = true;

  @override
  BanEstado build() {
    ref.onDispose(() => _vivo = false);
    return const BanEstado();
  }

  /// Nueva consulta: olvida lo anterior (correcciones incluidas) y carga
  /// [visible], el reporte de la pestaña abierta. Los otros se piden al
  /// abrir su pestaña o al exportar.
  void consultar(BanConsulta consulta, BanReporte visible) {
    _generacion++;
    _enCurso.clear();
    state = BanEstado(consulta: consulta, generacion: _generacion);
    ver(visible);
  }

  /// Carga [r] si todavía no se pidió. No falla: el error queda en el estado.
  void ver(BanReporte r) {
    if (state.consulta == null || state.reportes.containsKey(r)) return;
    _cargar(r);
  }

  /// Vuelve a pedir [r] al servidor; sus correcciones se pierden.
  void recargar(BanReporte r) {
    if (state.consulta == null) return;
    _enCurso.remove(r);
    _cargar(r);
  }

  Future<void> _cargar(BanReporte r) {
    final enCurso = _enCurso[r];
    if (enCurso != null) return enCurso;
    final consulta = state.consulta!;
    final generacion = _generacion;
    bool vigente() => _vivo && generacion == _generacion;

    Future<void> pedir() async {
      state = state._con(r, const AsyncLoading());
      try {
        final filas = await ref
            .read(banBancarizacionRepositoryProvider)
            .listar(r, consulta);
        if (vigente()) state = state._con(r, AsyncData(filas), rearmar: true);
      } catch (e, st) {
        if (vigente()) state = state._con(r, AsyncError(e, st));
      } finally {
        if (vigente()) _enCurso.remove(r);
      }
    }

    return _enCurso[r] = pedir();
  }

  /// Corrige una celda. No rearma la tabla: la celda ya muestra el valor.
  void editar(BanReporte r, int indice, String campo, Object? valor) {
    final filas = state.reportes[r]?.valueOrNull;
    if (filas == null) return;
    state = state._con(
      r,
      AsyncData([
        for (final f in filas)
          f.indice == indice ? f.conValor(campo, valor) : f,
      ]),
    );
  }

  /// Vuelve [r] a lo que trajo el SP, sin pedirlo de nuevo.
  void descartar(BanReporte r) {
    final filas = state.reportes[r]?.valueOrNull;
    if (filas == null) return;
    state = state._con(
      r,
      AsyncData([for (final f in filas) f.restaurada()]),
      rearmar: true,
    );
  }

  /// Los tres reportes de la consulta, con sus correcciones, para el Excel.
  /// Pide los que falten; si alguno falla, lanza su error.
  Future<Map<BanReporte, List<BanFilaEntity>>> paraExcel() async {
    if (state.consulta == null) {
      throw StateError('Primero consulta una base y un mes.');
    }
    final generacion = _generacion;
    await Future.wait([
      for (final r in BanReporte.values)
        if (state.reportes[r] is! AsyncData) _cargar(r),
    ]);
    if (!_vivo || generacion != _generacion) {
      throw StateError('La consulta cambió mientras se preparaba el Excel.');
    }
    return {
      for (final r in BanReporte.values)
        r: switch (state.reportes[r]) {
          AsyncData(:final value) => value,
          AsyncError(:final error) => throw error,
          _ => const <BanFilaEntity>[],
        },
    };
  }
}
