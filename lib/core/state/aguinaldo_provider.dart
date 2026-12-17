import 'dart:async';
import 'dart:typed_data';
import 'package:bosque_flutter/data/repositories/aguinaldo_impl.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// FILTROS PERSISTIDOS (se mantienen al cambiar de pantalla)
class _FiltrosPersistidosAguinaldo {
  final int gestion;
  final String tipo;
  final int tamanoPagina;
  const _FiltrosPersistidosAguinaldo({
    required this.gestion,
    this.tipo = 'AGUINALDO',
    this.tamanoPagina = 15,
  });
}

final _filtrosPersistidosAguinaldoProvider =
    StateProvider<_FiltrosPersistidosAguinaldo>(
  (ref) => _FiltrosPersistidosAguinaldo(
    gestion: DateTime.now().year,
    tipo: 'AGUINALDO',
  ),
);

// STATE + NOTIFIER: Cabeceras de Aguinaldo

class AguinaldoState {
  final List<AguinaldoEntity> items;
  final bool cargando;
  final bool generando;
  final int pagina;
  final int totalPaginas;
  final int tamanoPagina;
  final int totalRegistros;
  final String? mensajeError;
  final String? mensajeExito;
  final int gestion;
  final String tipo;
  final int? codEmpresa;
  final String? estado;
  final List<int> gestionesDisponibles;
  final List<String> tiposDisponibles;

  const AguinaldoState({
    this.items = const [],
    this.cargando = false,
    this.generando = false,
    this.pagina = 1,
    this.totalPaginas = 1,
    this.tamanoPagina = 15,
    this.totalRegistros = 0,
    this.mensajeError,
    this.mensajeExito,
    this.gestion = 0,
    this.tipo = 'AGUINALDO',
    this.codEmpresa,
    this.estado,
    this.gestionesDisponibles = const [],
    this.tiposDisponibles = const ['AGUINALDO', 'DOBLE AGUINALDO'],
  });

  AguinaldoState copyWith({
    List<AguinaldoEntity>? items,
    bool? cargando,
    bool? generando,
    int? pagina,
    int? totalPaginas,
    int? tamanoPagina,
    int? totalRegistros,
    String? mensajeError,
    String? mensajeExito,
    int? gestion,
    String? tipo,
    int? codEmpresa,
    String? estado,
    List<int>? gestionesDisponibles,
    List<String>? tiposDisponibles,
  }) => AguinaldoState(
    items: items ?? this.items,
    cargando: cargando ?? this.cargando,
    generando: generando ?? this.generando,
    pagina: pagina ?? this.pagina,
    totalPaginas: totalPaginas ?? this.totalPaginas,
    tamanoPagina: tamanoPagina ?? this.tamanoPagina,
    totalRegistros: totalRegistros ?? this.totalRegistros,
    mensajeError: mensajeError,
    mensajeExito: mensajeExito,
    gestion: gestion ?? this.gestion,
    tipo: tipo ?? this.tipo,
    codEmpresa: codEmpresa ?? this.codEmpresa,
    estado: estado ?? this.estado,
    gestionesDisponibles: gestionesDisponibles ?? this.gestionesDisponibles,
    tiposDisponibles: tiposDisponibles ?? this.tiposDisponibles,
  );
}

class AguinaldoNotifier extends StateNotifier<AguinaldoState> {
  final AguinaldoImpl _repo;
  final Ref _ref;

  AguinaldoNotifier(this._repo, this._ref) : super(const AguinaldoState()) {
    final f = _ref.read(_filtrosPersistidosAguinaldoProvider);
    state = AguinaldoState(
      gestion: f.gestion,
      tipo: f.tipo,
      tamanoPagina: f.tamanoPagina,
    );
    Future.microtask(() async {
      await cargarFiltrosIniciales();
      await cargar();
    });
  }

  void _persistir() {
    _ref.read(_filtrosPersistidosAguinaldoProvider.notifier).state =
        _FiltrosPersistidosAguinaldo(
      gestion: state.gestion,
      tipo: state.tipo,
      tamanoPagina: state.tamanoPagina,
    );
  }

  Future<void> cargarFiltrosIniciales() async {
    try {
      final resG = await _repo.listarGestiones();
      final List<int> gestiones = resG
          .map((m) => int.tryParse(m['gestion']?.toString() ?? '') ?? 0)
          .where((g) => g > 0)
          .toList();

      final resT = await _repo.listarTipos(gestion: state.gestion);
      final List<String> tipos = resT
          .map((m) => m['tipo']?.toString().trim() ?? '')
          .where((t) => t.isNotEmpty)
          .toSet()
          .toList();

      final currentYear = DateTime.now().year;
      final selectedGestion = gestiones.contains(state.gestion)
          ? state.gestion
          : (gestiones.isNotEmpty ? gestiones.first : currentYear);

      state = state.copyWith(
        gestionesDisponibles:
            gestiones.isNotEmpty ? gestiones : [currentYear, currentYear - 1],
        tiposDisponibles: tipos.isNotEmpty
            ? tipos
            : const ['AGUINALDO', 'DOBLE AGUINALDO'],
        gestion: selectedGestion,
      );
    } catch (_) {
      // Fallback a años recientes
      final currentYear = DateTime.now().year;
      state = state.copyWith(
        gestionesDisponibles: [currentYear, currentYear - 1, currentYear - 2],
        tiposDisponibles: const ['AGUINALDO', 'DOBLE AGUINALDO'],
      );
    }
  }

