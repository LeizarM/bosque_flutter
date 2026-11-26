import 'package:bosque_flutter/core/state/articulo_ciudad_provider.dart';
import 'package:bosque_flutter/core/state/ventas_ciudades_provider.dart';
import 'package:bosque_flutter/domain/entities/tipo_cambio_comision_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Vista elegida en la pestaña Precios: `false` = por unidad (Bs), `true` = por
/// tonelada (USD). Se recuerda entre artículos mientras la app esté abierta.
final precioPorToneladaProvider = StateProvider<bool>((ref) => false);

/// TC del día de SAP para el precio por tonelada en USD. `null` = SAP sin
/// cotización. `autoDispose`: se pide al abrir la hoja de detalle. Observa el
/// contador de refresco como el resto de Ventas, para no quedar en caché.
final tipoCambioVentaProvider =
    FutureProvider.autoDispose<TipoCambioComisionEntity?>((ref) {
      ref.watch(articulosCiudadRefreshProvider);
      return ref.watch(ventasCiudadesRepositoryProvider).tipoCambioDia();
    });
