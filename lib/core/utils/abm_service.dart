// lib/core/utils/abm_service.dart
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// =============================================================================
// NUEVO: Clase CustomError
// Se agrega aquí para que los repositorios puedan usarla importando este archivo.
// Esto permite que el mensaje llegue "limpio" desde el origen.
// =============================================================================
class CustomError implements Exception {
  final String message;
  CustomError(this.message);

  @override
  String toString() => message;
}

/// Servicio unificado para operaciones CRUD (ABM: Alta, Baja, Modificación)
Future<bool> executeABM({
  required WidgetRef ref,
  required BuildContext context,
  required Future<void> Function() operation,
  required List<ProviderOrFamily> providersToInvalidate,
  required String successMessage,
  bool requireConfirmation = false,
  String confirmationTitle = 'Confirmar Operación',
  String confirmationMessage =
      '¿Está seguro de realizar esta operación? Esta acción no se puede deshacer.',
  String cancelButtonText = 'Cancelar',
  String confirmButtonText = 'Aceptar',
  Color confirmButtonColor = Colors.red,
}) async {
  if (!context.mounted) return false;

  // PASO 1: Mostrar confirmación (SIN CAMBIOS)
  if (requireConfirmation) {
    final confirmed = await _showConfirmationDialog(
      context: context,
      title: confirmationTitle,
      message: confirmationMessage,
      cancelButtonText: cancelButtonText,
      confirmButtonText: confirmButtonText,
      confirmButtonColor: confirmButtonColor,
    );

    if (!confirmed) return false;
  }

  try {
    await operation();

    for (final provider in providersToInvalidate) {
      ref.invalidate(provider);
    }

    if (!context.mounted) return true;
    showSuccessMessage(context, successMessage);
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    showErrorMessage(context, e);
    return false;
  }
}

Future<bool> _showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String cancelButtonText,
  required String confirmButtonText,
  required Color confirmButtonColor,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      // En móvil casi ancho completo; en web/escritorio ancho de lectura.
      final movil = MediaQuery.sizeOf(context).width < 600;
      return AlertDialog(
          insetPadding: EdgeInsets.symmetric(
            horizontal: movil ? 16 : 40,
            vertical: 24,
          ),
          scrollable: true,
          icon: Icon(Icons.help_outline, color: confirmButtonColor),
          title: Text(title, textAlign: TextAlign.center),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(message),
          ),
          actionsOverflowButtonSpacing: 8,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancelButtonText),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: confirmButtonColor,
              ),
              child: Text(
                confirmButtonText,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
    },
  );

  return result ?? false;
}

/// Mensaje de éxito. Se dibuja en el Overlay raíz ([avisar]) y no como
/// SnackBar: así se ve aunque la operación se lance desde un diálogo.
void showSuccessMessage(BuildContext context, String message) {
  if (!context.mounted) return;
  avisar(context, message);
}

// =============================================================================
// CAMBIO IMPORTANTE: _showErrorMessage
// Ahora es más inteligente. No solo "limpia" texto, sino que reconoce tipos.
// =============================================================================
void showErrorMessage(BuildContext context, dynamic error) {
  if (!context.mounted) return;

  String errorMessage = 'Error inesperado. Intente de nuevo.';

  if (error is CustomError) {
    // Si el error es de nuestra nueva clase, el mensaje ya está limpio.
    errorMessage = error.message;
  } else if (error is Exception) {
    // Si es una Exception genérica, limpiamos el prefijo.
    // Usamos replaceFirst en lugar de split para evitar romper mensajes complejos.
    errorMessage = error.toString().replaceFirst('Exception: ', '');
  } else if (error is String) {
    errorMessage = error;
  }

  // Overlay raíz: el @errormsg del SP queda visible encima del diálogo que lo
  // provocó (con SnackBar quedaba detrás del velo del diálogo).
  avisar(context, errorMessage, esError: true);
}
