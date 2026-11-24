import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/map_viewer.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/selector_mapa_fullscreen.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/ubicacion_gps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

/// Ubicación GPS del domicilio dentro de un formulario.
///
/// Aquí NO hay un mapa que se pueda arrastrar: un mapa chico metido en un
/// formulario pelea con el scroll vertical y en un teléfono no deja marcar
/// con precisión. Lo que se ve es una **vista previa** (el pin sobre un mapa
/// quieto y las coordenadas, o "Sin ubicación confirmada") y dos acciones:
///
///  * **Elegir en mapa**: abre [SelectorMapaFullscreen] con buscador.
///  * **Mi ubicación actual**: toma el GPS del dispositivo.
class SelectorUbicacionMapa extends ConsumerStatefulWidget {
  const SelectorUbicacionMapa({
    super.key,
    required this.lat,
    required this.lng,
    required this.onChanged,
  });

  final double lat;
  final double lng;
  final ValueChanged<LatLng> onChanged;

  @override
  ConsumerState<SelectorUbicacionMapa> createState() =>
      _SelectorUbicacionMapaState();
}

class _SelectorUbicacionMapaState extends ConsumerState<SelectorUbicacionMapa> {
  final _mapa = MapController();
  bool _buscandoGps = false;

  /// ¿Las coordenadas ya no son el punto "sin ubicación" que manda el
  /// servidor? Solo decide cómo se DIBUJA la vista previa; si la ubicación es
  /// válida lo dice el servidor (alerta `UBICACION` de la completitud).
  bool get _confirmada {
    final def = ref.read(puntoGpsPorDefectoProvider);
    return (widget.lat - def.lat).abs() >= 0.0001 ||
        (widget.lng - def.lng).abs() >= 0.0001;
  }

  @override
  void didUpdateWidget(covariant SelectorUbicacionMapa oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_confirmada &&
        (oldWidget.lat != widget.lat || oldWidget.lng != widget.lng)) {
      // La vista previa puede no estar montada todavía (venía sin ubicación).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          _mapa.move(LatLng(widget.lat, widget.lng), 16);
        } catch (_) {
          // El mapa aún no se dibujó: arrancará ya centrado en el punto.
        }
      });
    }
  }

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  Future<void> _elegirEnMapa() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final punto = await abrirSelectorMapa(
      context,
      lat: widget.lat,
      lng: widget.lng,
      ubicacionConfirmada: _confirmada,
    );
    if (punto != null && mounted) widget.onChanged(punto);
  }

  Future<void> _usarGps() async {
    if (_buscandoGps) return;
    setState(() => _buscandoGps = true);
    final resultado = await ubicacionActual();
    if (!mounted) return;
    setState(() => _buscandoGps = false);
    final punto = resultado.punto;
    if (punto == null) {
      mostrarAviso(context, resultado.problema!, tono: TonoAviso.aviso);
      return;
    }
    widget.onChanged(punto);
    avisar(
      context,
      'Se tomó su ubicación actual. Puede afinarla con "Elegir en mapa".',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    ref.watch(puntoGpsPorDefectoProvider);
    final confirmada = _confirmada;

    final elegir = FilledButton.tonalIcon(
      onPressed: _elegirEnMapa,
      icon: const Icon(Icons.map_outlined, size: 18),
      label: const Text('Elegir en mapa'),
    );
    final gps = OutlinedButton.icon(
      onPressed: _buscandoGps ? null : _usarGps,
      icon:
          _buscandoGps
              ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
              : const Icon(Icons.my_location, size: 18),
      label: const Text('Mi ubicación actual'),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (confirmada)
            // Mapa quieto: no recibe gestos (el scroll del formulario pasa de
            // largo) y un toque abre el selector a pantalla completa.
            Stack(
              children: [
                IgnorePointer(
                  child: MapViewer(
                    mapController: _mapa,
                    latitude: widget.lat,
                    longitude: widget.lng,
                    height: 132,
                    zoom: 16,
                  ),
                ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: _elegirEnMapa),
                  ),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color:
                            confirmada
                                ? cs.primaryContainer
                                : cs.tertiaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        confirmada
                            ? Icons.location_on
                            : Icons.location_off_outlined,
                        size: 20,
                        color:
                            confirmada
                                ? cs.onPrimaryContainer
                                : cs.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            confirmada
                                ? 'Ubicación marcada'
                                : 'Sin ubicación confirmada',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            confirmada
                                ? '${widget.lat.toStringAsFixed(6)}, '
                                    '${widget.lng.toStringAsFixed(6)}'
                                : 'Marque el domicilio en el mapa o use la '
                                    'ubicación de este dispositivo.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, c) {
                    // En un teléfono angosto los dos botones no caben lado a
                    // lado sin cortar el texto: van apilados a ancho completo.
                    if (c.maxWidth < 400) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [elegir, const SizedBox(height: 8), gps],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: elegir),
                        const SizedBox(width: 10),
                        Expanded(child: gps),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
