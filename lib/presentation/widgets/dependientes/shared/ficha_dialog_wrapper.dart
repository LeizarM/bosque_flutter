import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart'
    show kFichaAnchoMovil;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart'
    show kFichaAnchoMovil;

/// Ancho mínimo del cuerpo del formulario para usar 2 columnas.
const double kFichaAnchoDosColumnas = 520;

/// Abre un formulario de la ficha en un [Dialog] bien dimensionado: centrado
/// en web/escritorio y, en móvil, casi a ancho completo. El [builder] devuelve
/// normalmente un formulario que usa [FichaDialogWrapper].
///
/// Con [completoEnMovil] (formularios medianos o largos: persona, dependiente,
/// formación, experiencia, garante), en un teléfono se abre a **pantalla
/// completa** con barra superior fija `X / Título / Guardar`: el formulario
/// tiene todo el alto para desplazarse y el teclado no tapa los botones.
///
/// El modo se decide una sola vez, al abrir: cambiar de estructura con el
/// formulario abierto (rotar, redimensionar la ventana) le haría perder lo
/// que la persona ya escribió.
Future<T?> showFichaFormDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
  bool completoEnMovil = false,
}) {
  final movil = MediaQuery.sizeOf(context).width < kFichaAnchoMovil;
  final completo = movil && completoEnMovil;
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    // A pantalla completa, la barra superior del formulario cubre la zona de
    // la barra de estado; con SafeArea quedaría una franja del velo oscuro.
    useSafeArea: !completo,
    builder: (ctx) {
      if (completo) {
        return Dialog.fullscreen(
          child: _FichaDialogoCompleto(child: builder(ctx)),
        );
      }
      return Dialog(
        insetPadding:
            movil
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 16)
                : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: builder(ctx),
      );
    },
  );
}

/// Marca del árbol: el formulario se abrió a pantalla completa, así que
/// [FichaDialogWrapper] dibuja su estructura de pantalla y no la de diálogo.
class _FichaDialogoCompleto extends InheritedWidget {
  const _FichaDialogoCompleto({required super.child});

  static bool de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FichaDialogoCompleto>() !=
      null;

  @override
  bool updateShouldNotify(_FichaDialogoCompleto oldWidget) => false;
}

/// Guarda desde un formulario modal: corre [operation] con [executeABM] (que
/// muestra el mensaje del SP tal cual si falla) y cierra el diálogo solo si
/// salió bien. Si falla, el diálogo queda abierto para corregir.
Future<void> guardarFormularioFicha({
  required WidgetRef ref,
  required BuildContext context,
  required Future<void> Function() operation,
  required String successMessage,
  List<ProviderOrFamily> providersToInvalidate = const [],
}) async {
  final ok = await executeABM(
    ref: ref,
    context: context,
    operation: operation,
    providersToInvalidate: providersToInvalidate,
    successMessage: successMessage,
  );
  if (ok && context.mounted) Navigator.of(context).pop();
}

/// Estructura única de los formularios modales de la ficha: título fijo con
/// botón de cerrar, cuerpo con scroll y botones Cancelar / Guardar abajo.
/// No dibuja tarjetas ni contenedores propios: el fondo es el del [Dialog].
///
/// Si se abrió con `showFichaFormDialog(completoEnMovil: true)` en un
/// teléfono, la estructura es la de una pantalla: barra superior fija
/// `X / Título / Guardar` y el cuerpo desplazable debajo.
class FichaDialogWrapper extends StatefulWidget {
  const FichaDialogWrapper({
    super.key,
    required this.title,
    required this.child,
    required this.onCancelar,
    this.onGuardar,
    this.formKey,
    this.maxWidth = 680,
    this.textoGuardar = 'Guardar',
    this.textoCancelar,
  });

  final String title;
  final Widget child;
  final VoidCallback onCancelar;

  /// Si es null no se muestra el botón Guardar.
  final Future<void> Function()? onGuardar;

  /// Si se pasa, el cuerpo va dentro de un [Form] y se valida antes de guardar.
  final GlobalKey<FormState>? formKey;
  final double maxWidth;
  final String textoGuardar;

  /// Por defecto "Cancelar", o "Cerrar" si el diálogo no tiene Guardar.
  final String? textoCancelar;

  @override
  State<FichaDialogWrapper> createState() => _FichaDialogWrapperState();
}

class _FichaDialogWrapperState extends State<FichaDialogWrapper> {
  bool _guardando = false;

  Future<void> _guardar() async {
    if (widget.formKey?.currentState?.validate() == false) return;
    setState(() => _guardando = true);
    try {
      await widget.onGuardar!();
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _indicadorGuardando() => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );

  /// Formulario a pantalla completa (teléfono): la barra superior no se
  /// mueve con el scroll ni con el teclado, así Guardar está siempre a mano.
  Widget _pantallaCompleta(BuildContext context, Widget cuerpo) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        shape: Border(bottom: BorderSide(color: cs.outlineVariant)),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: widget.textoCancelar ?? 'Cerrar',
          onPressed: _guardando ? null : widget.onCancelar,
        ),
        title: Text(
          widget.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            height: 1.15,
          ),
        ),
        actions: [
          if (widget.onGuardar != null)
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 12),
              child: FilledButton(
                onPressed: _guardando ? null : _guardar,
                child:
                    _guardando
                        ? _indicadorGuardando()
                        : Text(widget.textoGuardar),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: cuerpo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movil = MediaQuery.sizeOf(context).width < kFichaAnchoMovil;
    final aire = movil ? 14.0 : 20.0;
    final cuerpo =
        widget.formKey == null
            ? widget.child
            : Form(key: widget.formKey, child: widget.child);

    if (_FichaDialogoCompleto.de(context)) {
      return _pantallaCompleta(context, cuerpo);
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(aire, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Cerrar',
                  onPressed: _guardando ? null : widget.onCancelar,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(aire),
              child: cuerpo,
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: aire, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _guardando ? null : widget.onCancelar,
                  child: Text(
                    widget.textoCancelar ??
                        (widget.onGuardar == null ? 'Cerrar' : 'Cancelar'),
                  ),
                ),
                if (widget.onGuardar != null) ...[
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _guardando ? null : _guardar,
                    child:
                        _guardando
                            ? _indicadorGuardando()
                            : Text(widget.textoGuardar),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Campos de formulario en 1 columna si el espacio es angosto
/// (< [kFichaAnchoDosColumnas]) y en 2 columnas si es ancho. Cada campo crece
/// en alto libremente, así los mensajes de validación nunca se cortan.
class FichaCamposGrid extends StatelessWidget {
  const FichaCamposGrid({
    super.key,
    required this.children,
    this.spacing = 12,
    this.fullWidth = const {},
  });

  final List<Widget> children;
  final double spacing;

  /// Índices de [children] que siempre ocupan el ancho completo.
  final Set<int> fullWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final dosColumnas = ancho >= kFichaAnchoDosColumnas;
        final mitad = (ancho - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < children.length; i++)
              SizedBox(
                width: dosColumnas && !fullWidth.contains(i) ? mitad : ancho,
                child: children[i],
              ),
          ],
        );
      },
    );
  }
}

/// Decoración estándar de los campos de la ficha.
InputDecoration fichaInputDecoration(String label) => InputDecoration(
  labelText: label,
  border: const OutlineInputBorder(),
  isDense: true,
  errorMaxLines: 4,
);
