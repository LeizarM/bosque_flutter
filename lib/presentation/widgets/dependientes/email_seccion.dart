import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/email_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_email.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class EmailSeccion extends ConsumerWidget {
  final int codPersona;
  final bool habilitarEdicion;

  /// Empleado de la ficha. Si es > 0 se muestran las alertas de correos que
  /// calcula el servidor (solo llegan si la ficha es propia).
  final int codEmpleadoFicha;

  const EmailSeccion({
    super.key,
    required this.codPersona,
    required this.habilitarEdicion,
    this.codEmpleadoFicha = 0,
  });

  List<ProviderOrFamily> get _refrescar => [
    emailProvider(codPersona),
    if (codEmpleadoFicha > 0) fichaCompletitudProvider(codEmpleadoFicha),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    return FichaSeccionCard<EmailEntity>(
      titulo: 'Correos',
      icono: Icons.mail_outline,
      etiquetaAgregar: 'Agregar correo',
      datos: ref.watch(emailProvider(codPersona)),
      onReintentar: () => ref.invalidate(emailProvider(codPersona)),
      textoVacio: 'No hay correos registrados',
      codEmpleadoFicha: codEmpleadoFicha,
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (e) => _abrirFormulario(context, ref, e),
      onEliminar: (e) => repo.eliminarEmail(e.codEmail),
      invalidarAlEliminar: [emailProvider(codPersona)],
      tituloEliminar: 'Eliminar Email',
      preguntaEliminar: '¿Está seguro que desea eliminar este Email?',
      mensajeEliminado: 'Correo eliminado correctamente.',
      itemBuilder: (context, e) => _EmailItem(email: e.email),
    );
  }

  /// Alta (sin [email]) o edición. Si p_abm_Email rechaza, el formulario
  /// muestra su mensaje y no se cierra.
  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    EmailEntity? email,
  ]) {
    showFichaFormDialog(
      context: context,
      builder:
          (ctx) => FormularioEmail(
            title: email == null ? 'Agregar Email' : 'Editar Email',
            email: email,
            codPersona: codPersona,
            isEditing: email != null,
            onSave: (e) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarEmail(e);
              for (final p in _refrescar) {
                ref.invalidate(p);
              }
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _EmailItem extends StatelessWidget {
  const _EmailItem({required this.email});

  final String email;

  /// Gmail (app), luego Gmail web y por último mailto.
  Future<void> _abrirCorreo() async {
    final opciones = [
      (Uri.parse('googlegmail://co?to=$email'), LaunchMode.platformDefault),
      (
        Uri.parse('https://mail.google.com/mail/?view=cm&to=$email'),
        LaunchMode.externalApplication,
      ),
      (Uri(scheme: 'mailto', path: email), LaunchMode.platformDefault),
    ];
    for (final (uri, modo) in opciones) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: modo);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    return Row(
      children: [
        Icon(
          Icons.email,
          color: FichaPaleta.of(context).icono,
          size: desk ? 18 : 16,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: GestureDetector(
            onTap: _abrirCorreo,
            child: autoText(
              email,
              FichaDato.estiloValor(
                context,
                destacado: true,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 18),
          tooltip: 'Copiar',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: email));
            if (context.mounted) avisar(context, 'Email copiado');
          },
        ),
      ],
    );
  }
}
