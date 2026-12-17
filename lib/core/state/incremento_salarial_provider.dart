import 'dart:typed_data';

import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/data/repositories/incremento_salarial_impl.dart';
import 'package:bosque_flutter/domain/entities/incremento_salarial_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final incrementoSalarialRepoProvider = Provider<IncrementoSalarialImpl>(
  (ref) => IncrementoSalarialImpl(),
);

class IncrementoSalarialState {
  // Parámetros base
  final double smnActual;
  final int gestion;
  final List<int> gestionesDisponibles;

  // Tab 1: Simulación y Aplicación de Incremento al Haber Básico
  final double porcentajeHaber;
  final double smnNuevoHaber;
  final bool actualizarSmnHaber;
  final String observacionHaber;
  final int? codEmpresaHaber;
  final int? codSeguroHaber;
  final String searchHaber;
  final List<SimulacionHaberEntity> empleadosSimulados;
  final List<HistorialIncrementoEntity> historialIncrementos;
  final bool cargandoSimulacion;
  final bool aplicandoIncremento;

  // Tab 2: Planilla Retroactiva (Enero - Abril)
  final int? codEmpresaRetro;
  final String? estadoRetro;
  final List<PlanillaRetroactivoEntity> cabecerasRetro;
  final bool cargandoRetro;
  final bool procesandoRetro;
  final int paginaRetro;
  final int tamanoPaginaRetro;
  final int totalPaginasRetro;
  final int totalRegistrosRetro;

  // Mensajes de feedback
  final String? mensajeExito;
  final String? mensajeError;

  const IncrementoSalarialState({
    this.smnActual = 2500.0,
    required this.gestion,
    this.gestionesDisponibles = const [],
    this.porcentajeHaber = 0.0,
    this.smnNuevoHaber = 2500.0,
    this.actualizarSmnHaber = true,
    this.observacionHaber = '',
    this.codEmpresaHaber,
    this.codSeguroHaber,
    this.searchHaber = '',
    this.empleadosSimulados = const [],
    this.historialIncrementos = const [],
    this.cargandoSimulacion = false,
    this.aplicandoIncremento = false,
    this.codEmpresaRetro,
    this.estadoRetro,
    this.cabecerasRetro = const [],
    this.cargandoRetro = false,
    this.procesandoRetro = false,
    this.paginaRetro = 1,
    // Sin paginador en pantalla: traer todas las cajas (hoy son 5)
    this.tamanoPaginaRetro = 100,
    this.totalPaginasRetro = 1,
    this.totalRegistrosRetro = 0,
    this.mensajeExito,
    this.mensajeError,
  });

  // Lista filtrada en memoria (preserva ediciones y selecciones al buscar/filtrar)
  List<SimulacionHaberEntity> get empleadosVisiblesHaber {
    final q = _normalizarTexto(searchHaber.trim());
    final tokens =
        q.isEmpty ? const <String>[] : q.split(RegExp(r'\s+')).toList();

    return empleadosSimulados.where((e) {
      if (codEmpresaHaber != null && e.codEmpresa != codEmpresaHaber) {
        return false;
      }
      if (codSeguroHaber != null && e.codSeguro != codSeguroHaber) {
        return false;
      }
      if (tokens.isNotEmpty) {
        final nombreNorm = _normalizarTexto(e.nombreCompleto);
        for (final t in tokens) {
          if (!nombreNorm.contains(t)) return false;
        }
      }
      return true;
    }).toList();
  }

  // KPIs calculados para Tab 1
  int get totalSeleccionados =>
      empleadosSimulados.where((e) => e.seleccionado).length;

  double get sumaHaberActualSeleccionados => empleadosSimulados
      .where((e) => e.seleccionado)
      .fold(0.0, (acc, e) => acc + e.haberBasicoActual);

  double get sumaHaberNuevoSeleccionados => empleadosSimulados
      .where((e) => e.seleccionado)
      .fold(0.0, (acc, e) => acc + e.haberBasicoNuevo);

