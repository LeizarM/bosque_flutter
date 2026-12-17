import 'dart:typed_data';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/data/repositories/consumo_tigo_impl.dart';
import 'package:bosque_flutter/domain/entities/cambio_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/chip_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/factura_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/socio_tigo_entity.dart';
import 'package:bosque_flutter/domain/entities/tigo_ejecutado_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_renovacion_chip_tigo_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final consumoTigoRepositoryProvider = Provider((ref) => ConsumoTigoImpl());

final subirExcelFacturasTigoProvider =
    FutureProvider.family<Map<String, dynamic>, (Uint8List, String, int)>((
      ref,
      params,
    ) async {
      final repo = ConsumoTigoImpl();
      final resultado = await repo.subirExcel(params.$1, params.$2, params.$3);
      return resultado;
    });
//obtener excel de facturas tigo
final facturasTigoProvider = FutureProvider<List<FacturaTigoEntity>>((
  ref,
) async {
  final repo = ConsumoTigoImpl();
  final facturas = await repo.obtenerFacturaTigo();
  return facturas;
});
//subir socios tigo
final subirExcelSociosTigoProvider =
    FutureProvider.family<Map<String, dynamic>, (Uint8List, String, int)>((
      ref,
      params,
    ) async {
      final repo = ConsumoTigoImpl();
      final resultado = await repo.subirExcelSocios(
        params.$1,
        params.$2,
        params.$3,
      );
      return resultado;
    });
//OBTENER GRUPOS (SOCIOS TIGO)

final obtenerSociosTigo = FutureProvider<List<SocioTigoEntity>>((ref) async {
  final repo = ConsumoTigoImpl();
  final sociosTigo = await repo.obtenerSociosTigo();
  return sociosTigo;
});
//registrar socio tigo
final registrarSocioTigo =
    FutureProvider.family<List<SocioTigoEntity>, SocioTigoEntity>((
      ref,
      socio,
    ) async {
      final repo = ConsumoTigoImpl();
      return await repo.registrarSocio(socio);
    });
//descargar reporte tigo
final jasperPdfFacturasTigoProvider = FutureProvider.family<Uint8List, String>((
  ref,
  periodoCobrado,
) async {
  final repo = ConsumoTigoImpl();
  return await repo.descargarReporteFacturasTigo(
    periodoCobrado,
  );
});
//OBTENER grupos TIGO
final obtenerGruposTigo = FutureProvider.family<List<SocioTigoEntity>, String>((
  ref,
  periodoCobrado,
) async {
  final repo = ConsumoTigoImpl();
  final sociosTigo = await repo.obtenerGruposTigo(periodoCobrado);
  return sociosTigo;
});
//ELIMINAR GRUPO TIGO
final eliminarGrupoTigo = FutureProvider.family<void, int>((
  ref,
  codCuenta,
) async {
  final repo = ConsumoTigoImpl();
  await repo.eliminarGrupo(codCuenta);
});
//obtener tigo ejecutado
final obtenerTigoEjecutado = FutureProvider.family<
  List<TigoEjecutadoEntity>,
  (String?, String, String?)
>((ref, params) async {
  final repo = ConsumoTigoImpl();
  final getTigoEjecutado = await repo.obtenerTigoEjecutado(
    params.$1,
    params.$2,
    params.$3,
  );
  return getTigoEjecutado;
});
//obtener nros sin asignar
final obtenerNroSinAsignar =
    FutureProvider.family<List<SocioTigoEntity>, String>((
      ref,
      periodoCobrado,
    ) async {
      final repo = ConsumoTigoImpl();
      final getNrosSinAsignar = await repo.obtenerNroSinAsignar(periodoCobrado);
      return getNrosSinAsignar;
    });
final tigoArbolDetallado = FutureProvider.family<
  List<TigoEjecutadoEntity>,
  (String?, String, String?)
>((ref, params) async {
  final repo = ConsumoTigoImpl();
  final arbolResumenDetallado = await repo.obtenerArbolDetallado(
    params.$1,
    params.$2,
    params.$3,
  );
  return arbolResumenDetallado;
});
//descargar reporte cambios tigo
final rptCambiosTigo = FutureProvider.family<Uint8List, String>((
  ref,
  periodoCobrado,
) async {
  final repo = ConsumoTigoImpl();
  return await repo.descargarRptCambiosTigo(
    periodoCobrado,
  );
});
// PARA ACTUALIZAR EMPRESA EN LOTES - tigo ejecutado
final actualizarEmpresaLoteProvider =
    FutureProvider.family<bool, TigoEjecutadoEntity>((
      ref,
      tigoEjecutado,
    ) async {
      final repo = ConsumoTigoImpl();
      return await repo.actualizarEmpresaLote(tigoEjecutado);
    });
