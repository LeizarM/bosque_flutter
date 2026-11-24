import 'package:flutter/material.dart';

/// Muestra [imagen] a pantalla completa con zoom (pellizco / rueda). Un toque
/// la cierra. Antes este diálogo estaba copiado en la foto de perfil, la
/// galería de documentos, la lista de empleados y los documentos pendientes.
Future<void> mostrarImagenAmpliada(
  BuildContext context, {
  required Widget imagen,
  Object? heroTag,
}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black87,
    builder:
        (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTap: () => Navigator.of(ctx).pop(),
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              child:
                  heroTag == null ? imagen : Hero(tag: heroTag, child: imagen),
            ),
          ),
        ),
  );
}