  double get sumaDiferenciaMensual =>
      sumaHaberNuevoSeleccionados - sumaHaberActualSeleccionados;

  bool get todosSeleccionados =>
      empleadosSimulados.isNotEmpty &&
      empleadosSimulados.every((e) => e.seleccionado);

  bool? get estadoSeleccionVisibles {
    final vis = empleadosVisiblesHaber;
    if (vis.isEmpty) return false;
    final selCount = vis.where((e) => e.seleccionado).length;
    if (selCount == 0) return false;
    if (selCount == vis.length) return true;
    return null;
  }

  // KPIs calculados para Tab 2

  /// Parámetros de la planilla retroactiva (solo lectura): los de la cabecera
  /// si ya fue generada; si no, los del incremento aplicado en la gestión, con
  /// el mismo criterio del SP (% y SMN nuevo del último, SMN anterior del
  /// primero). Null si aún no se aplicó ningún incremento.
  ({double porcentaje, double smnAnterior, double smnNuevo})?
  get parametrosRetro {
    if (cabecerasRetro.isNotEmpty) {
      final c = cabecerasRetro.first;
      return (
        porcentaje: c.porcentaje,
        smnAnterior: c.smnAnterior,
        smnNuevo: c.smnNuevo,
      );
    }
    final aplicados =
        historialIncrementos
            .where((h) => h.estado.toUpperCase() == 'APLICADO')
            .toList()
          ..sort((a, b) => a.codIncremento.compareTo(b.codIncremento));
    if (aplicados.isEmpty) return null;
    return (
      porcentaje: aplicados.last.porcentaje,
      smnAnterior: aplicados.first.smnAnterior,
      smnNuevo: aplicados.last.smnNuevo,
    );
  }

  bool get isRetroEjecutado =>
      cabecerasRetro.isNotEmpty &&
      cabecerasRetro.every((c) => c.estado.toUpperCase() == 'EJECUTADO');

  int get totalEmpleadosRetroGlobal =>
      cabecerasRetro.fold(0, (acc, c) => acc + c.totalEmpleados);

  double get totalGanadoRetroGlobal =>
      cabecerasRetro.fold(0.0, (acc, c) => acc + c.sumTotalGanado);

  double get totalAfpRetroGlobal =>
      cabecerasRetro.fold(0.0, (acc, c) => acc + c.totalAFP);

  double get totalLiquidoRetroGlobal =>
      cabecerasRetro.fold(0.0, (acc, c) => acc + c.totalLiquido);

