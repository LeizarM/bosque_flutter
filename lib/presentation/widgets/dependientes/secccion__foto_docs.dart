import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Tipos de documento adjunto de la ficha. [clave] es la carpeta que usa el
/// backend (en minúsculas al listar, en mayúsculas al subir).
class TipoDocumentoFicha {
  const TipoDocumentoFicha(this.clave, this.nombre, this.cantidad);

  final String clave;
  final String nombre;

  /// Imágenes que lleva: 2 = anverso y reverso, 1 = una sola foto.
  final int cantidad;

  static const todos = [
    TipoDocumentoFicha('carnet', 'Carnet de Identidad', 2),
    TipoDocumentoFicha('pasaporte', 'Pasaporte', 1),
    TipoDocumentoFicha('licencia', 'Licencia de Conducir', 2),
  ];

  /// Lado que espera el backend para la imagen número [indice].
  String lado(int indice) =>
      cantidad == 1 ? 'foto' : (indice == 0 ? 'anverso' : 'reverso');

  String etiqueta(int indice) =>
      cantidad == 1 ? 'Foto' : (indice == 0 ? 'Anverso' : 'Reverso');
}

/// Formulario modal para subir las imágenes de un documento. Quedan
/// pendientes hasta que RRHH las apruebe.
class SubirDocumentoFicha extends ConsumerStatefulWidget {
  const SubirDocumentoFicha({
    super.key,
    required this.codEmpleado,
    required this.tipo,
  });

  final int codEmpleado;
  final TipoDocumentoFicha tipo;

  @override
  ConsumerState<SubirDocumentoFicha> createState() =>
      _SubirDocumentoFichaState();
}

class _SubirDocumentoFichaState extends ConsumerState<SubirDocumentoFicha> {
  final _picker = ImagePicker();
  List<XFile> _imagenes = [];

  TipoDocumentoFicha get _tipo => widget.tipo;

  bool get _esMovil {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.android || p == TargetPlatform.iOS;
  }

  Future<void> _elegir({bool camara = false}) async {
    var elegidas = <XFile>[];
    if (camara) {
      for (var i = 0; i < _tipo.cantidad; i++) {
        final foto = await _picker.pickImage(source: ImageSource.camera);
        if (foto == null) break;
        elegidas.add(foto);
      }
    } else if (_tipo.cantidad == 1) {
      final img = await _picker.pickImage(source: ImageSource.gallery);
      if (img != null) elegidas = [img];
    } else {
      elegidas = (await _picker.pickMultiImage()).take(_tipo.cantidad).toList();
    }
    if (elegidas.isNotEmpty && mounted) setState(() => _imagenes = elegidas);
  }

  Future<void> _subir() async {
    if (_imagenes.length < _tipo.cantidad) {
      avisar(
        context,
        'Seleccione ${_tipo.cantidad} imágenes para este documento.',
        esError: true,
      );
      return;
    }
    await guardarFormularioFicha(
      ref: ref,
      context: context,
      operation: () async {
        for (var i = 0; i < _imagenes.length; i++) {
          final bytes = await _imagenes[i].readAsBytes();
          await ref.read(
            subirFotoDocProvider((
              widget.codEmpleado,
              _tipo.clave.toUpperCase(),
              bytes,
              _tipo.lado(i),
            )).future,
          );
        }
      },
      providersToInvalidate: [
        todosLosDocumentosProvider(widget.codEmpleado),
        documentosPendientesProvider,
      ],
      successMessage:
          'Imágenes de ${_tipo.nombre} subidas correctamente. '
          'Espere aprobación.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FichaDialogWrapper(
      title: 'Subir ${_tipo.nombre}',
      maxWidth: 480,
      textoGuardar: 'Subir',
      onCancelar: () => Navigator.of(context).pop(),
      onGuardar: _imagenes.isEmpty ? null : _subir,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: cs.primary, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _tipo.cantidad == 2
                      ? 'Seleccione 2 imágenes: anverso y reverso.'
                      : 'Seleccione la imagen del documento.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Elegir de la galería'),
                  onPressed: _elegir,
                ),
              ),
              if (_esMovil) ...[
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: const Icon(Icons.camera_alt),
                  tooltip: 'Tomar foto',
                  onPressed: () => _elegir(camara: true),
                ),
              ],
            ],
          ),
          for (var i = 0; i < _imagenes.length; i++) ...[
            const SizedBox(height: 12),
            _VistaPrevia(
              archivo: _imagenes[i],
              etiqueta: _tipo.etiqueta(i),
              onQuitar: () => setState(() => _imagenes.removeAt(i)),
            ),
          ],
        ],
      ),
    );
  }
}

class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({
    required this.archivo,
    required this.etiqueta,
    required this.onQuitar,
  });

  final XFile archivo;
  final String etiqueta;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: FutureBuilder<Uint8List>(
            future: archivo.readAsBytes(),
            builder:
                (context, snap) =>
                    snap.hasData
                        ? Image.memory(
                          snap.data!,
                          width: 96,
                          height: 72,
                          fit: BoxFit.cover,
                        )
                        : const SizedBox(
                          width: 96,
                          height: 72,
                          child: Center(child: CircularProgressIndicator()),
                        ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(etiqueta)),
        IconButton(
          icon: const Icon(Icons.cancel, color: Colors.red),
          tooltip: 'Quitar',
          onPressed: onQuitar,
        ),
      ],
    );
  }
}
