import 'package:bosque_flutter/core/state/button_permissions_provider.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/user_provider.dart';

/// Botón que deja editar la ficha de cualquier trabajador (RRHH). Gerencia
/// tiene btnFichaVerTodos, que solo permite ver.
const kBtnEditarFichaOtros = 'btnEditarFichaOtros';

class PermissionVerificationService {
  final Ref ref; // Cambiamos a Ref en lugar de ProviderRef

  PermissionVerificationService(this.ref);

  /// Admin, el dueño de la ficha o quien tenga btnEditarFichaOtros. Solo
  /// decide qué se muestra: los SPs validan de nuevo al guardar.
  Future<bool> verificarPermisosEdicion(int codEmpleado) async {
    try {
      // Obtener tipo de usuario
      final tipoUsuario =
          await ref.read(userProvider.notifier).getTipoUsuario();
      if (tipoUsuario.toString().toUpperCase() == 'ROLE_ADM') {
        return true;
      }
      final codEmpleadoLocal =
          await ref.read(userProvider.notifier).getCodEmpleado();

      if (codEmpleadoLocal != 0 && codEmpleado == codEmpleadoLocal) {
        return true;
      }

      return ref
          .read(buttonPermissionsProvider.notifier)
          .tienePermiso(kBtnEditarFichaOtros);
    } catch (e) {
      console('Error al verificar permisos de edición: $e');
      return false;
    }
  }
}