  IncrementoSalarialState copyWith({
    double? smnActual,
    int? gestion,
    List<int>? gestionesDisponibles,
    double? porcentajeHaber,
    double? smnNuevoHaber,
    bool? actualizarSmnHaber,
    String? observacionHaber,
    int? codEmpresaHaber,
    bool clearEmpresaHaber = false,
    int? codSeguroHaber,
    bool clearSeguroHaber = false,
    String? searchHaber,
    List<SimulacionHaberEntity>? empleadosSimulados,
    List<HistorialIncrementoEntity>? historialIncrementos,
    bool? cargandoSimulacion,
    bool? aplicandoIncremento,
    int? codEmpresaRetro,
    bool clearEmpresaRetro = false,
    String? estadoRetro,
    bool clearEstadoRetro = false,
    List<PlanillaRetroactivoEntity>? cabecerasRetro,
    bool? cargandoRetro,
    bool? procesandoRetro,
    int? paginaRetro,
    int? tamanoPaginaRetro,
    int? totalPaginasRetro,
    int? totalRegistrosRetro,
    String? mensajeExito,
    String? mensajeError,
  }) {
    return IncrementoSalarialState(
      smnActual: smnActual ?? this.smnActual,
      gestion: gestion ?? this.gestion,
      gestionesDisponibles: gestionesDisponibles ?? this.gestionesDisponibles,
      porcentajeHaber: porcentajeHaber ?? this.porcentajeHaber,
      smnNuevoHaber: smnNuevoHaber ?? this.smnNuevoHaber,
      actualizarSmnHaber: actualizarSmnHaber ?? this.actualizarSmnHaber,
      observacionHaber: observacionHaber ?? this.observacionHaber,
      codEmpresaHaber:
          clearEmpresaHaber ? null : (codEmpresaHaber ?? this.codEmpresaHaber),
      codSeguroHaber:
          clearSeguroHaber ? null : (codSeguroHaber ?? this.codSeguroHaber),
      searchHaber: searchHaber ?? this.searchHaber,
      empleadosSimulados: empleadosSimulados ?? this.empleadosSimulados,
      historialIncrementos: historialIncrementos ?? this.historialIncrementos,
      cargandoSimulacion: cargandoSimulacion ?? this.cargandoSimulacion,
      aplicandoIncremento: aplicandoIncremento ?? this.aplicandoIncremento,
      codEmpresaRetro:
          clearEmpresaRetro ? null : (codEmpresaRetro ?? this.codEmpresaRetro),
      estadoRetro: clearEstadoRetro ? null : (estadoRetro ?? this.estadoRetro),
      cabecerasRetro: cabecerasRetro ?? this.cabecerasRetro,
      cargandoRetro: cargandoRetro ?? this.cargandoRetro,
      procesandoRetro: procesandoRetro ?? this.procesandoRetro,
      paginaRetro: paginaRetro ?? this.paginaRetro,
      tamanoPaginaRetro: tamanoPaginaRetro ?? this.tamanoPaginaRetro,
      totalPaginasRetro: totalPaginasRetro ?? this.totalPaginasRetro,
      totalRegistrosRetro: totalRegistrosRetro ?? this.totalRegistrosRetro,
      mensajeExito: mensajeExito,
      mensajeError: mensajeError,
    );
  }
}