//provider para obtener tipo renovacion de chip tigo
final obtenerTipoRenovacionChip =
    FutureProvider<List<TipoRenovacionChipTigoEntity>>((ref) async {
      final repo = ConsumoTigoImpl();
      final tipoRenovacion = await repo.obtenerTipoRenovacion();
      return tipoRenovacion;
    });
final rptCorporativosPersonal = FutureProvider.family<Uint8List, String>((
  ref,
  periodo,
) async {
  final repo = ref.watch(consumoTigoRepositoryProvider);
  return await repo.descargarRptCorporativosPersonal(periodo);
});

final rptComparacionEmpresas = FutureProvider<Uint8List>((ref) async {
  final repo = ref.watch(consumoTigoRepositoryProvider);
  return await repo.descargarRptComparacionEmpresas();
});
//obtener periodos
final periodosFacturaProvider = FutureProvider<List<String>>((ref) async {
  final repo = ref.watch(consumoTigoRepositoryProvider);
  return await repo.obtenerPeriodosFactura();
});

// OBTENER LISTA DE EMPRESAS (ACCION H1)
final tigoListarEmpresasProvider = FutureProvider<List<String>>((ref) async {
  final repo = ref.watch(consumoTigoRepositoryProvider);
  return await repo.listarEmpresasTigo();
});
final chipTigoProvider =
    StateNotifierProvider.autoDispose<ChipTigoNotifier, ChipTigoState>((ref) {
      return ChipTigoNotifier(ref);
    });

// Cambios de líneas corporativas Tigo

class CambiosTigoState {
  // Listas
  final List<CambiosTigoEntity> numerosAsignados; // ACCION L
  final List<CambiosTigoEntity> cambiosRegistrados; // ACCION LC
  final List<CambiosTigoEntity> destinosDisponibles; // ACCION D

  // Filtros activos
  final String? search;
  final String? searchCambios;
  final String? tipoSocioFiltro; // 'EMPLEADO' | 'EXTERNO' | null
  final String? periodoCobrado;
  final String? estadoFiltro; // 'P' | 'A' | null
  final List<String> periodosDisponibles;

  // Paginación TAB 1 (Números)
  final int paginaNumeros;
  final int tamanoPaginaNumeros;

  // Paginación TAB 2 (Cambios)
  final int paginaCambios;
  final int tamanoPaginaCambios;

  // Loading por operación
  final bool cargandoNumeros;
  final bool cargandoCambios;
  final bool cargandoDestinos;
  final bool guardando;
  final bool aplicando;

  // Mensajes
  final String? mensajeExito;
  final String? mensajeError;
  final String? mensajeAdvertencia; // Warning: empleado ya tiene corporativo

  /// Falló el listado de cada pestaña. Van aparte de [mensajeError] (que es
  /// de las acciones y sale como aviso): se muestran EN LUGAR de la lista, con
  /// Reintentar, para que una caída no se lea como "no hay registros".
  final Object? errorNumeros;
  final Object? errorCambios;

  // Resultado del aplicar
  final int? totalAplicados;
  final int? totalErrores;

  CambiosTigoState({
    this.numerosAsignados = const [],
    this.cambiosRegistrados = const [],
    this.destinosDisponibles = const [],
    this.search,
    this.tipoSocioFiltro,
    this.periodoCobrado,
    this.estadoFiltro,
    this.paginaNumeros = 1,
    this.tamanoPaginaNumeros = 15,
    this.paginaCambios = 1,
    this.tamanoPaginaCambios = 15,
    this.cargandoNumeros = false,
    this.cargandoCambios = false,
    this.cargandoDestinos = false,
    this.guardando = false,
    this.aplicando = false,
    this.mensajeExito,
    this.mensajeError,
    this.mensajeAdvertencia,
    this.errorNumeros,
    this.errorCambios,
    this.totalAplicados,
    this.totalErrores,
    this.periodosDisponibles = const [],
    this.searchCambios,
  });

