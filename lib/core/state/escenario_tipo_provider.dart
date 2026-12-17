import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/propuesta_tipo_provider.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/core/utils/pdf_escenario_tipo.dart';
import 'package:bosque_flutter/core/utils/pdf_service.dart';
import 'package:bosque_flutter/domain/entities/costo_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/domain/repositories/precios_repository.dart';

// Escenario de tipos (Ventas). El repositorio es el de precios
// (preciosRepositoryProvider). Todo es autoDispose: una visita no deja su
// escenario elegido a la siguiente.

/// Nombre del escenario que se mira. Vacio es "Sin cambios (real)": el backend
/// devuelve lo real igual en las dos columnas.
final escenarioNombreProvider = StateProvider.autoDispose<String>((ref) => '');

/// Escenarios escritos en pantalla que todavia no tienen ningun cambio. El
/// backend solo guarda un escenario cuando lleva su primer cambio.
final escenariosNuevosProvider = StateProvider.autoDispose<List<String>>(
  (ref) => const [],
);

/// Los escenarios del usuario con sus cambios.
final escenariosTipoProvider =
    FutureProvider.autoDispose<List<EscenarioResumenEntity>>(
      (ref) => ref.watch(preciosRepositoryProvider).obtenerEscenariosTipo(),
    );

/// Estado de la foto de costos de SAP.
final corteCostosProvider = FutureProvider.autoDispose<CorteCostosEntity?>(
  (ref) => ref.watch(preciosRepositoryProvider).obtenerCorteCostos(),
);

/// Gramajes de los grupos que se separan por tipo, con el tipo del escenario.
final escenarioGramajesProvider =
    FutureProvider.autoDispose<List<EscenarioGramajeEntity>>((ref) {
      final nombre = ref.watch(escenarioNombreProvider);
      return ref
          .watch(preciosRepositoryProvider)
          .obtenerGramajesEscenario(nombre);
    });

/// Costo promedio por grupo y tipo, real contra escenario.
final escenarioResultadoProvider =
    FutureProvider.autoDispose<List<EscenarioResultadoEntity>>((ref) {
      final nombre = ref.watch(escenarioNombreProvider);
      return ref
          .watch(preciosRepositoryProvider)
          .obtenerResultadoEscenario(nombre);
    });

/// El reporte de articulos (~1100 filas): se filtra y pagina en el cliente.
final escenarioArticulosProvider =
    FutureProvider.autoDispose<List<EscenarioArticuloEntity>>((ref) async {
      final nombre = ref.watch(escenarioNombreProvider);
      final lista = await ref
          .watch(preciosRepositoryProvider)
          .obtenerArticulosEscenario(nombre: nombre);
      // Orden natural (grupo, familia, codigo): "A2" antes que "A10". Se hace
      // una vez por lectura y no en cada fotograma.
      return [...lista]..sort((a, b) {
        final g = compararNatural(a.grpFam, b.grpFam);
        if (g != 0) return g;
        final f = a.codigoFamilia.compareTo(b.codigoFamilia);
        return f != 0 ? f : compararNatural(a.codArticulo, b.codArticulo);
      });
    });

/// Filtros del reporte de articulos que se ven en pantalla. Viven aqui y no en
/// el bloque porque el boton "Exportar PDF" los imprime en el encabezado.
final escenarioFiltroGrupoProvider = StateProvider.autoDispose<String>(
  (ref) => '',
);
final escenarioFiltroBusquedaProvider = StateProvider.autoDispose<String>(
  (ref) => '',
);

/// Arma el PDF del reporte y se lo entrega a quien usa la app (descarga en
/// web, vista previa en las demas plataformas). Es un provider para que las
/// pruebas lo cambien por uno que solo anote lo que recibe.
final entregaPdfEscenarioProvider =
    Provider<Future<void> Function(DatosPdfEscenario datos)>(
      (ref) =>
          (datos) async => PdfService.entregarPdf(
            await generarPdfEscenario(datos),
            'escenario_tipos_${DateTime.now().millisecondsSinceEpoch}',
          ),
    );

/// Clave de los articulos de un gramaje: record, que se compara por valor.
typedef ClaveArticulosGramaje =
    ({String nombre, BigInt idGrpFamiliaSap, double gramaje});

/// Los articulos de un gramaje, para el dialogo de la tabla de gramajes.
final escenarioArticulosGramajeProvider = FutureProvider.autoDispose
    .family<List<EscenarioArticuloGramajeEntity>, ClaveArticulosGramaje>((
      ref,
      clave,
    ) async {
      final lista = await ref
          .watch(preciosRepositoryProvider)
          .obtenerArticulosGramajeEscenario(
            nombre: clave.nombre,
            idGrpFamiliaSap: clave.idGrpFamiliaSap,
            gramaje: clave.gramaje,
          );
      // Orden natural por codigo: "A2" antes que "A10".
      return [...lista]
        ..sort((a, b) => compararNatural(a.codArticulo, b.codArticulo));
    });

