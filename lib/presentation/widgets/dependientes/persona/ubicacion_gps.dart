import 'dart:async';

import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Resultado de pedir la posición del dispositivo: o el [punto], o un
/// [problema] ya redactado para mostrárselo a la persona tal cual.
class ResultadoGps {
  const ResultadoGps.ok(LatLng this.punto) : problema = null;
  const ResultadoGps.fallo(String this.problema) : punto = null;

  final LatLng? punto;
  final String? problema;
}

/// Posición actual del dispositivo, pidiendo el permiso si hace falta.
///
/// Nunca lanza: GPS apagado, permiso negado, navegador sin geolocalización o
/// una espera demasiado larga vuelven como [ResultadoGps.fallo], siempre con
/// la salida a mano (elegir el punto en el mapa).
Future<ResultadoGps> ubicacionActual() async {
  const alternativa = 'Puede elegir el punto directamente en el mapa.';
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const ResultadoGps.fallo(
        'La ubicación del dispositivo está apagada. Enciéndala e intente de '
        'nuevo. $alternativa',
      );
    }

    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      return const ResultadoGps.fallo(
        'No se concedió el permiso de ubicación. $alternativa',
      );
    }
    if (permiso == LocationPermission.deniedForever) {
      return const ResultadoGps.fallo(
        'El permiso de ubicación está bloqueado para esta aplicación. '
        'Habilítelo en los ajustes del dispositivo o del navegador. '
        '$alternativa',
      );
    }

    final posicion = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return ResultadoGps.ok(LatLng(posicion.latitude, posicion.longitude));
  } on TimeoutException {
    return const ResultadoGps.fallo(
      'No se pudo obtener su ubicación a tiempo. Intente de nuevo en un lugar '
      'abierto. $alternativa',
    );
  } catch (e) {
    console('Error al obtener la ubicación actual: $e');
    return const ResultadoGps.fallo(
      'La ubicación no está disponible en este dispositivo. $alternativa',
    );
  }
}