  CambiosTigoState copyWith({
    List<CambiosTigoEntity>? numerosAsignados,
    List<CambiosTigoEntity>? cambiosRegistrados,
    List<CambiosTigoEntity>? destinosDisponibles,
    String? search,
    String? searchCambios,
    bool clearSearch = false,
    bool clearSearchCambios = false,
    String? tipoSocioFiltro,
    bool clearTipoSocio = false,
    String? periodoCobrado,
    bool clearPeriodo = false,
    String? estadoFiltro,
    bool clearEstado = false,
    int? paginaNumeros,
    int? tamanoPaginaNumeros,
    int? paginaCambios,
    int? tamanoPaginaCambios,
    bool? cargandoNumeros,
    bool? cargandoCambios,
    bool? cargandoDestinos,
    bool? guardando,
    bool? aplicando,
    String? mensajeExito,
    bool clearMensajeExito = false,
    String? mensajeError,
    bool clearMensajeError = false,
    String? mensajeAdvertencia,
    bool clearMensajeAdvertencia = false,
    Object? errorNumeros,
    bool clearErrorNumeros = false,
    Object? errorCambios,
    bool clearErrorCambios = false,
    int? totalAplicados,
    int? totalErrores,
    List<String>? periodosDisponibles,
  }) {
    return CambiosTigoState(
      numerosAsignados: numerosAsignados ?? this.numerosAsignados,
      cambiosRegistrados: cambiosRegistrados ?? this.cambiosRegistrados,
      destinosDisponibles: destinosDisponibles ?? this.destinosDisponibles,
      search: clearSearch ? null : (search ?? this.search),
      searchCambios:
          clearSearchCambios ? null : (searchCambios ?? this.searchCambios),
      tipoSocioFiltro:
          clearTipoSocio ? null : (tipoSocioFiltro ?? this.tipoSocioFiltro),
      periodoCobrado:
          clearPeriodo ? null : (periodoCobrado ?? this.periodoCobrado),
      estadoFiltro: clearEstado ? null : (estadoFiltro ?? this.estadoFiltro),
      paginaNumeros: paginaNumeros ?? this.paginaNumeros,
      tamanoPaginaNumeros: tamanoPaginaNumeros ?? this.tamanoPaginaNumeros,
      paginaCambios: paginaCambios ?? this.paginaCambios,
      tamanoPaginaCambios: tamanoPaginaCambios ?? this.tamanoPaginaCambios,
      cargandoNumeros: cargandoNumeros ?? this.cargandoNumeros,
      cargandoCambios: cargandoCambios ?? this.cargandoCambios,
      cargandoDestinos: cargandoDestinos ?? this.cargandoDestinos,
      guardando: guardando ?? this.guardando,
      aplicando: aplicando ?? this.aplicando,
      mensajeExito:
          clearMensajeExito ? null : (mensajeExito ?? this.mensajeExito),
      mensajeError:
          clearMensajeError ? null : (mensajeError ?? this.mensajeError),
      mensajeAdvertencia:
          clearMensajeAdvertencia
              ? null
              : (mensajeAdvertencia ?? this.mensajeAdvertencia),
      errorNumeros:
          clearErrorNumeros ? null : (errorNumeros ?? this.errorNumeros),
      errorCambios:
          clearErrorCambios ? null : (errorCambios ?? this.errorCambios),
      totalAplicados: totalAplicados ?? this.totalAplicados,
      totalErrores: totalErrores ?? this.totalErrores,
      periodosDisponibles: periodosDisponibles ?? this.periodosDisponibles,
    );
  }
}

class CambiosTigoNotifier extends StateNotifier<CambiosTigoState> {
  final Ref ref;
  final ConsumoTigoImpl _repo = ConsumoTigoImpl();

  CambiosTigoNotifier(this.ref) : super(CambiosTigoState()) {
    // Carga los periodos al iniciar para reaccionar a invalidaciones.
    cargarPeriodos('');
  }

  // Filtros

  void setSearch(String? valor) {
    state = state.copyWith(
      search: valor,
      clearSearch: valor == null || valor.isEmpty,
      paginaNumeros: 1,
    );
    cargarNumerosAsignados();
  }

  void setSearchCambios(String? valor) {
    state = state.copyWith(
      searchCambios: valor,
      clearSearchCambios: valor == null || valor.isEmpty,
      paginaCambios: 1,
    );
    cargarCambiosRegistrados();
  }

  void setTipoSocio(String? valor) {
    state = state.copyWith(
      tipoSocioFiltro: valor,
      clearTipoSocio: valor == null,
      paginaNumeros: 1,
    );
    cargarNumerosAsignados();
  }

  void setPeriodoCobrado(String periodo) {
    state = state.copyWith(periodoCobrado: periodo);
    // Invalida el reporte para que el próximo clic en el PDF vaya al servidor.
    ref.invalidate(rptCambioLineaTigoProvider(periodo));
    cargarCambiosRegistrados();
  }

  void setEstadoFiltro(String? valor) {
    state = state.copyWith(
      estadoFiltro: valor,
      clearEstado: valor == null,
      paginaCambios: 1,
    );
    cargarCambiosRegistrados();
  }

  void setPaginaNumeros(int pagina) {
    state = state.copyWith(paginaNumeros: pagina);
    cargarNumerosAsignados();
  }

  void setTamanoPaginaNumeros(int tamanoPagina) {
    state = state.copyWith(tamanoPaginaNumeros: tamanoPagina, paginaNumeros: 1);
    cargarNumerosAsignados();
  }

  void setPaginaCambios(int pagina) {
    state = state.copyWith(paginaCambios: pagina);
    cargarCambiosRegistrados();
  }

  void setTamanoPaginaCambios(int tamanoPagina) {
    state = state.copyWith(tamanoPaginaCambios: tamanoPagina, paginaCambios: 1);
    cargarCambiosRegistrados();
  }

