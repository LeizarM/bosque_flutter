import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/telefono_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_telefono.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class TelefonoSection extends ConsumerWidget {
  const TelefonoSection({
    super.key,
    required this.codPersona,
    required this.habilitarEdicion,
    this.codEmpleadoFicha = 0,
    this.conTarjeta = true,
  });

  final int codPersona;

  /// Empleado de la ficha que se muestra. Si es > 0 se muestran las alertas de
  /// teléfonos que calcula el servidor (solo llegan si la ficha es propia).
  /// En dependientes/garantes queda en 0: no hay alertas.
  final int codEmpleadoFicha;
  final bool habilitarEdicion;

  /// false cuando va dentro de otra tarjeta (teléfonos de un dependiente).
  final bool conTarjeta;

  List<ProviderOrFamily> get _refrescar => [
    telefonoProvider(codPersona),
    if (codEmpleadoFicha > 0) fichaCompletitudProvider(codEmpleadoFicha),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(fichaTrabajadorRepositoryProvider);
    return FichaSeccionCard<TelefonoEntity>(
      titulo: 'Teléfonos',
      icono: Icons.phone_outlined,
      etiquetaAgregar: 'Agregar teléfono',
      datos: ref.watch(telefonoProvider(codPersona)),
      onReintentar: () => ref.invalidate(telefonoProvider(codPersona)),
      textoVacio: 'No hay teléfonos registrados',
      codEmpleadoFicha: codEmpleadoFicha,
      conTarjeta: conTarjeta,
      habilitarEdicion: habilitarEdicion,
      onAgregar: () => _abrirFormulario(context, ref),
      onEditarItem: (t) => _abrirFormulario(context, ref, t),
      onEliminar: (t) => repo.eliminarTelefono(t.codTelefono),
      invalidarAlEliminar: [telefonoProvider(codPersona)],
      tituloEliminar: 'Eliminar Teléfono',
      preguntaEliminar: '¿Está seguro que desea eliminar este teléfono?',
      mensajeEliminado: 'Teléfono eliminado correctamente.',
      itemBuilder: (context, t) => _TelefonoItem(telefono: t),
    );
  }

  /// Alta (sin [telefono]) o edición. El duplicado y el formato los valida
  /// p_abm_Telefono; el formulario muestra su mensaje y no se cierra.
  void _abrirFormulario(
    BuildContext context,
    WidgetRef ref, [
    TelefonoEntity? telefono,
  ]) {
    showFichaFormDialog(
      context: context,
      builder:
          (ctx) => FormularioTelefono(
            title: telefono == null ? 'Agregar Teléfono' : 'Editar Teléfono',
            telefono: telefono,
            codPersona: codPersona,
            isEditing: telefono != null,
            onSave: (tel) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarTelefono(tel);
              for (final p in _refrescar) {
                ref.invalidate(p);
              }
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
    );
  }
}

class _TelefonoItem extends StatelessWidget {
  const _TelefonoItem({required this.telefono});

  final TelefonoEntity telefono;

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    final paleta = FichaPaleta.of(context);
    return Row(
      children: [
        Icon(
          telefono.tipo == 'Móvil' ? Icons.phone_android : Icons.phone,
          color: paleta.icono,
          size: desk ? 18 : 16,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                telefono.tipo ?? '',
                style: TextStyle(
                  fontSize: desk ? 12 : 11,
                  color: paleta.textoSecundario,
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                // En móvil, tocar el número abre el marcador.
                onTap:
                    desk
                        ? null
                        : () => launchUrl(
                          Uri(scheme: 'tel', path: telefono.telefono),
                          mode: LaunchMode.externalApplication,
                        ),
                child: autoText(
                  telefono.telefono,
                  FichaDato.estiloValor(context, destacado: true).copyWith(
                    decoration: desk ? null : TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 18),
          tooltip: 'Copiar',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: telefono.telefono));
            if (context.mounted) avisar(context, 'Teléfono copiado');
          },
        ),
        IconButton(
          icon: Image.asset('assets/icon/whatsapp.png', width: 22, height: 22),
          tooltip: 'Enviar WhatsApp',
          onPressed: () async {
            final numero = telefono.telefono.replaceAll(RegExp(r'\D'), '');
            final url = Uri.parse('https://wa.me/$numero');
            if (await canLaunchUrl(url)) {
              await launchUrl(url, mode: LaunchMode.externalApplication);
            } else if (context.mounted) {
              avisar(context, 'No se pudo abrir WhatsApp', esError: true);
            }
          },
        ),
      ],
    );
  }
}