  void setGestion(int gestion) {
    state = state.copyWith(gestion: gestion, pagina: 1);
    _persistir();
    cargar();
  }

  void setTipo(String tipo) {
    state = state.copyWith(tipo: tipo, pagina: 1);
    _persistir();
    cargar();
  }

  void setEmpresaFiltro(int? codEmpresa) {
    state = state.copyWith(codEmpresa: codEmpresa, pagina: 1);
    cargar();
  }

  void setEstadoFiltro(String? estado) {
    state = state.copyWith(estado: estado, pagina: 1);
    cargar();
  }

  Future<void> cargar() async {
    state = state.copyWith(
      cargando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final data = await _repo.listarAguinaldo(
        pagina: state.pagina,
        tamanoPagina: state.tamanoPagina,
        codEmpresa: state.codEmpresa,
        estado: state.estado,
        gestion: state.gestion > 0 ? state.gestion : null,
        tipo: state.tipo.isNotEmpty ? state.tipo : null,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: data,
        cargando: false,
        totalPaginas: data.isNotEmpty ? (data.first.totalPaginas) : 1,
        totalRegistros: data.isNotEmpty ? (data.first.totalRegistros) : 0,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(cargando: false, mensajeError: e.toString());
    }
  }

  void cambiarPagina(int p) {
    state = state.copyWith(pagina: p);
    cargar();
  }

  void cambiarTamano(int t) {
    state = state.copyWith(tamanoPagina: t, pagina: 1);
    _persistir();
    cargar();
  }

  Future<void> generarAguinaldo(int audUsuarioI) async {
    state = state.copyWith(
      generando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final response = await _repo.generarAguinaldo(
        gestion: state.gestion,
        tipo: state.tipo,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return;
      state = state.copyWith(mensajeExito: response.errormsg, generando: false);
      cargar();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(generando: false, mensajeError: e.toString());
    }
  }

  Future<String?> preValidarEjecutarAguinaldo() async {
    state = state.copyWith(
      generando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final response = await _repo.ejecutarAguinaldo(
        gestion: state.gestion,
        tipo: state.tipo,
        soloValidar: true,
      );
      state = state.copyWith(generando: false);
      final rawMsg = response.errormsg.trim();
      if (rawMsg.contains('ADVERTENCIAS_SQL|')) {
        return rawMsg.split('ADVERTENCIAS_SQL|').last.trim();
      }
      return rawMsg;
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('ADVERTENCIAS_SQL|')) {
        state = state.copyWith(generando: false);
        return msg.split('ADVERTENCIAS_SQL|').last.trim();
      }
      state = state.copyWith(generando: false, mensajeError: msg);
      return null;
    }
  }

  Future<void> ejecutarAguinaldo([int? audUsuarioI]) async {
    state = state.copyWith(
      generando: true,
      mensajeError: null,
      mensajeExito: null,
    );
    try {
      final response = await _repo.ejecutarAguinaldo(
        gestion: state.gestion,
        tipo: state.tipo,
        soloValidar: false,
        audUsuarioI: audUsuarioI,
      );
      if (!mounted) return;
      state = state.copyWith(mensajeExito: response.errormsg, generando: false);
      cargar();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(generando: false, mensajeError: e.toString());
    }
  }
}

final _aguinaldoRepoProvider = Provider((ref) => AguinaldoImpl());

final aguinaldoProvider =
    StateNotifierProvider.autoDispose<AguinaldoNotifier, AguinaldoState>((ref) {
  return AguinaldoNotifier(ref.read(_aguinaldoRepoProvider), ref);
});

// STATE + NOTIFIER: Detalle de Aguinaldo (empleados de un aguinaldo)

class AguinaldoDetalleState {
  final List<AguinaldoDetalleEntity> items;
  final bool cargando;
  final bool guardando;
  final String? mensajeError;
  final String? mensajeExito;
  final int pagina;
  final int totalPaginas;
  final int totalRegistros;
  final int tamanoPagina;
  final String search;

  const AguinaldoDetalleState({
    this.items = const [],
    this.cargando = false,
    this.guardando = false,
    this.mensajeError,
    this.mensajeExito,
    this.pagina = 1,
    this.totalPaginas = 1,
    this.totalRegistros = 0,
    this.tamanoPagina = 100,
    this.search = '',
  });