  void limpiarMensajes() {
    state = state.copyWith(
      clearMensajeExito: true,
      clearMensajeError: true,
      clearMensajeAdvertencia: true,
    );
  }

  // Helper para invalidar reportes y vistas resumidas tras cambios
  void _invalidarResumen() {
    ref.invalidate(facturasTigoProvider);
    ref.invalidate(obtenerTigoEjecutado);
    ref.invalidate(tigoArbolDetallado);
    ref.invalidate(tigoListarEmpresasProvider);
    ref.invalidate(jasperPdfFacturasTigoProvider);
    ref.invalidate(
      periodosFacturaProvider,
    );
    if (state.periodoCobrado != null) {
      ref.invalidate(rptCambioLineaTigoProvider(state.periodoCobrado!));
    }
  }

  Future<void> cargarPeriodos(String periodoPorDefecto) async {
    try {
      final listaDB = await _repo.obtenerPeriodosCambio();

      // Se usa periodoPorDefecto si sigue en la lista; si no (periodo eliminado),
      // el primero (el más reciente); si la lista está vacía, null.
      final String? periodoInicial;
      if (listaDB.contains(periodoPorDefecto)) {
        periodoInicial = periodoPorDefecto;
      } else if (listaDB.isNotEmpty) {
        periodoInicial = listaDB.first;
      } else {
        periodoInicial = null;
      }

      if (!mounted) return;
      state = state.copyWith(
        periodosDisponibles: listaDB,
        periodoCobrado: periodoInicial,
      );
      cargarCambiosRegistrados();
    } catch (e) {
      console('Error cargarPeriodos: $e');
    }
  }

  // ACCION L: Lista unificada de números

  Future<void> cargarNumerosAsignados() async {
    state = state.copyWith(cargandoNumeros: true, clearMensajeError: true);
    try {
      final lista = await _repo.listarNumerosAsignados(
        CambiosTigoEntity(
          search: (state.search?.isNotEmpty == true) ? state.search : null,
          tipoSocio:
              (state.tipoSocioFiltro?.isNotEmpty == true)
                  ? state.tipoSocioFiltro!
                  : '',
          pagina: state.paginaNumeros,
          tamanoPagina: state.tamanoPaginaNumeros,
        ),
      );
      if (!mounted) return;
      state = state.copyWith(
        numerosAsignados: lista,
        cargandoNumeros: false,
        clearErrorNumeros: true,
      );
    } catch (e) {
      console('Error cargarNumerosAsignados: $e');
      if (!mounted) return;
      state = state.copyWith(cargandoNumeros: false, errorNumeros: e);
    }
  }

  // ACCION LC: Historial de cambios

  Future<void> cargarCambiosRegistrados() async {
    // Si el valor seleccionado es 'TODOS' o no hay nada, enviamos vacío ('') al SP
    final String filtroPeriodo =
        (state.periodoCobrado == 'TODOS' || state.periodoCobrado == null)
            ? ''
            : state.periodoCobrado!;

    state = state.copyWith(cargandoCambios: true, clearMensajeError: true);
    try {
      final lista = await _repo.listarCambiosLinea(
        CambiosTigoEntity(
          periodoCobrado:
              filtroPeriodo,
          estado:
              (state.estadoFiltro?.isNotEmpty == true)
                  ? state.estadoFiltro!
                  : '',
          pagina: state.paginaCambios,
          tamanoPagina: state.tamanoPaginaCambios,
          search:
              (state.searchCambios?.isNotEmpty == true)
                  ? state.searchCambios
                  : null,
        ),
      );
      if (!mounted) return;
      state = state.copyWith(
        cambiosRegistrados: lista,
        cargandoCambios: false,
        clearErrorCambios: true,
      );
    } catch (e) {
      console('Error cargarCambiosRegistrados: $e');
      if (!mounted) return;
      state = state.copyWith(cargandoCambios: false, errorCambios: e);
    }
  }

  // ACCION D: Destinos para dropdown

  Future<void> cargarDestinos({String? search, String? tipoSocio}) async {
    state = state.copyWith(cargandoDestinos: true);
    try {
      final lista = await _repo.listarDestinosLinea(
        CambiosTigoEntity(
          // search: null si vacío → SQL devuelve todos
          search: (search?.isNotEmpty == true) ? search : null,
          // tipoSocio: null si no hay filtro → SQL devuelve EMPLEADO + EXTERNO
          tipoSocio: (tipoSocio?.isNotEmpty == true) ? tipoSocio! : '',
        ),
      );
      if (!mounted) return;
      state = state.copyWith(
        destinosDisponibles: lista,
        cargandoDestinos: false,
      );
    } catch (e) {
      console('Error cargarDestinos: $e');
      state = state.copyWith(cargandoDestinos: false);
    }
  }

  // ACCION I/U: Registrar o actualizar cambio

