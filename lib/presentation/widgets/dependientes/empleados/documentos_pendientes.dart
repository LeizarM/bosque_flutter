import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/imagen_protegida.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_imagen_ampliada.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Campana del AppBar con la cantidad de fotos/documentos por aprobar. Solo la
/// ve quien tiene el botón btnDocumentosPendientes. Abre la bandeja.
class DocumentosPendientesBoton extends ConsumerWidget {
  const DocumentosPendientesBoton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cantidad =
        ref.watch(documentosPendientesProvider).valueOrNull?.length ?? 0;
    return PermissionWidget(
      buttonName: 'btnDocumentosPendientes',
      child: IconButton(
        tooltip: 'Documentos pendientes',
        icon: Badge(
          isLabelVisible: cantidad > 0,
          label: Text('$cantidad'),
          child: const Icon(Icons.notifications),
        ),
        onPressed:
            cantidad == 0 ? null : () => abrirDocumentosPendientes(context),
      ),
    );
  }
}

/// Abre la bandeja de documentos pendientes.
Future<void> abrirDocumentosPendientes(BuildContext context) =>
    showFichaFormDialog(
      context: context,
      builder: (_) => const DocumentosPendientesDialog(),
    );

/// Aviso del Dashboard para Gerencia / RRHH / Admin: cuántas fotos de perfil y
/// documentos esperan aprobación, con "Revisar y aprobar" para resolverlos
/// ahí mismo. Solo se dibuja con el botón btnDocumentosPendientes y si hay al
/// menos uno pendiente.
class DocumentosPendientesAviso extends ConsumerWidget {
  const DocumentosPendientesAviso({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PermissionWidget(
      buttonName: 'btnDocumentosPendientes',
      child: Builder(
        builder: (context) {
          final docs =
              ref.watch(documentosPendientesProvider).valueOrNull ?? const [];
          if (docs.isEmpty) return const SizedBox.shrink();
          return _AvisoPendientes(docs: docs);
        },
      ),
    );
  }
}

class _AvisoPendientes extends StatelessWidget {
  const _AvisoPendientes({required this.docs});

  final List<Map<String, dynamic>> docs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final fotos =
        docs.where((d) => '${d['tipoDocumento']}' == 'foto_perfil').length;
    final documentos = docs.length - fotos;
    final partes = [
      if (fotos > 0) fotos == 1 ? '1 foto de perfil' : '$fotos fotos de perfil',
      if (documentos > 0)
        documentos == 1 ? '1 documento' : '$documentos documentos',
    ];
    final titulo =
        docs.length == 1
            ? '1 pendiente de aprobación'
            : '${docs.length} pendientes de aprobación';

    final icono = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Badge(
        label: Text('${docs.length}'),
        offset: const Offset(10, -10),
        child: Icon(
          Icons.fact_check_outlined,
          color: cs.onTertiaryContainer,
          size: 26,
        ),
      ),
    );
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          titulo,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${partes.join(' y ')} que subieron los trabajadores.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
    final boton = FilledButton.icon(
      onPressed: () => abrirDocumentosPendientes(context),
      icon: const Icon(Icons.checklist_rounded, size: 18),
      label: const Text('Revisar y aprobar'),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          cs.tertiary.withValues(alpha: 0.06),
          cs.surfaceContainerLow,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.tertiary.withValues(alpha: 0.35)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth >= 460) {
            return Row(
              children: [
                icono,
                const SizedBox(width: 14),
                Expanded(child: textos),
                const SizedBox(width: 12),
                boton,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  icono,
                  const SizedBox(width: 14),
                  Expanded(child: textos),
                ],
              ),
              const SizedBox(height: 12),
              boton,
            ],
          );
        },
      ),
    );
  }
}

/// Bandeja de documentos pendientes: ver, aprobar o rechazar cada uno.
class DocumentosPendientesDialog extends ConsumerWidget {
  const DocumentosPendientesDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs =
        ref.watch(documentosPendientesProvider).valueOrNull ?? const [];
    return FichaDialogWrapper(
      title: 'Documentos pendientes',
      maxWidth: 480,
      onCancelar: () => Navigator.of(context).pop(),
      child:
          docs.isEmpty
              ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No hay documentos pendientes')),
              )
              : Column(
                children: [
                  for (var i = 0; i < docs.length; i++) ...[
                    if (i > 0) const Divider(height: 16),
                    _DocumentoPendiente(doc: docs[i]),
                  ],
                ],
              ),
    );
  }
}

class _DocumentoPendiente extends ConsumerWidget {
  const _DocumentoPendiente({required this.doc});

  final Map<String, dynamic> doc;

  /// Aprueba o rechaza. Si el backend rechaza la acción, executeABM muestra
  /// su mensaje (antes un fallo quedaba como excepción sin atender).
  Future<void> _resolver(
    BuildContext context,
    WidgetRef ref, {
    required bool aprobar,
  }) async {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    final ok = await executeABM(
      ref: ref,
      context: context,
      requireConfirmation: !aprobar,
      confirmationTitle: 'Rechazar documento',
      confirmationMessage: '¿Estás seguro de rechazar este documento?',
      confirmButtonText: 'Rechazar',
      operation:
          () =>
              aprobar
                  ? repo.aprobarDocumentoPendiente(doc)
                  : repo.rechazarDocumentoPendiente(doc),
      providersToInvalidate: [
        documentosPendientesProvider,
        todosLosDocumentosProvider,
        // Aprobar una foto o una licencia puede levantar alertas de la ficha.
        fichaCompletitudProvider,
      ],
      successMessage: aprobar ? 'Documento aprobado' : 'Documento rechazado',
    );
    // Al aprobar puede haber cambiado una foto de perfil.
    if (ok && aprobar && context.mounted) {
      ref.read(imageVersionProvider.notifier).state++;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paleta = FichaPaleta.of(context);
    final url =
        '${AppConstants.baseUrl}${AppConstants.getDocPendienteImageUrl}'
        '${doc['codEmpleado']}/${doc['tipoDocumento']}/${doc['nombreArchivo']}'
        '?v=${ref.watch(imageVersionProvider)}';

    return Row(
      children: [
        GestureDetector(
          onTap:
              () => mostrarImagenAmpliada(
                context,
                imagen: ImagenProtegida(url, fit: BoxFit.contain),
              ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ImagenProtegida(
              url,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${doc['nombreCompleto'] ?? 'Empleado ${doc['codEmpleado']}'}',
                style: FichaDato.estiloValor(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${doc['tipoDocumento']}',
                style: TextStyle(fontSize: 12, color: paleta.textoSecundario),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.check_circle, color: Colors.green),
          tooltip: 'Aprobar',
          onPressed: () => _resolver(context, ref, aprobar: true),
        ),
        IconButton(
          icon: const Icon(Icons.cancel, color: Colors.red),
          tooltip: 'Rechazar',
          onPressed: () => _resolver(context, ref, aprobar: false),
        ),
      ],
    );
  }
}
