import 'dart:async';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/ubicacion_gps.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:latlong2/latlong.dart';

/// Abre [SelectorMapaFullscreen] y devuelve el punto confirmado, o `null` si
/// la persona cerró sin confirmar.
Future<LatLng?> abrirSelectorMapa(
  BuildContext context, {
  required double lat,
  required double lng,
  bool ubicacionConfirmada = true,
}) {
  return Navigator.of(context, rootNavigator: true).push<LatLng>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder:
          (_) => SelectorMapaFullscreen(
            lat: lat,
            lng: lng,
            ubicacionConfirmada: ubicacionConfirmada,
          ),
    ),
  );
}

/// Elegir una ubicación con todo el alto de la pantalla.
///
/// El pin está **fijo en el centro**: se arrastra el mapa por debajo hasta
/// dejarlo sobre el domicilio, que en un teléfono es mucho más preciso que
/// acertar un toque (el dedo tapa justo lo que se quiere marcar). Un toque
/// también sirve: centra el mapa en ese punto.
///
/// Arriba, un buscador de direcciones y zonas (OpenStreetMap Nominatim); a la
/// derecha, zoom `+` / `-` y "Mi ubicación"; abajo, "Confirmar ubicación".
class SelectorMapaFullscreen extends StatefulWidget {
  const SelectorMapaFullscreen({
    super.key,
    required this.lat,
    required this.lng,
    this.ubicacionConfirmada = true,
  });

  final double lat;
  final double lng;

  /// false si [lat]/[lng] son solo el punto de partida: el mapa abre más
  /// alejado, para ubicarse antes de acercar.
  final bool ubicacionConfirmada;

  @override
  State<SelectorMapaFullscreen> createState() => _SelectorMapaFullscreenState();
}

class _SelectorMapaFullscreenState extends State<SelectorMapaFullscreen> {
  static const double _zoomMin = 4;
  static const double _zoomMax = 18;
  static const double _zoomDetalle = 17;

  final _mapa = MapController();
  late final ValueNotifier<LatLng> _centro = ValueNotifier(
    LatLng(widget.lat, widget.lng),
  );
  bool _buscandoGps = false;

  @override
  void dispose() {
    _mapa.dispose();
    _centro.dispose();
    super.dispose();
  }