  AguinaldoDetalleState copyWith({
    List<AguinaldoDetalleEntity>? items,
    bool? cargando,
    bool? guardando,
    String? mensajeError,
    String? mensajeExito,
    int? pagina,
    int? totalPaginas,
    int? totalRegistros,
    int? tamanoPagina,
    String? search,
  }) => AguinaldoDetalleState(
    items: items ?? this.items,
    cargando: cargando ?? this.cargando,
    guardando: guardando ?? this.guardando,
    mensajeError: mensajeError,
    mensajeExito: mensajeExito,
    pagina: pagina ?? this.pagina,
    totalPaginas: totalPaginas ?? this.totalPaginas,
    totalRegistros: totalRegistros ?? this.totalRegistros,
    tamanoPagina: tamanoPagina ?? this.tamanoPagina,
    search: search ?? this.search,
  );
}

class AguinaldoDetalleNotifier extends StateNotifier<AguinaldoDetalleState> {
  final AguinaldoImpl _repo;
  final int codAguinaldo;

  AguinaldoDetalleNotifier(this._repo, this.codAguinaldo)
      : super(const AguinaldoDetalleState()) {
    Future.microtask(() => cargar());
  }

  Future<void> cargar() async {
    state = state.copyWith(cargando: true, mensajeError: null, mensajeExito: null);
    try {
      final data = await _repo.listarAguinaldoDetalle(
        pagina: state.pagina,
        tamanoPagina: state.tamanoPagina,
        codAguinaldo: codAguinaldo,
        search: state.search.isEmpty ? null : state.search,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: data,
        cargando: false,
        totalPaginas: data.isNotEmpty ? (data.first.totalPaginas) : 1,
        totalRegistros: data.isNotEmpty ? (data.first.totalRegistros) : 0,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(cargando: false, mensajeError: e.toString());
    }
  }

  void cambiarPagina(int p) {
    state = state.copyWith(pagina: p);
    cargar();
  }

  void cambiarTamanoPagina(int t) {
    state = state.copyWith(tamanoPagina: t, pagina: 1);
    cargar();
  }

  void buscar(String q) {
    state = state.copyWith(search: q, pagina: 1);
    cargar();
  }

  Future<bool> abmDetalle(Map<String, dynamic> datos) async {
    state = state.copyWith(guardando: true, mensajeError: null, mensajeExito: null);
    try {
      final res = await _repo.abmDetalle(datos: datos);
      if (!mounted) return false;
      state = state.copyWith(guardando: false, mensajeExito: res.errormsg);
      await cargar();
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(guardando: false, mensajeError: e.toString());
      return false;
    }
  }
}

final aguinaldoDetalleProvider = StateNotifierProvider.family.autoDispose<
    AguinaldoDetalleNotifier,
    AguinaldoDetalleState,
    int>((ref, codAguinaldo) {
  return AguinaldoDetalleNotifier(ref.read(_aguinaldoRepoProvider), codAguinaldo);
});

// EXCEL PROVIDER
final excelAguinaldoProvider =
    FutureProvider.family<Uint8List, int>((ref, codAguinaldo) async {
  final repo = AguinaldoImpl();
  return await repo.descargarExcelAguinaldo(codAguinaldo: codAguinaldo);
});

// BOLETA PDF PROVIDER (Todas las boletas del aguinaldo)
final boletaAguinaldoProvider =
    FutureProvider.family<Uint8List, int>((ref, codAguinaldo) async {
  final repo = AguinaldoImpl();
  return await repo.descargarBoletaAguinaldo(codAguinaldo: codAguinaldo);
});

// BOLETA PDF INDIVIDUAL PROVIDER (Boleta de un empleado específico)
final boletaIndividualAguinaldoProvider = FutureProvider.family<
    Uint8List,
    ({int codAguinaldo, int codEmpleado})>((ref, params) async {
  final repo = AguinaldoImpl();
  return await repo.descargarBoletaAguinaldo(
    codAguinaldo: params.codAguinaldo,
    codEmpleado: params.codEmpleado,
  );
});

// PLANILLA PDF PROVIDER (Reporte Planilla de Aguinaldo Fiscal)
final planillaAguinaldoProvider =
    FutureProvider.family<Uint8List, int>((ref, codAguinaldo) async {
  final repo = AguinaldoImpl();
  return await repo.descargarPlanillaAguinaldo(codAguinaldo: codAguinaldo);
});

// PLANILLA PDF INTERNA PROVIDER (Reporte Planilla de Aguinaldo Interna con Descuentos)
final planillaAguinaldoInternoProvider =
    FutureProvider.family<Uint8List, int>((ref, codAguinaldo) async {
  final repo = AguinaldoImpl();
  return await repo.descargarPlanillaAguinaldoInterno(codAguinaldo: codAguinaldo);
});

// DESCUENTOS PDF PROVIDER (Reporte Descuentos Contabilidad PDF)
final pdfDescuentosAguinaldoProvider =
    FutureProvider.family<Uint8List, int>((ref, gestion) async {
  final repo = AguinaldoImpl();
  return await repo.descargarPdfDescuentosAguinaldo(gestion: gestion);
});

// ESTIMADO PAGO PDF PROVIDER (igual al Estimado Pago de planillas mensuales)
final pdfEstimadoPagoAguinaldoProvider = FutureProvider.family<Uint8List,
    ({int gestion, String tipo})>((ref, params) async {
  final repo = AguinaldoImpl();
  return await repo.descargarPdfEstimadoPagoAguinaldo(
    gestion: params.gestion,
    tipo: params.tipo,
  );
});



