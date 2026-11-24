import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_imagen_ampliada.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Foto de perfil del empleado. Con [habilitarEdicion] permite elegir o tomar
/// una foto nueva, que queda pendiente hasta que RRHH la apruebe.
class SeccionFoto extends ConsumerStatefulWidget {
  const SeccionFoto({
    super.key,
    required this.codEmpleado,
    required this.habilitarEdicion,
  });

  final int codEmpleado;
  final bool habilitarEdicion;

  @override
  ConsumerState<SeccionFoto> createState() => _SeccionFotoState();
}

class _SeccionFotoState extends ConsumerState<SeccionFoto> {
  /// Imagen elegida y todavía no subida.
  Uint8List? _nueva;

  String get _heroTag => 'empleado-imagen-${widget.codEmpleado}';

  String _url(int version) =>
      '${AppConstants.baseUrl}${AppConstants.getImageUrl}/'
      '${widget.codEmpleado}.jpg?v=$version';

  bool get _esMovil {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.android || p == TargetPlatform.iOS;
  }

  Future<void> _elegir(ImageSource origen) async {
    try {
      final imagen = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (imagen == null) return;
      final bytes = await imagen.readAsBytes();
      if (mounted) setState(() => _nueva = bytes);
    } catch (e) {
      if (mounted) {
        avisar(context, 'No se pudo obtener la imagen.', esError: true);
      }
      console('Error al elegir imagen: $e');
    }
  }

  /// Sube la foto. Queda pendiente de aprobación, así que NO se incrementa
  /// imageVersionProvider: la foto visible sigue siendo la anterior.
  Future<void> _subir() async {
    final bytes = _nueva;
    if (bytes == null) return;
    final ok = await executeABM(
      ref: ref,
      context: context,
      operation:
          () => ref.read(subirFotoProvider((widget.codEmpleado, bytes)).future),
      providersToInvalidate: [documentosPendientesProvider],
      successMessage: 'Imagen subida correctamente, espere aprobación.',
    );
    if (ok && mounted) setState(() => _nueva = null);
  }

  @override
  Widget build(BuildContext context) {
    final url = _url(ref.watch(imageVersionProvider));
    final nueva = _nueva;
    final editar = widget.habilitarEdicion;
    // Si falta la foto aprobada lo decide el servidor (alerta FOTO_PERFIL de
    // f_fichaAlertas, que solo le llega al dueño de la ficha).
    final faltaFoto = ref
        .watch(fichaCompletitudProvider(widget.codEmpleado))
        .valueOrNull
        ?.codigo('FOTO_PERFIL');

    return FichaTarjeta(
      titulo: 'Foto de perfil',
      icono: Icons.photo_camera_outlined,
      child: Column(
        children: [
          if (faltaFoto != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NotaDelDato(
                texto: faltaFoto.mensaje,
                tono: faltaFoto.esError ? TonoNota.error : TonoNota.aviso,
                icono: Icons.photo_camera_outlined,
              ),
            ),
          LayoutBuilder(
            builder: (context, c) {
              final lado = c.maxWidth.clamp(120.0, 260.0);
              return SizedBox(
                width: lado,
                height: lado,
                child: Stack(
                  children: [
                    Hero(
                      tag: _heroTag,
                      child: GestureDetector(
                        onTap:
                            () => mostrarImagenAmpliada(
                              context,
                              heroTag: _heroTag,
                              imagen:
                                  nueva != null
                                      ? Image.memory(nueva, fit: BoxFit.contain)
                                      : Image.network(url, fit: BoxFit.contain),
                            ),
                        child: CircleAvatar(
                          radius: lado / 2,
                          backgroundImage:
                              nueva != null
                                  ? MemoryImage(nueva)
                                  : NetworkImage(url) as ImageProvider,
                          onBackgroundImageError: (_, __) {},
                        ),
                      ),
                    ),
                    if (editar && nueva != null)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Row(
                          children: [
                            _BotonCircular(
                              icon: Icons.check,
                              color: Colors.green,
                              tooltip: 'Guardar',
                              onPressed: _subir,
                            ),
                            const SizedBox(width: 8),
                            _BotonCircular(
                              icon: Icons.close,
                              color: Colors.red,
                              tooltip: 'Cancelar',
                              onPressed: () => setState(() => _nueva = null),
                            ),
                          ],
                        ),
                      ),
                    if (editar)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Row(
                          children: [
                            _BotonCircular(
                              icon: Icons.photo_library,
                              color: FichaPaleta.of(context).icono,
                              tooltip: 'Seleccionar de galería',
                              onPressed: () => _elegir(ImageSource.gallery),
                            ),
                            if (_esMovil) ...[
                              const SizedBox(width: 8),
                              _BotonCircular(
                                icon: Icons.camera_alt,
                                color: Colors.deepPurple,
                                tooltip: 'Tomar foto',
                                onPressed: () => _elegir(ImageSource.camera),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BotonCircular extends StatelessWidget {
  const _BotonCircular({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 3,
        shadowColor: Colors.black45,
      ),
    );
  }
}
