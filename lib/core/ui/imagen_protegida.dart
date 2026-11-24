/// Imagen que el backend sirve SOLO con token (documentos personales: carnet,
/// pasaporte, licencia, y la bandeja de documentos pendientes).
///
/// **Por qué no `Image.network`.** `Image.network` hace su propio GET sin
/// pasar por Dio, así que no lleva el `Authorization: Bearer` que agrega el
/// interceptor de `DioClient`. Mientras esos endpoints eran públicos daba
/// igual; desde que el backend los protege (eran accesibles sin token: CI y
/// pasaportes de cualquier empleado a quien adivinara la URL), la imagen se
/// pide con Dio como bytes y se dibuja con `Image.memory`.
///
/// La foto de perfil sigue siendo pública y puede quedarse en `Image.network`.
library;

import 'dart:typed_data';

import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class ImagenProtegida extends StatefulWidget {
  final String url;
  final BoxFit? fit;
  final double? width;
  final double? height;

  const ImagenProtegida(
    this.url, {
    super.key,
    this.fit,
    this.width,
    this.height,
  });

  /// Bytes ya descargados, por URL. La URL de los documentos lleva un
  /// parámetro de versión (`?v=` o `?ts=`), así que un archivo nuevo es una
  /// entrada nueva y no se sirve una imagen vieja.
  static final Map<String, Future<Uint8List>> _cache = {};

  static Future<Uint8List> _descargar(String url) {
    return _cache.putIfAbsent(url, () async {
      try {
        final r = await DioClient.getInstance().get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        return Uint8List.fromList(r.data ?? const []);
      } catch (e) {
        // Un fallo no queda cacheado: el próximo intento vuelve a pedirla.
        _cache.remove(url);
        rethrow;
      }
    });
  }

  @override
  State<ImagenProtegida> createState() => _ImagenProtegidaState();
}

class _ImagenProtegidaState extends State<ImagenProtegida> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = ImagenProtegida._descargar(widget.url);
  }

  @override
  void didUpdateWidget(covariant ImagenProtegida oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = ImagenProtegida._descargar(widget.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return SizedBox(
            width: widget.width,
            height: widget.height,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = snap.data;
        if (snap.hasError || bytes == null || bytes.isEmpty) {
          return SizedBox(
            width: widget.width,
            height: widget.height,
            child: Icon(Icons.broken_image, color: Colors.grey.shade400),
          );
        }
        return Image.memory(
          bytes,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          errorBuilder:
              (_, __, ___) =>
                  Icon(Icons.broken_image, color: Colors.grey.shade400),
        );
      },
    );
  }
}
