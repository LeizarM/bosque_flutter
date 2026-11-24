import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/map_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mapa de solo lectura con la ubicación de una persona y el botón "Ver en
/// Google Maps". Es dueño de su [MapController] (antes cada pantalla llevaba un
/// mapa de controladores, o uno estático compartido) y recentra el mapa cuando
/// cambian las coordenadas.
class FichaUbicacionMapa extends ConsumerStatefulWidget {
  const FichaUbicacionMapa({
    super.key,
    required this.lat,
    required this.lng,
    this.alto = 220,
  });

  final double? lat;
  final double? lng;
  final double alto;

  @override
  ConsumerState<FichaUbicacionMapa> createState() =>
      _FichaUbicacionMapaState();
}

class _FichaUbicacionMapaState extends ConsumerState<FichaUbicacionMapa> {
  final _mapController = MapController();

  /// Sin coordenadas se centra en el punto por defecto del servidor.
  double get _lat => widget.lat ?? ref.read(puntoGpsPorDefectoProvider).lat;
  double get _lng => widget.lng ?? ref.read(puntoGpsPorDefectoProvider).lng;
  bool get _tieneUbicacion => widget.lat != null && widget.lng != null;

  @override
  void didUpdateWidget(covariant FichaUbicacionMapa oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lat != widget.lat || oldWidget.lng != widget.lng) {
      _mapController.move(LatLng(_lat, _lng), 13.0);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _abrirGoogleMaps() async {
    final uri = Uri.parse(
      '${AppConstants.googleMapsSearchBaseUrl}=${widget.lat},${widget.lng}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(puntoGpsPorDefectoProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: MapViewer(
            mapController: _mapController,
            latitude: _lat,
            longitude: _lng,
            height: widget.alto,
            isInteractive: true,
          ),
        ),
        if (_tieneUbicacion)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
              onPressed: _abrirGoogleMaps,
              icon: const Icon(Icons.map),
              label: const Text('Ver en Google Maps'),
            ),
          ),
      ],
    );
  }
}
