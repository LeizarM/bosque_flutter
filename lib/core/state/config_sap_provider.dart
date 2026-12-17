import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/domain/entities/config_sap_entity.dart';

// Configuracion del cambio de tipo en SAP (tpr_configSap): el ambiente donde se
// escribe y el campo del Service Layer. El repositorio es el de precios.

/// La configuracion tal como la devuelve el servidor.
final configSapProvider = FutureProvider.autoDispose<List<ConfigSapEntity>>(
  (ref) => ref.watch(preciosRepositoryProvider).obtenerConfigSap(),
);

/// Lo que dicen los textos de la app sobre en que SAP se escribe.
@immutable
class AmbienteSap {
  const AmbienteSap({required this.nombre, required this.confirmado});

  /// PRUEBA o PRODUCCION.
  final String nombre;

  /// El servidor dijo cual es. Falso mientras carga, si fallo la carga o si no
  /// mando el dato: en esos casos se asume PRODUCCION, lo mas cauto.
  final bool confirmado;

  bool get esProduccion => nombre != ConfigSapEntity.ambientePrueba;

  /// «SAP REAL» o «SAP de PRUEBA»: como se nombra en los avisos.
  String get textoSap => esProduccion ? 'SAP REAL' : 'SAP de PRUEBA';

  /// Las tres empresas donde se escribe, para los avisos.
  static const String empresas = 'IMPEXPAP, ESPPAPEL y PRODUCTIVA PAPEL';

  /// «SAP (PRUEBA)» / «SAP (PRODUCCION)».
  String get textoCorto => 'SAP ($nombre)';
}

/// El ambiente vigente. Sin dato (cargando, error o clave ausente) asume
/// PRODUCCION: es el texto de mas cuidado.
final ambienteSapProvider = Provider.autoDispose<AmbienteSap>((ref) {
  final lista = ref.watch(configSapProvider).valueOrNull;
  final valor =
      (lista ?? const <ConfigSapEntity>[])
          .where((c) => c.clave == ConfigSapEntity.claveAmbiente)
          .map((c) => c.valor.trim().toUpperCase())
          .firstOrNull;
  if (valor == ConfigSapEntity.ambientePrueba ||
      valor == ConfigSapEntity.ambienteProduccion) {
    return AmbienteSap(nombre: valor!, confirmado: true);
  }
  return const AmbienteSap(
    nombre: ConfigSapEntity.ambienteProduccion,
    confirmado: false,
  );
});

/// El usuario es administrador (ROLE_ADM): puede editar la configuracion.
final esAdministradorProvider = Provider<bool>(
  (ref) => ref.watch(userProvider)?.tipoUsuario == 'ROLE_ADM',
);

/// Lo que esta en vuelo al guardar y el error del servidor (se queda visible
/// hasta descartarlo).
@immutable
class EstadoConfigSap {
  const EstadoConfigSap({this.guardando, this.error});

  /// La clave que se esta guardando.
  final String? guardando;
  final String? error;
}

class ConfigSapAcciones extends StateNotifier<EstadoConfigSap> {
  ConfigSapAcciones(this._ref) : super(const EstadoConfigSap());

  final Ref _ref;

  void descartarError() => state = const EstadoConfigSap();

  /// Guarda un valor. Devuelve true si el servidor lo acepto; si no, deja el
  /// mensaje (400 o 403) en [EstadoConfigSap.error].
  Future<bool> guardar({required String clave, required String valor}) async {
    if (state.guardando != null) return false;
    state = EstadoConfigSap(guardando: clave);
    try {
      await _ref
          .read(preciosRepositoryProvider)
          .guardarConfigSap(clave: clave, valor: valor);
      if (!mounted) return true;
      _ref.invalidate(configSapProvider);
      state = const EstadoConfigSap();
      return true;
    } catch (e) {
      if (mounted) state = EstadoConfigSap(error: textoParaUsuario(e));
      return false;
    }
  }
}

final configSapAccionesProvider =
    StateNotifierProvider.autoDispose<ConfigSapAcciones, EstadoConfigSap>(
      (ref) => ConfigSapAcciones(ref),
    );
