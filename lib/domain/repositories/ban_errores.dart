/// Respuesta del backend de bancarización que la pantalla trata aparte de un
/// fallo técnico. [mensaje] es el texto del servidor y se muestra tal cual.
sealed class ErrorBan implements Exception {
  const ErrorBan(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// 403: falta la pantalla en el menú del usuario.
final class SinPermisoBan extends ErrorBan {
  const SinPermisoBan(super.mensaje);
}

/// 400: la base, el año o el mes no son válidos (lo valida el backend o el SP).
final class NegocioBan extends ErrorBan {
  const NegocioBan(super.mensaje);
}