class IncrementoSalarialNotifier
    extends StateNotifier<IncrementoSalarialState> {
  final IncrementoSalarialImpl _repo;

  IncrementoSalarialNotifier(this._repo)
    : super(
        IncrementoSalarialState(
          gestion: DateTime.now().year,
          gestionesDisponibles: [DateTime.now().year],
        ),
      ) {
    Future.microtask(() => inicializar());
  }

  Future<void> inicializar() async {
    await cargarParametrosIniciales();
    await Future.wait([
      simularIncremento(),
      cargarHistorialIncremento(),
      cargarPlanillaRetroactivo(),
    ]);
  }

  Future<void> cargarParametrosIniciales() async {
    try {
      final params = await _repo.obtenerParametros();
      if (!mounted) return;
      final currentYear =
          params.gestionActual > 0 ? params.gestionActual : DateTime.now().year;

      state = state.copyWith(
        smnActual: params.smnActual,
        smnNuevoHaber: params.smnActual,
        gestion: currentYear,
        gestionesDisponibles: [currentYear],
      );
    } catch (_) {}
  }

  // ── Controles de Gestión Global ────────────────────────────────────────────
  void setGestion(int gestion) {
    state = state.copyWith(gestion: gestion, paginaRetro: 1);
    cargarHistorialIncremento();
    cargarPlanillaRetroactivo();
  }

  // ── Controles Tab 1: Incremento de Haber Básico ────────────────────────────
  void setParametrosHaber({
    double? porcentaje,
    double? smnNuevo,
    bool? actualizarSmn,
    String? observacion,
  }) {
    state = state.copyWith(
      porcentajeHaber: porcentaje,
      smnNuevoHaber: smnNuevo,
      actualizarSmnHaber: actualizarSmn,
      observacionHaber: observacion,
    );
  }

  void setFiltrosHaber({
    int? codEmpresa,
    bool clearEmpresa = false,
    int? codSeguro,
    bool clearSeguro = false,
    String? search,
  }) {
    state = state.copyWith(
      codEmpresaHaber: codEmpresa,
      clearEmpresaHaber: clearEmpresa,
      codSeguroHaber: codSeguro,
      clearSeguroHaber: clearSeguro,
      searchHaber: search,
    );
  }

  /// Recalcula la simulación con el % y SMN del estado. Con
  /// [conservarSeleccion] mantiene las marcas que RRHH ya hizo; tras aplicar
  /// se descarta, para que los recién incrementados queden sin marcar.
  Future<void> simularIncremento({bool conservarSeleccion = true}) async {
    final seleccionPrevia = {
      for (final e in state.empleadosSimulados) e.codEmpleado: e.seleccionado,
    };
    state = state.copyWith(
      cargandoSimulacion: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      var lista = await _repo.simularIncremento(
        porcentaje: state.porcentajeHaber,
        smnNuevo: state.smnNuevoHaber,
      );
      if (!mounted) return;
      if (conservarSeleccion && seleccionPrevia.isNotEmpty) {
        lista =
            lista.map((e) {
              final previa = seleccionPrevia[e.codEmpleado];
              return previa == null ? e : e.copyWith(seleccionado: previa);
            }).toList();
      }
      state = state.copyWith(
        empleadosSimulados: lista,
        cargandoSimulacion: false,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        cargandoSimulacion: false,
        mensajeError: e.toString(),
      );
    }
  }

  void actualizarHaberEmpleado(int codEmpleado, double nuevoHaber) {
    final nuevos =
        state.empleadosSimulados.map((e) {
          if (e.codEmpleado == codEmpleado) {
            return e.copyWith(haberBasicoNuevo: nuevoHaber);
          }
          return e;
        }).toList();
    state = state.copyWith(empleadosSimulados: nuevos);
  }

  void toggleSeleccionEmpleado(int codEmpleado, bool seleccionado) {
    final nuevos =
        state.empleadosSimulados.map((e) {
          if (e.codEmpleado == codEmpleado) {
            return e.copyWith(seleccionado: seleccionado);
          }
          return e;
        }).toList();
    state = state.copyWith(empleadosSimulados: nuevos);
  }

  void toggleSeleccionTodos(bool seleccionado) {
    final visiblesIds =
        state.empleadosVisiblesHaber.map((e) => e.codEmpleado).toSet();
    final nuevos =
        state.empleadosSimulados.map((e) {
          if (visiblesIds.contains(e.codEmpleado)) {
            return e.copyWith(seleccionado: seleccionado);
          }
          return e;
        }).toList();
    state = state.copyWith(empleadosSimulados: nuevos);
  }

  Future<bool> aplicarIncremento(int audUsuarioI) async {
    final seleccionados =
        state.empleadosSimulados.where((e) => e.seleccionado).toList();
    if (seleccionados.isEmpty) {
      state = state.copyWith(
        mensajeError:
            'Debe seleccionar al menos un empleado para aplicar el incremento.',
      );
      return false;
    }

    final sb = StringBuffer('<empleados>');
    for (final emp in seleccionados) {
      sb.write(
        '<empleado codEmpleado="${emp.codEmpleado}" haberBasicoNuevo="${emp.haberBasicoNuevo.toStringAsFixed(2)}"/>',
      );
    }
    sb.write('</empleados>');

    state = state.copyWith(
      aplicandoIncremento: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final res = await _repo.aplicarIncremento(
        gestion: state.gestion,
        porcentaje: state.porcentajeHaber,
        smnNuevo: state.smnNuevoHaber,
        actualizarSmn: state.actualizarSmnHaber,
        observacion: state.observacionHaber,
        xmlEmpleados: sb.toString(),
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return false;

      final nuevoSmnActual =
          state.actualizarSmnHaber && state.smnNuevoHaber > 0
              ? state.smnNuevoHaber
              : state.smnActual;

      state = state.copyWith(
        aplicandoIncremento: false,
        smnActual: nuevoSmnActual,
        mensajeExito: res.message,
      );

      await Future.wait([
        simularIncremento(conservarSeleccion: false),
        cargarHistorialIncremento(),
      ]);
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        aplicandoIncremento: false,
        mensajeError: e.toString(),
      );
      return false;
    }
  }

  Future<void> cargarHistorialIncremento() async {
    try {
      final hist = await _repo.listarHistorialIncremento(
        gestion: state.gestion,
      );
      if (!mounted) return;
      state = state.copyWith(historialIncrementos: hist);
    } catch (_) {}
  }

  // ── Controles Tab 2: Planilla Retroactiva (Enero - Abril) ─────────────────
  void setEmpresaFiltroRetro(int? codEmpresa) {
    state = state.copyWith(
      codEmpresaRetro: codEmpresa,
      clearEmpresaRetro: codEmpresa == null,
      paginaRetro: 1,
    );
    cargarPlanillaRetroactivo();
  }

  void cambiarPaginaRetro(int p) {
    state = state.copyWith(paginaRetro: p);
    cargarPlanillaRetroactivo();
  }

  void cambiarTamanoRetro(int t) {
    state = state.copyWith(tamanoPaginaRetro: t, paginaRetro: 1);
    cargarPlanillaRetroactivo();
  }

  Future<void> cargarPlanillaRetroactivo() async {
    state = state.copyWith(
      cargandoRetro: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final data = await _repo.listarPlanillaRetroactivo(
        pagina: state.paginaRetro,
        tamanoPagina: state.tamanoPaginaRetro,
        gestion: state.gestion,
        codEmpresa: state.codEmpresaRetro,
        estado: state.estadoRetro,
      );
      if (!mounted) return;

      state = state.copyWith(
        cabecerasRetro: data,
        cargandoRetro: false,
        totalPaginasRetro: data.isNotEmpty ? data.first.totalPaginas : 1,
        totalRegistrosRetro: data.isNotEmpty ? data.first.totalRegistros : 0,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(cargandoRetro: false, mensajeError: e.toString());
    }
  }

  Future<void> generarPlanillaRetroactivo(int audUsuarioI) async {
    state = state.copyWith(
      procesandoRetro: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final res = await _repo.generarPlanillaRetroactivo(
        gestion: state.gestion,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return;
      state = state.copyWith(procesandoRetro: false, mensajeExito: res.message);
      await cargarPlanillaRetroactivo();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        procesandoRetro: false,
        mensajeError: e.toString(),
      );
    }
  }

  Future<String?> preValidarEjecutarPlanillaRetro(int audUsuarioI) async {
    state = state.copyWith(
      procesandoRetro: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final res = await _repo.ejecutarPlanillaRetroactivo(
        gestion: state.gestion,
        actualizarSmn: false,
        soloValidar: true,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return null;
      state = state.copyWith(procesandoRetro: false);
      return res.message;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        procesandoRetro: false,
        mensajeError: e.toString(),
      );
      return null;
    }
  }

  Future<void> ejecutarPlanillaRetroactivo(int audUsuarioI) async {
    state = state.copyWith(
      procesandoRetro: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final res = await _repo.ejecutarPlanillaRetroactivo(
        gestion: state.gestion,
        actualizarSmn: false,
        soloValidar: false,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return;
      state = state.copyWith(procesandoRetro: false, mensajeExito: res.message);
      await Future.wait([
        cargarParametrosIniciales(),
        cargarPlanillaRetroactivo(),
      ]);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        procesandoRetro: false,
        mensajeError: e.toString(),
      );
    }
  }
}

final incrementoSalarialProvider = StateNotifierProvider.autoDispose<
  IncrementoSalarialNotifier,
  IncrementoSalarialState
>((ref) {
  final repo = ref.watch(incrementoSalarialRepoProvider);
  return IncrementoSalarialNotifier(repo);
});

// ═══════════════════════════════════════════════════════════════════════════════
// DETALLE DE PLANILLA RETROACTIVA POR CAJA / EMPRESA
// ═══════════════════════════════════════════════════════════════════════════════

class PlanillaRetroDetalleState {
  final List<PlanillaRetroactivoDetalleEntity> items;
  final bool cargando;
  final bool guardando;
  final int pagina;
  final int tamanoPagina;
  final int totalPaginas;
  final int totalRegistros;
  final String search;
  final String? mensajeError;
  final String? mensajeExito;

  const PlanillaRetroDetalleState({
    this.items = const [],
    this.cargando = false,
    this.guardando = false,
    this.pagina = 1,
    this.tamanoPagina = 100,
    this.totalPaginas = 1,
    this.totalRegistros = 0,
    this.search = '',
    this.mensajeError,
    this.mensajeExito,
  });

  PlanillaRetroDetalleState copyWith({
    List<PlanillaRetroactivoDetalleEntity>? items,
    bool? cargando,
    bool? guardando,
    int? pagina,
    int? tamanoPagina,
    int? totalPaginas,
    int? totalRegistros,
    String? search,
    String? mensajeError,
    String? mensajeExito,
  }) {
    return PlanillaRetroDetalleState(
      items: items ?? this.items,
      cargando: cargando ?? this.cargando,
      guardando: guardando ?? this.guardando,
      pagina: pagina ?? this.pagina,
      tamanoPagina: tamanoPagina ?? this.tamanoPagina,
      totalPaginas: totalPaginas ?? this.totalPaginas,
      totalRegistros: totalRegistros ?? this.totalRegistros,
      search: search ?? this.search,
      mensajeError: mensajeError,
      mensajeExito: mensajeExito,
    );
  }
}

class PlanillaRetroDetalleNotifier
    extends StateNotifier<PlanillaRetroDetalleState> {
  final IncrementoSalarialImpl _repo;
  final Ref _ref;
  final int codPlanillaRetro;

  PlanillaRetroDetalleNotifier(this._repo, this._ref, this.codPlanillaRetro)
    : super(const PlanillaRetroDetalleState()) {
    cargar();
  }

  Future<void> cargar() async {
    state = state.copyWith(
      cargando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final data = await _repo.listarPlanillaRetroactivoDetalle(
        pagina: state.pagina,
        tamanoPagina: state.tamanoPagina,
        codPlanillaRetro: codPlanillaRetro,
        search: state.search.isEmpty ? null : state.search,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: data,
        cargando: false,
        totalPaginas: data.isNotEmpty ? data.first.totalPaginas : 1,
        totalRegistros: data.isNotEmpty ? data.first.totalRegistros : 0,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(cargando: false, mensajeError: e.toString());
    }
  }

  void setSearch(String val) {
    state = state.copyWith(search: val, pagina: 1);
    cargar();
  }

  void cambiarPagina(int p) {
    state = state.copyWith(pagina: p);
    cargar();
  }

  void cambiarTamano(int t) {
    state = state.copyWith(tamanoPagina: t, pagina: 1);
    cargar();
  }

  void cambiarTamanoPagina(int t) => cambiarTamano(t);

  /// Devuelve si salió bien y el mensaje del backend, para mostrarlo tal cual.
  Future<({bool ok, String mensaje})> editarDetalle({
    required int codPlanillaRetroDet,
    required int codEmpleado,
    required double hbEnero,
    required double baEnero,
    required double hbFebrero,
    required double baFebrero,
    required double hbMarzo,
    required double baMarzo,
    required double hbAbril,
    required double baAbril,
    required double otrosDescuentos,
    required int audUsuarioI,
  }) async {
    state = state.copyWith(
      guardando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final res = await _repo.editarDetalleRetroactivo(
        codPlanillaRetroDet: codPlanillaRetroDet,
        codPlanillaRetro: codPlanillaRetro,
        codEmpleado: codEmpleado,
        hbEnero: hbEnero,
        baEnero: baEnero,
        hbFebrero: hbFebrero,
        baFebrero: baFebrero,
        hbMarzo: hbMarzo,
        baMarzo: baMarzo,
        hbAbril: hbAbril,
        baAbril: baAbril,
        otrosDescuentos: otrosDescuentos,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return (ok: false, mensaje: '');
      state = state.copyWith(guardando: false);
      await cargar();
      _ref
          .read(incrementoSalarialProvider.notifier)
          .cargarPlanillaRetroactivo();
      return (ok: true, mensaje: res.message);
    } catch (e) {
      if (!mounted) return (ok: false, mensaje: '');
      state = state.copyWith(guardando: false);
      return (ok: false, mensaje: textoParaUsuario(e));
    }
  }

  /// Quita el ajuste manual de la fila: el SP regenera la planilla y la fila
  /// vuelve al cálculo automático (los demás ajustes se conservan).
  Future<({bool ok, String mensaje})> quitarAjuste({
    required int codPlanillaRetroDet,
    required int audUsuarioI,
  }) async {
    state = state.copyWith(guardando: true);
    try {
      final res = await _repo.quitarAjusteRetroactivo(
        codPlanillaRetroDet: codPlanillaRetroDet,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return (ok: false, mensaje: '');
      state = state.copyWith(guardando: false);
      await cargar();
      _ref
          .read(incrementoSalarialProvider.notifier)
          .cargarPlanillaRetroactivo();
      return (ok: true, mensaje: res.message);
    } catch (e) {
      if (!mounted) return (ok: false, mensaje: '');
      state = state.copyWith(guardando: false);
      return (ok: false, mensaje: textoParaUsuario(e));
    }
  }
}

final planillaRetroDetalleProvider = StateNotifierProvider.autoDispose
    .family<PlanillaRetroDetalleNotifier, PlanillaRetroDetalleState, int>((
      ref,
      codPlanillaRetro,
    ) {
      final repo = ref.watch(incrementoSalarialRepoProvider);
      return PlanillaRetroDetalleNotifier(repo, ref, codPlanillaRetro);
    });

// ═══════════════════════════════════════════════════════════════════════════════
// PROVIDERS DE REPORTES (PDF / EXCEL) Y DETALLE DE HISTORIAL
// ═══════════════════════════════════════════════════════════════════════════════

final historialIncrementoDetalleProvider = FutureProvider.autoDispose
    .family<List<HistorialIncrementoDetalleEntity>, int>((
      ref,
      codIncremento,
    ) async {
      final repo = ref.watch(incrementoSalarialRepoProvider);
      return await repo.listarDetalleIncremento(codIncremento: codIncremento);
    });

typedef ReporteRetroParams =
    ({int? codPlanillaRetro, int? gestion, int? codEmpresa, int? codSeguro});

final pdfPlanillaRetroProvider = FutureProvider.autoDispose
    .family<Uint8List, ReporteRetroParams>((ref, params) async {
      final repo = ref.watch(incrementoSalarialRepoProvider);
      return await repo.descargarPdfPlanillaRetroactivo(
        codPlanillaRetro: params.codPlanillaRetro,
        gestion: params.gestion,
        codEmpresa: params.codEmpresa,
        codSeguro: params.codSeguro,
      );
    });

final excelPlanillaRetroProvider = FutureProvider.autoDispose
    .family<Uint8List, ReporteRetroParams>((ref, params) async {
      final repo = ref.watch(incrementoSalarialRepoProvider);
      return await repo.descargarExcelPlanillaRetroactivo(
        codPlanillaRetro: params.codPlanillaRetro,
        gestion: params.gestion,
        codEmpresa: params.codEmpresa,
        codSeguro: params.codSeguro,
      );
    });

String _normalizarTexto(String input) {
  return input
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u');
}
