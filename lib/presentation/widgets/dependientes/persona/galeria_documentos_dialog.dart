import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/imagen_protegida.dart';
import 'package:bosque_flutter/core/utils/banner_personalizado.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/secccion__foto_docs.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_imagen_ampliada.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Abre la galería de documentos adjuntos del empleado. Si en ella se elige
/// "subir" un tipo de documento, la galería se cierra y se abre el formulario
/// de subida ([SubirDocumentoFicha]).
Future<void> mostrarGaleriaDocumentos(
  BuildContext context, {
  required int codEmpleado,
}) async {
  final tipo = await showFichaFormDialog<TipoDocumentoFicha>(
    context: context,
    builder: (_) => GaleriaDocumentosDialog(codEmpleado: codEmpleado),
  );
  if (tipo == null || !context.mounted) return;
  await showFichaFormDialog(
    context: context,
    builder: (_) => SubirDocumentoFicha(codEmpleado: codEmpleado, tipo: tipo),
  );
}

/// Carnet, pasaporte y licencia aprobados del empleado, con zoom y acceso a
/// subir o reemplazar cada uno. Devuelve (pop) el tipo que se quiere subir.
class GaleriaDocumentosDialog extends ConsumerWidget {
  const GaleriaDocumentosDialog({super.key, required this.codEmpleado});

  final int codEmpleado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(todosLosDocumentosProvider(codEmpleado));
    // Regla "chofer sin licencia": la decide el servidor (CHOFER_LICENCIA).
    final alerta = ref
        .watch(fichaCompletitudProvider(codEmpleado))
        .valueOrNull
        ?.codigo('CHOFER_LICENCIA');

    return FichaDialogWrapper(
      title: 'Documentos adjuntos',
      maxWidth: 560,
      onCancelar: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (alerta != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BannerCustom(
                message: alerta.mensaje,
                color: alerta.esError ? Colors.red : Colors.orange,
                icon: Icons.warning,
                maxLines: 3,
              ),
            ),
          docs.when(
            loading:
                () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
            error:
                (e, _) => MensajeError(
                  error: e,
                  compacto: true,
                  onReintentar:
                      () => ref.invalidate(
                        todosLosDocumentosProvider(codEmpleado),
                      ),
                ),
            data:
                (mapa) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final tipo in TipoDocumentoFicha.todos)
                      _BloqueDocumento(
                        codEmpleado: codEmpleado,
                        tipo: tipo,
                        archivos: mapa[tipo.clave] ?? const [],
                      ),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}

class _BloqueDocumento extends ConsumerWidget {
  const _BloqueDocumento({
    required this.codEmpleado,
    required this.tipo,
    required this.archivos,
  });

  final int codEmpleado;
  final TipoDocumentoFicha tipo;
  final List<String> archivos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paleta = FichaPaleta.of(context);
    final version = ref.watch(imageVersionProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.label_important, color: paleta.icono, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tipo.nombre.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: paleta.textoPrincipal,
                  ),
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
                label: Text(archivos.isEmpty ? 'Subir' : 'Reemplazar'),
                onPressed: () => Navigator.of(context).pop(tipo),
              ),
            ],
          ),
          if (archivos.isEmpty)
            Text(
              'No hay documentos.',
              style: TextStyle(color: paleta.textoSecundario),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final archivo in archivos)
                  _Miniatura(
                    // Los documentos no son públicos: se piden con el token.
                    url:
                        '${AppConstants.baseUrl}${AppConstants.getDocImageUrl}'
                        '$codEmpleado/${tipo.clave}/$archivo?v=$version',
                    tag: archivo,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.url, required this.tag});

  final String url;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap:
          () => mostrarImagenAmpliada(
            context,
            heroTag: tag,
            imagen: ImagenProtegida(url, fit: BoxFit.contain),
          ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Hero(
          tag: tag,
          child: ImagenProtegida(
            url,
            width: 140,
            height: 110,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