/// Lo que esta en vuelo y el ultimo error de negocio. El error se queda hasta
/// que se descarta o se hace otra accion: un snackbar se iria antes de leerlo.
@immutable
class EstadoEscenario {
  const EstadoEscenario({
    this.ocupado = false,
    this.actualizandoCostos = false,
    this.error,
  });

  /// Hay un cambio de gramaje o un borrado en vuelo.
  final bool ocupado;

  /// La foto de costos se esta refrescando desde SAP (puede tardar minutos).
  final bool actualizandoCostos;
  final String? error;

  EstadoEscenario copiar({
    bool? ocupado,
    bool? actualizandoCostos,
    String? Function()? error,
  }) => EstadoEscenario(
    ocupado: ocupado ?? this.ocupado,
    actualizandoCostos: actualizandoCostos ?? this.actualizandoCostos,
    error: error == null ? this.error : error(),
  );
}

/// Las escrituras del escenario. Cada metodo devuelve true si salio bien; si
/// no, deja el mensaje en [EstadoEscenario.error] y devuelve false.
class EscenarioAcciones extends StateNotifier<EstadoEscenario> {
  EscenarioAcciones(this._ref) : super(const EstadoEscenario());

  final Ref _ref;

  String get _nombre => _ref.read(escenarioNombreProvider);

  void descartarError() => state = state.copiar(error: () => null);

  /// Lo que cambia con el escenario: gramajes, resultado, reporte y a quien afecta.
  void _refrescarEscenario() {
    _ref.invalidate(cruceEscenarioProvider);
    _ref.invalidate(escenarioGramajesProvider);
    _ref.invalidate(escenarioResultadoProvider);
    _ref.invalidate(escenarioArticulosProvider);
    _ref.invalidate(escenariosTipoProvider);
  }

  Future<bool> _ejecutar(Future<Object?> Function() accion) async {
    // El enter de un teclado llega aunque el control este apagado.
    if (state.ocupado) return false;
    state = state.copiar(ocupado: true, error: () => null);
    try {
      await accion();
      if (!mounted) return true;
      _refrescarEscenario();
      state = state.copiar(ocupado: false);
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copiar(ocupado: false, error: () => textoParaUsuario(e));
      }
      return false;
    }
  }

  PreciosRepository get _repo => _ref.read(preciosRepositoryProvider);

  /// Pone el gramaje en otro tipo dentro del escenario.
  Future<bool> poner({
    required BigInt idGrpFamiliaSap,
    required double gramaje,
    required BigInt idTipo,
  }) => _ejecutar(
    () => _repo.ponerGramajeEscenario(
      nombre: _nombre,
      idGrpFamiliaSap: idGrpFamiliaSap,
      gramaje: gramaje,
      idTipo: idTipo,
    ),
  );

  /// Devuelve el gramaje a su tipo real.
  Future<bool> volver({
    required BigInt idGrpFamiliaSap,
    required double gramaje,
  }) => _ejecutar(
    () => _repo.volverGramajeEscenario(
      nombre: _nombre,
      idGrpFamiliaSap: idGrpFamiliaSap,
      gramaje: gramaje,
    ),
  );

  /// Borra el escenario que se mira y vuelve a "Sin cambios".
  Future<bool> borrar() async {
    final nombre = _nombre;
    final ok = await _ejecutar(() => _repo.borrarEscenario(nombre));
    if (ok && mounted) {
      _ref.read(escenarioNombreProvider.notifier).state = '';
      _ref
          .read(escenariosNuevosProvider.notifier)
          .update(
            (l) => [
              for (final n in l)
                if (n != nombre) n,
            ],
          );
    }
    return ok;
  }

  /// Refresca la foto de costos. No bloquea lo demas: la pantalla sigue
  /// usable mientras SAP responde.
  Future<bool> actualizarCostos() async {
    if (state.actualizandoCostos) return false;
    state = state.copiar(actualizandoCostos: true, error: () => null);
    try {
      await _repo.actualizarCostosSap();
      if (!mounted) return true;
      _ref.invalidate(corteCostosProvider);
      _refrescarEscenario();
      state = state.copiar(actualizandoCostos: false);
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copiar(
          actualizandoCostos: false,
          error: () => textoParaUsuario(e),
        );
      }
      return false;
    }
  }
}

final escenarioAccionesProvider =
    StateNotifierProvider.autoDispose<EscenarioAcciones, EstadoEscenario>(
      (ref) => EscenarioAcciones(ref),
    );