  /// El mapa puede avisar de un cambio de posición mientras se está
  /// construyendo el árbol; en ese caso el dato se publica al terminar el
  /// frame, para no marcar widgets como sucios en pleno build.
  void _alMover(LatLng centro) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centro.value = centro;
      });
      return;
    }
    _centro.value = centro;
  }

  void _irA(LatLng punto, {double? zoom}) {
    final z = zoom ?? _mapa.camera.zoom;
    _mapa.move(punto, z.clamp(_zoomMin, _zoomMax));
  }

  void _zoom(double delta) {
    final camara = _mapa.camera;
    _mapa.move(
      camara.center,
      (camara.zoom + delta).clamp(_zoomMin, _zoomMax),
    );
  }

  Future<void> _miUbicacion() async {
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
    _irA(punto, zoom: _zoomDetalle);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Cerrar sin cambiar',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Elegir ubicación'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapa,
            options: MapOptions(
              initialCenter: _centro.value,
              initialZoom: widget.ubicacionConfirmada ? 16 : 13,
              minZoom: _zoomMin,
              maxZoom: _zoomMax,
              // Sin rotación: el norte arriba siempre, que el pin fijo y el
              // buscador se lean sin sorpresas.
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              cameraConstraint: CameraConstraint.contain(
                bounds: LatLngBounds(
                  const LatLng(-90, -180),
                  const LatLng(90, 180),
                ),
              ),
              onTap: (_, punto) => _irA(punto),
              onPositionChanged: (camara, _) => _alMover(camara.center),
            ),
            children: [
              TileLayer(
                urlTemplate: AppConstants.googleMapsOpenStreetMaps,
                userAgentPackageName: 'bosque_flutter',
                tileProvider: CancellableNetworkTileProvider(),
              ),
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap'),
                alignment: Alignment.bottomLeft,
              ),
            ],
          ),

          // Pin fijo: la punta marca el centro exacto del mapa.
          const IgnorePointer(child: Center(child: _PinCentral())),

          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _BuscadorDireccion(
                  cerca: () => _centro.value,
                  onElegido: (punto) => _irA(punto, zoom: _zoomDetalle),
                ),
              ),
            ),
          ),

          Positioned(
            right: 12,
            bottom: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BotonMapa(
                  icono: Icons.add,
                  tooltip: 'Acercar',
                  onPressed: () => _zoom(1),
                ),
                const SizedBox(height: 8),
                _BotonMapa(
                  icono: Icons.remove,
                  tooltip: 'Alejar',
                  onPressed: () => _zoom(-1),
                ),
                const SizedBox(height: 16),
                _BotonMapa(
                  icono: Icons.my_location,
                  tooltip: 'Mi ubicación',
                  destacado: true,
                  cargando: _buscandoGps,
                  onPressed: _miUbicacion,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: cs.surface,
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 18, color: cs.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ValueListenableBuilder<LatLng>(
                            valueListenable: _centro,
                            builder:
                                (_, c, __) => Text(
                                  '${c.latitude.toStringAsFixed(6)}, '
                                  '${c.longitude.toStringAsFixed(6)}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Mueva el mapa hasta dejar el pin sobre el domicilio.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      icon: const Icon(Icons.check),
                      label: const Text('Confirmar ubicación'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed:
                          () => Navigator.of(context).pop(_centro.value),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El pin del centro: se desplaza hacia arriba su propia mitad para que la
/// punta, y no el medio del ícono, caiga sobre el centro del mapa.
class _PinCentral extends StatelessWidget {
  const _PinCentral();

  static const double _alto = 48;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -_alto / 2),
      child: SizedBox(
        height: _alto + 6,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Sombra bajo la punta: ancla el pin al suelo.
            Container(
              width: 12,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const Positioned(
              bottom: 3,
              child: Icon(
                Icons.location_pin,
                size: _alto,
                color: Color(0xFFD32F2F),
                shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonMapa extends StatelessWidget {
  const _BotonMapa({
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.destacado = false,
    this.cargando = false,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback onPressed;
  final bool destacado;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fondo = destacado ? cs.primary : cs.surface;
    final frente = destacado ? cs.onPrimary : cs.onSurface;
    return Material(
      color: fondo,
      elevation: 3,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: cargando ? null : onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child:
                  cargando
                      ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: frente,
                        ),
                      )
                      : Icon(icono, color: frente),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un lugar devuelto por Nominatim.
class _Lugar {
  const _Lugar(this.titulo, this.detalle, this.punto);

  final String titulo;
  final String detalle;
  final LatLng punto;

  static _Lugar? deJson(dynamic json) {
    if (json is! Map) return null;
    final lat = double.tryParse('${json['lat'] ?? ''}');
    final lon = double.tryParse('${json['lon'] ?? ''}');
    final nombre = '${json['display_name'] ?? ''}'.trim();
    if (lat == null || lon == null || nombre.isEmpty) return null;
    final corte = nombre.indexOf(',');
    return _Lugar(
      corte < 0 ? nombre : nombre.substring(0, corte).trim(),
      corte < 0 ? '' : nombre.substring(corte + 1).trim(),
      LatLng(lat, lon),
    );
  }
}

/// Buscador de direcciones y zonas sobre OpenStreetMap Nominatim.
///
/// * Es una comodidad, nunca un bloqueo: sin internet o si el servicio falla,
///   avisa en una línea y el mapa se sigue usando igual.
/// * Solo Bolivia (`countrycodes=bo`), priorizando lo cercano a lo que se
///   está viendo (`viewbox`). La validación real la hace SQL
///   (f_puntoEnBolivia en p_abm_Persona).
/// * Usa un Dio propio y sin credenciales: el token de Bosque no debe salir
///   hacia un servicio externo.
/// * Espera a que la persona deje de escribir (y pide un mínimo de letras)
///   para no saturar un servicio público que admite 1 consulta por segundo.
class _BuscadorDireccion extends StatefulWidget {
  const _BuscadorDireccion({required this.cerca, required this.onElegido});

  /// Centro actual del mapa, para priorizar resultados cercanos.
  final LatLng Function() cerca;
  final ValueChanged<LatLng> onElegido;

  @override
  State<_BuscadorDireccion> createState() => _BuscadorDireccionState();
}

class _BuscadorDireccionState extends State<_BuscadorDireccion> {
  static const _espera = Duration(milliseconds: 900);
  static const _minimoLetras = 4;

  final _texto = TextEditingController();
  final _foco = FocusNode();
  final _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.nominatimBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      // En web el navegador no deja fijar User-Agent (manda el suyo).
      headers: kIsWeb ? null : {'User-Agent': AppConstants.nominatimUserAgent},
    ),
  );
  final _cache = <String, List<_Lugar>>{};

  Timer? _reloj;
  CancelToken? _enCurso;
  List<_Lugar> _lugares = const [];
  bool _buscando = false;

  /// Línea de estado bajo el campo: sin resultados, sin conexión…
  String? _nota;

  @override
  void dispose() {
    _reloj?.cancel();
    _enCurso?.cancel();
    _dio.close(force: true);
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _alEscribir(String valor) {
    _reloj?.cancel();
    _enCurso?.cancel();
    final consulta = valor.trim();
    if (consulta.length < _minimoLetras) {
      setState(() {
        _lugares = const [];
        _buscando = false;
        _nota = null;
      });
      return;
    }
    setState(() {});
    _reloj = Timer(_espera, () => _buscar(consulta));
  }

  void _alEnviar(String valor) {
    _reloj?.cancel();
    final consulta = valor.trim();
    if (consulta.length >= 2) _buscar(consulta);
  }

  /// Solo direcciones de Bolivia (`countrycodes=bo`): p_abm_Persona rechaza
  /// una ubicación fuera del país, así que ofrecer otras no ayuda.
  Future<List<_Lugar>> _consultar(String consulta, CancelToken token) async {
    final c = widget.cerca();
    const margen = 0.35; // ~40 km alrededor de lo que se está viendo
    final respuesta = await _dio.get<dynamic>(
      '/search',
      cancelToken: token,
      queryParameters: {
        'q': consulta,
        'format': 'jsonv2',
        'limit': 6,
        'accept-language': 'es',
        'countrycodes': 'bo',
        // Sesgo (no filtro) hacia la zona visible: izq, arriba, der, abajo.
        'viewbox':
            '${c.longitude - margen},${c.latitude + margen},'
            '${c.longitude + margen},${c.latitude - margen}',
        'bounded': 0,
      },
    );
    final datos = respuesta.data;
    if (datos is! List) return const [];
    return [
      for (final j in datos)
        if (_Lugar.deJson(j) case final lugar?) lugar,
    ];
  }

  Future<void> _buscar(String consulta) async {
    final clave = consulta.toLowerCase();
    final guardado = _cache[clave];
    if (guardado != null) {
      setState(() {
        _lugares = guardado;
        _buscando = false;
        _nota = guardado.isEmpty ? _sinResultados : null;
      });
      return;
    }

    _enCurso?.cancel();
    final token = _enCurso = CancelToken();
    setState(() {
      _buscando = true;
      _nota = null;
    });
    try {
      final lugares = await _consultar(consulta, token);
      if (!mounted || token.isCancelled) return;
      _cache[clave] = lugares;
      setState(() {
        _lugares = lugares;
        _buscando = false;
        _nota = lugares.isEmpty ? _sinResultados : null;
      });
    } on DioException catch (e) {
      if (!mounted || CancelToken.isCancel(e) || token.isCancelled) return;
      console('Búsqueda de dirección sin respuesta: ${e.type}');
      setState(() {
        _lugares = const [];
        _buscando = false;
        _nota =
            'No se pudo buscar ahora. Revise su conexión; puede seguir '
            'moviendo el mapa.';
      });
    } catch (e) {
      if (!mounted || token.isCancelled) return;
      console('Búsqueda de dirección falló: $e');
      setState(() {
        _lugares = const [];
        _buscando = false;
        _nota = 'No se pudo buscar ahora. Puede seguir moviendo el mapa.';
      });
    }
  }

  static const _sinResultados =
      'Sin resultados. Pruebe con la zona o una calle cercana.';

  void _elegir(_Lugar lugar) {
    _reloj?.cancel();
    _enCurso?.cancel();
    _foco.unfocus();
    _texto.text = lugar.titulo;
    setState(() {
      _lugares = const [];
      _buscando = false;
      _nota = null;
    });
    widget.onElegido(lugar.punto);
  }

  void _limpiar() {
    _reloj?.cancel();
    _enCurso?.cancel();
    _texto.clear();
    setState(() {
      _lugares = const [];
      _buscando = false;
      _nota = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: cs.surface,
      elevation: 4,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _texto,
            focusNode: _foco,
            textInputAction: TextInputAction.search,
            onChanged: _alEscribir,
            onSubmitted: _alEnviar,
            decoration: InputDecoration(
              hintText: 'Buscar dirección o zona',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              prefixIcon: const Icon(Icons.search),
              suffixIcon:
                  _buscando
                      ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                      : _texto.text.isEmpty
                      ? null
                      : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Borrar búsqueda',
                        onPressed: _limpiar,
                      ),
            ),
          ),
          if (_lugares.isNotEmpty) ...[
            Divider(height: 1, color: cs.outlineVariant),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.36,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _lugares.length,
                separatorBuilder:
                    (_, __) => Divider(
                      height: 1,
                      indent: 52,
                      color: cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                itemBuilder: (context, i) {
                  final lugar = _lugares[i];
                  return ListTile(
                    dense: true,
                    leading: Icon(Icons.place_outlined, color: cs.primary),
                    title: Text(
                      lugar.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle:
                        lugar.detalle.isEmpty
                            ? null
                            : Text(
                              lugar.detalle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                    onTap: () => _elegir(lugar),
                  );
                },
              ),
            ),
          ] else if (_nota != null) ...[
            Divider(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Text(
                _nota!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