  Future<bool> registrarCambio(CambiosTigoEntity entity, int audUsuario) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
      clearMensajeAdvertencia: true,
    );
    try {
      await _repo.registrarCambioLinea(entity.copyWith(audUsuario: audUsuario));
      if (!mounted) return false;

      await cargarNumerosAsignados();
      if (!mounted) return false;
      // INSERT: ir al periodo del nuevo registro. UPDATE: mantener el que el
      // usuario ya tenía seleccionado.
      final periodoDestino =
          (entity.codCambio == 0)
              ? entity
                  .periodoCobrado
              : (state.periodoCobrado ??
                  entity.periodoCobrado);

      await cargarPeriodos(periodoDestino);
      if (!mounted) return false;
      _invalidarResumen();
      state = state.copyWith(
        guardando: false,
        mensajeExito:
            entity.codCambio == 0
                ? 'Cambio registrado correctamente para el periodo ${entity.periodoCobrado}.'
                : 'Cambio actualizado correctamente.',
      );
      return true;
    } catch (e) {
      console('Error registrarCambio: $e');
      if (!mounted) return false;
      final mensaje = e.toString().replaceFirst('Exception: ', '');

      if (mensaje.toUpperCase().contains('ADVERTENCIA')) {
        await cargarNumerosAsignados();
        if (!mounted) return false;
        if (state.periodoCobrado != null) {
          await cargarCambiosRegistrados();
          if (!mounted) return false;
        }
        state = state.copyWith(guardando: false, mensajeAdvertencia: mensaje);
        return true;
      }

      state = state.copyWith(guardando: false, mensajeError: mensaje);
      return false;
    }
  }

  // ACCION U (solo motivo): el SP detecta que el cambio ya se aplicó o que su
  // periodo está ejecutado y actualiza únicamente el motivo.

  Future<bool> actualizarMotivo(
    CambiosTigoEntity cambio,
    String motivo,
    int audUsuario,
  ) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
      clearMensajeAdvertencia: true,
    );
    try {
      await _repo.registrarCambioLinea(
        CambiosTigoEntity(
          codCambio: cambio.codCambio,
          telefono: cambio.telefono,
          periodoCobrado: cambio.periodoCobrado,
          descripcion: motivo,
          audUsuario: audUsuario,
        ),
      );
      if (!mounted) return false;
      await cargarCambiosRegistrados();
      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeExito: 'Motivo del cambio de la línea ${cambio.telefono} actualizado.',
      );
      return true;
    } catch (e) {
      console('Error actualizarMotivo: $e');
      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  // ACCION E: descripción de una línea externa (tTigoSocios y, en el SP,
  // también el último período ejecutado).

  Future<bool> editarDescripcionLinea(
    CambiosTigoEntity linea,
    String descripcion,
    int audUsuario,
  ) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
      clearMensajeAdvertencia: true,
    );
    try {
      final mensaje = await _repo.editarDescripcionLinea(
        codCuenta: linea.codCuenta,
        descripcion: descripcion,
        audUsuario: audUsuario,
      );
      if (!mounted) return false;
      await cargarNumerosAsignados();
      if (!mounted) return false;
      // El detalle de la factura lee la descripción: que se recargue.
      _invalidarResumen();
      state = state.copyWith(
        guardando: false,
        mensajeExito:
            mensaje.isNotEmpty
                ? mensaje
                : 'Descripción de la línea ${linea.telefono} actualizada.',
      );
      return true;
    } catch (e) {
      console('Error editarDescripcionLinea: $e');
      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  // ACCION D: Eliminar cambio pendiente

  Future<bool> eliminarCambio(int codCambio, int audUsuario) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
    );
    try {
      await _repo.eliminarCambioLinea(
        CambiosTigoEntity(codCambio: codCambio, audUsuario: audUsuario),
      );
      await cargarNumerosAsignados();
      if (!mounted) return false;
      await cargarCambiosRegistrados();
      if (!mounted) return false;
      // Por si el periodo eliminado ya no tiene registros.
      await cargarPeriodos(state.periodoCobrado ?? 'TODOS');
      if (!mounted) return false;
      _invalidarResumen();

      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeExito: 'Cambio eliminado correctamente.',
      );
      return true;
    } catch (e) {
      console('Error eliminarCambio: $e');
      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  // ACCION A: Aplicar cambios del periodo

  Future<bool> aplicarCambios(String periodoCobrado, int audUsuario) async {
    if (periodoCobrado.isEmpty || periodoCobrado == 'TODOS') {
      state = state.copyWith(
        mensajeError:
            'Debe seleccionar un periodo específico para aplicar cambios.',
      );
      return false;
    }
    state = state.copyWith(
      aplicando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
    );
    try {
      final resultado = await _repo.aplicarCambiosLinea(
        CambiosTigoEntity(
          periodoCobrado: periodoCobrado,
          audUsuario: audUsuario,
          codCambio: 0,
        ),
      );
      if (!mounted) return false;

      await cargarNumerosAsignados();
      if (!mounted) return false;
      await cargarCambiosRegistrados();
      if (!mounted) return false;

      _invalidarResumen();

      final total = resultado.total.toInt();
      // El SP cuenta los cambios que no pudo aplicar y dice por qué falló el
      // primero; en ese caso se muestra su mensaje tal cual.
      final huboErrores = RegExp(
        r'\b[1-9]\d* error',
      ).hasMatch(resultado.mensaje);
      state = state.copyWith(
        aplicando: false,
        totalAplicados: total,
        // La pantalla ya no cuenta pendientes antes de confirmar (su lista es
        // una página filtrada), así que el "no había nada" se cuenta aquí.
        mensajeExito:
            total > 0 && !huboErrores
                ? '$total cambio(s) aplicado(s) para el periodo $periodoCobrado.'
                : null,
        mensajeAdvertencia:
            huboErrores
                ? resultado.mensaje
                : (total == 0
                    ? 'No había cambios pendientes en el periodo $periodoCobrado.'
                    : null),
      );
      return true;
    } catch (e) {
      console('Error aplicarCambios: $e');
      state = state.copyWith(
        aplicando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  // REASIGNAR NUMERO SIN ASIGNAR
  Future<bool> asignarNumeroSinAsignar(
    CambiosTigoEntity entity,
    int audUsuario,
  ) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
    );
    try {
      await _repo.reasignarNumeroSinAsignar(
        entity.copyWith(audUsuario: audUsuario),
      );
      await cargarNumerosAsignados();
      if (!mounted) return false;
      ref.invalidate(obtenerNroSinAsignar);
      _invalidarResumen();

      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeExito: 'Número ${entity.telefono} asignado correctamente.',
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        guardando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }
}

final cambiosTigoProvider =
    StateNotifierProvider.autoDispose<CambiosTigoNotifier, CambiosTigoState>(
      (ref) => CambiosTigoNotifier(ref),
    );
// Módulo: chips Tigo (pérdidas y reposiciones)

class ChipTigoState {
  // Lista principal (Acción L)
  final List<ChipTigoEntity> chipsPerdidos;

  // Filtros y Paginación (Coherente con el SP SQL)
  final String? search;
  final int pagina;
  final int tamanoPagina;
  final String? periodoFiltro;
  final List<String> periodos;

  // Banderas de UI
  final bool cargando;
  final bool guardando;

  // Mensajes de respuesta (Heavy SQL)
  final String? mensajeExito;
  final String? mensajeError;

  /// Falló el listado. Va aparte de [mensajeError] (que es de las acciones y
  /// sale como aviso) porque se muestra EN LUGAR de la lista, con Reintentar.
  final Object? errorCarga;

  ChipTigoState({
    this.chipsPerdidos = const [],
    this.search,
    this.pagina = 1,
    this.tamanoPagina = 15, // Por defecto en el SP
    this.cargando = false,
    this.guardando = false,
    this.mensajeExito,
    this.mensajeError,
    this.errorCarga,
    this.periodoFiltro,
    this.periodos = const [],
  });

  ChipTigoState copyWith({
    List<ChipTigoEntity>? chipsPerdidos,
    String? search,
    bool clearSearch = false,
    int? pagina,
    int? tamanoPagina,
    bool? cargando,
    bool? guardando,
    String? mensajeExito,
    bool clearMensajeExito = false,
    String? mensajeError,
    bool clearMensajeError = false,
    Object? errorCarga,
    bool clearErrorCarga = false,
    String? periodoFiltro,
    List<String>? periodos,
  }) {
    return ChipTigoState(
      chipsPerdidos: chipsPerdidos ?? this.chipsPerdidos,
      search: clearSearch ? null : (search ?? this.search),
      pagina: pagina ?? this.pagina,
      tamanoPagina: tamanoPagina ?? this.tamanoPagina,
      cargando: cargando ?? this.cargando,
      guardando: guardando ?? this.guardando,
      mensajeExito:
          clearMensajeExito ? null : (mensajeExito ?? this.mensajeExito),
      mensajeError:
          clearMensajeError ? null : (mensajeError ?? this.mensajeError),
      errorCarga: clearErrorCarga ? null : (errorCarga ?? this.errorCarga),
      periodoFiltro: periodoFiltro ?? this.periodoFiltro,
      periodos: periodos ?? this.periodos,
    );
  }
}

class ChipTigoNotifier extends StateNotifier<ChipTigoState> {
  final Ref ref;
  final ConsumoTigoImpl _repo = ConsumoTigoImpl();

  ChipTigoNotifier(this.ref) : super(ChipTigoState()) {
    cargarPeriodos();
    cargarChipsPerdidos();
  }

  // Filtros y Paginación
  void setSearch(String? valor) {
    state = state.copyWith(
      search: valor,
      clearSearch: valor == null || valor.isEmpty,
      pagina: 1, // Resetear a la primera página al buscar
    );
    cargarChipsPerdidos();
  }

  void setPagina(int pagina) {
    state = state.copyWith(pagina: pagina);
    cargarChipsPerdidos();
  }

  void setTamanoPagina(int value) {
    state = state.copyWith(tamanoPagina: value, pagina: 1);
    cargarChipsPerdidos();
  }

  void limpiarMensajes() {
    state = state.copyWith(clearMensajeExito: true, clearMensajeError: true);
  }

  void setPeriodo(String? periodo) {
    state = state.copyWith(periodoFiltro: periodo, pagina: 1);
    cargarChipsPerdidos();
  }

  // ACCIÓN L: Listar
  Future<void> cargarChipsPerdidos() async {
    state = state.copyWith(cargando: true, clearMensajeError: true);
    try {
      final lista = await _repo.listarChipsPerdidos(
        ChipTigoEntity(
          search: (state.search?.isNotEmpty == true) ? state.search : null,
          pagina: state.pagina,
          tamanoPagina: state.tamanoPagina,
          // Campos obligatorios del entity pero ignorados por el SP en Listado
          codLinea: 0,
          codEmpleado: 0,
          fechaSolicitud: DateTime.now(),
          telefono: '',
          nombreCompleto: '',
          descripcion: '',
          audUsuarioI: 0,
          //audFechaI: DateTime.now(),
          fila: 0,
          periodo:
              state.periodoFiltro, // Filtro adicional para el periodo cobrado
        ),
      );

      if (!mounted) return;
      state = state.copyWith(
        chipsPerdidos: lista,
        cargando: false,
        clearErrorCarga: true,
      );
    } catch (e) {
      console('Error cargarChipsPerdidos: $e');
      if (!mounted) return;
      state = state.copyWith(cargando: false, errorCarga: e);
    }
  }

  // ACCIÓN I / U: Registrar o Actualizar
  Future<bool> registrarChip(ChipTigoEntity entity, int audUsuario) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
    );
    try {
      // El repo devuelve el texto del SP (p. ej. "Registro insertado correctamente").
      final msgExito = await _repo.registrarPerdidaChip(
        entity.copyWith(audUsuarioI: audUsuario),
      );
      if (!mounted) return false;

      await cargarChipsPerdidos();
      if (!mounted) return false;
      await cargarPeriodos();
      if (!mounted) return false;
      ref.invalidate(rptPerdidaLineasProvider);

      state = state.copyWith(
        guardando: false,
        mensajeExito: msgExito,
      );
      return true;
    } catch (e) {
      console('Error registrarChip: $e');
      state = state.copyWith(
        guardando: false,
        // Limpiamos el texto "Exception: " para que el usuario solo lea el error de SQL
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  // ACCIÓN D: Eliminar
  Future<bool> eliminarChip(ChipTigoEntity entity) async {
    state = state.copyWith(
      guardando: true,
      clearMensajeError: true,
      clearMensajeExito: true,
    );
    try {
      final exito = await _repo.eliminarRegistroPerdida(entity);
      if (!mounted) return false;

      if (exito) {
        await cargarChipsPerdidos();
        if (!mounted) return false;
        ref.invalidate(rptPerdidaLineasProvider);
        state = state.copyWith(
          guardando: false,
          mensajeExito: 'Registro eliminado correctamente.',
        );
        return true;
      }
      return false;
    } catch (e) {
      console('Error eliminarChip: $e');
      state = state.copyWith(
        guardando: false,
        mensajeError: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  //ACCION A: Cargar periodos disponibles para el filtro
  Future<void> cargarPeriodos() async {
    try {
      final lista = await _repo.obtenerPeriodos();
      if (!mounted) return;
      state = state.copyWith(
        periodos: lista,
        // Sin periodoFiltro previo: el primero de la lista, o 'TODOS' si está vacía.
        periodoFiltro:
            state.periodoFiltro ?? (lista.isNotEmpty ? lista.first : 'TODOS'),
      );
    } catch (e) {
      console('Error en cargarPeriodos: $e');
    }
  }
}

// Reporte de pérdidas de líneas del periodo.
final rptPerdidaLineasProvider = FutureProvider.family<Uint8List, String>((
  ref,
  periodo,
) async {
  final repo = ref.read(consumoTigoRepositoryProvider);
  return await repo.descargarRptPerdidaLineas(periodo);
});
//provider reporte RptCambiosLineaTigo
final rptCambioLineaTigoProvider = FutureProvider.family<Uint8List, String>((
  ref,
  periodo,
) async {
  final repo = ref.read(consumoTigoRepositoryProvider);
  return await repo.descargarRptCambiosLineaTigo(periodo);
});

// Estado de ResumenDetalladoScreen: ejecutar periodo, filtros y estado de la pantalla
class ResumenDetalladoState {
  final bool ejecutando;
  final bool mostrarEjecutado; // false=preview(N), true=ejecutado(K)
  final String? empresaFiltro; // null=todas
  final String buscadorTexto; // búsqueda en árbol
  final String? mensajeExito;
  final String? mensajeError;
  final int? registrosProcesados;

  const ResumenDetalladoState({
    this.ejecutando = false,
    this.mostrarEjecutado = false,
    this.empresaFiltro = 'TODAS LAS EMPRESAS',
    this.buscadorTexto = '',
    this.mensajeExito,
    this.mensajeError,
    this.registrosProcesados,
  });

  ResumenDetalladoState copyWith({
    bool? ejecutando,
    bool? mostrarEjecutado,
    String? empresaFiltro,
    bool clearEmpresa = false,
    String? buscadorTexto,
    String? mensajeExito,
    bool clearMensajeExito = false,
    String? mensajeError,
    bool clearMensajeError = false,
    int? registrosProcesados,
  }) {
    return ResumenDetalladoState(
      ejecutando: ejecutando ?? this.ejecutando,
      mostrarEjecutado: mostrarEjecutado ?? this.mostrarEjecutado,
      empresaFiltro:
          clearEmpresa ? null : (empresaFiltro ?? this.empresaFiltro),
      buscadorTexto: buscadorTexto ?? this.buscadorTexto,
      mensajeExito:
          clearMensajeExito ? null : (mensajeExito ?? this.mensajeExito),
      mensajeError:
          clearMensajeError ? null : (mensajeError ?? this.mensajeError),
      registrosProcesados: registrosProcesados ?? this.registrosProcesados,
    );
  }
}

class ResumenDetalladoNotifier extends StateNotifier<ResumenDetalladoState> {
  final Ref ref;
  final ConsumoTigoImpl _repo = ConsumoTigoImpl();

  ResumenDetalladoNotifier(this.ref) : super(const ResumenDetalladoState());

  // Filtros
  void setEmpresa(String? empresa) =>
      state = state.copyWith(
        empresaFiltro: empresa,
        clearEmpresa: empresa == null,
      );

  void setBuscador(String texto) =>
      state = state.copyWith(buscadorTexto: texto.trim().toLowerCase());

  void setMostrarEjecutado(bool valor) =>
      state = state.copyWith(mostrarEjecutado: valor);

  void limpiarMensajes() =>
      state = state.copyWith(clearMensajeExito: true, clearMensajeError: true);

  // Ejecutar periodo (ACCION='E') — toda la lógica en SQL
  /// Llama a /ejecutarPeriodoTigo: el SP guarda tTigo_ejecutado y los
  /// anticipos en una sola transacción, con validaciones SQL.
  Future<bool> ejecutarPeriodo(String periodoCobrado, int audUsuarioI) async {
    state = state.copyWith(
      ejecutando: true,
      clearMensajeExito: true,
      clearMensajeError: true,
    );

    try {
      // Construir entity con los datos mínimos que necesita el SP
      final entity = TigoEjecutadoEntity(
        codCuenta: 0,
        corporativo: '',
        codEmpleado: 0,
        nombreCompleto: '',
        descripcion: '',
        ciNumero: '',
        empresa: null,
        periodoCobrado: periodoCobrado,
        estado: '',
        totalCobradoXCuenta: 0,
        montoCubiertoXEmpresa: 0,
        montoEmpleado: 0,
        audUsuarioI: audUsuarioI,
        fila: 0,
        codEmpleadoPadre: 0,
        items: [],
      );

      final res = await _repo.ejecutarPeriodoTigo(entity);
      if (!mounted) return false;
      // Invalidar proveedores afectados
      ref.invalidate(facturasTigoProvider);
      ref.invalidate(obtenerTigoEjecutado((null, periodoCobrado, null)));
      ref.invalidate(tigoArbolDetallado((null, periodoCobrado, null)));
      ref.invalidate(tigoListarEmpresasProvider);

      // Providers que manejan periodos disponibles.
      ref.invalidate(cambiosTigoProvider);
      ref.invalidate(chipTigoProvider);
      ref.invalidate(periodosFacturaProvider);

      state = state.copyWith(
        ejecutando: false,
        mostrarEjecutado: true,
        mensajeExito: res.resumen,
        registrosProcesados: res.idGenerado,
      );
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (!mounted) return false;
      state = state.copyWith(ejecutando: false, mensajeError: msg);
      return false;
    }
  }
}

// Con .family para que cada pantalla tenga su instancia
final resumenDetalladoProvider = StateNotifierProvider.autoDispose
    .family<ResumenDetalladoNotifier, ResumenDetalladoState, String>(
      (ref, periodoCobrado) => ResumenDetalladoNotifier(ref),
    );
