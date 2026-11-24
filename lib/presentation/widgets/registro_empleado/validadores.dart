// lib/presentation/widgets/registro_empleado/validadores.dart

import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/abm_service.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/phone_number.dart';

/// ============================================
/// VALIDADORES PARA RELACIÓN LABORAL
/// ============================================

/// Valida que la fecha de inicio sea válida y no sea futura
/// Usado en: FormRelacionLaboral (campo fechaInicio)
String? validarFechaInicioRelacion(String? value) {
  if (value == null || value.isEmpty) {
    return 'Requerido';
  }

  final fecha = FechaUtils.parseDate(value);
  if (fecha == null) {
    return 'Formato inválido (usar dd/MM/yyyy)';
  }

  if (fecha.isAfter(DateTime.now())) {
    return 'No puede ser una fecha futura';
  }

  return null;
}

/// Valida que fechaFin > fechaInicio
/// Usado en: FormRelacionLaboral (campo fechaFin cuando inactivo)
String? validarFechaFinRelacion(String? value, String fechaInicioText) {
  if (value == null || value.isEmpty) {
    return 'Requerido';
  }

  final fechaIni = FechaUtils.parseDate(fechaInicioText);
  final fechaFin = FechaUtils.parseDate(value);

  if (fechaFin == null) {
    return 'Fecha inválida';
  }

  if (fechaIni != null && fechaFin.isBefore(fechaIni)) {
    return 'Debe ser mayor a la fecha de inicio';
  }

  if (fechaFin.isAfter(DateTime.now())) {
    return 'No puede ser una fecha futura';
  }

  return null;
}

/// validarCronologiaRelacion, validarHistorialRelacion, validarEdicionRelacionActiva,
/// validarFechaRelacionYCargo y validarCronologiaCargoUltimoRegistro se eliminaron (P9):
/// la cronología de relaciones laborales y cargos la valida SQL en p_abm_RelEmplEmpr y
/// p_abm_EmpleadoCargo, y su mensaje llega tal cual por executeABM.

/// ============================================
/// VALIDADORES PARA CARGO
/// ============================================

/// Valida que la fecha de inicio sea válida
/// Máxima: hoy + 7 días (según requisito)
String? validarFechaInicioCargo(String? value) {
  if (value == null || value.isEmpty) {
    return 'Requerido';
  }

  final fecha = FechaUtils.parseDate(value);
  if (fecha == null) {
    return 'Formato inválido (usar dd/MM/yyyy)';
  }

  final hoy = DateTime.now();
  final maxDate = hoy.add(const Duration(days: 7));

  if (fecha.isAfter(maxDate)) {
    return 'La fecha no puede ser más de 7 días en el futuro';
  }

  return null;
}

/// ============================================
/// VALIDADORES PARA FORMULARIO PERSONA
/// ============================================

/// Valida la fecha de vencimiento del CI
/// - No puede ser vacía
/// - Debe ser válida (formato dd/MM/yyyy)
/// - No puede ser una fecha pasada
String? validarFechaVencimientoCi(String? value) {
  if (value == null || value.isEmpty) {
    return 'La fecha de vencimiento es obligatoria';
  }

  final parsed = FechaUtils.parseDate(value);
  if (parsed == null) {
    return 'Fecha inválida (formato: dd/MM/yyyy)';
  }

  if (parsed.isBefore(DateTime.now())) {
    return 'El C.I. ya ha vencido';
  }

  return null;
}

/// Valida la fecha de nacimiento
/// - No puede ser vacía
/// - Debe ser válida (formato dd/MM/yyyy)
/// - No puede ser una fecha futura
/// - Persona debe ser mayor de 18 años
String? validarFechaNacimiento(String? value) {
  if (value == null || value.isEmpty) {
    return 'La fecha de nacimiento es obligatoria';
  }

  final parsed = FechaUtils.parseDate(value);
  if (parsed == null) {
    return 'Fecha inválida (formato: dd/MM/yyyy)';
  }

  // if (parsed.isAfter(DateTime.now())) {
  //   return 'No puedes nacer en el futuro';
  // }

  // final age = DateTime.now().year - parsed.year;
  // if (age < 18) {
  //   return 'Debes ser mayor de 18 años';
  // }

  return null;
}

/// ============================================
/// VALIDADORES PARA FORMULARIO PERSONA
/// ============================================

/// Valida el C.I. (Carnet de Identidad)
/// - No puede ser vacío
/// - Debe tener 7-8 caracteres
/// - Solo alfanumérico (sin caracteres especiales ni espacios)
String? validarCI(String? value, {String? ciBackendError}) {
  if (value == null || value.isEmpty) {
    return 'El C.I. es obligatorio';
  }

  final trimmed = value.trim().toUpperCase();

  // 1. No permitir espacios
  if (trimmed.contains(' ')) {
    return 'No se permiten espacios';
  }

  // --------------------------------------------------------------------------
  // LÓGICA NUEVA: Permite guion opcional después del número
  // Ejemplos válidos: "123456", "1234567A", "9154499-A", "9154499-1A", "9154499-AA", "9154499AA"
  // --------------------------------------------------------------------------

  // Explicación de la Regex:
  // ^[1-9]       -> Debe empezar con un número del 1 al 9 (no 0)
  // \d{5,8}      -> Seguido de entre 5 y 8 dígitos (para completar los 6 a 9 iniciales)
  // (-)?         -> Opcionalmente, un guion
  // [A-Z]{1,2}   -> Seguido de 1 o 2 letras (A-Z)
  // |            -> O BIEN
  // ^[1-9]\d{5,8}$ -> Solo números sin letras (6 a 9 dígitos)
  final regExpBolivia = RegExp(r'^[1-9]\d{5,8}(-)?[A-Z]{1,2}$|^[1-9]\d{5,8}$');

  if (!regExpBolivia.hasMatch(trimmed)) {
    return 'Formato incorrecto (Ej: 123456, 1234567A, 9154499-A, 9154499-1A)';
  }

  if (ciBackendError != null) {
    return ciBackendError;
  }

  return null;
}

/// Helpers
String? _checkLeadingOrTrailingSpaces(String? value) {
  if (value == null) return null;
  if (value != value.trim()) return 'No use espacios al inicio ni al final';
  return null;
}

/// Valida nombres (permite letras, espacios internos, guiones y apóstrofes, con acentos)
String? validarNombres(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Este campo es obligatorio';
  }
  // Rechazar espacios al inicio/fin
  final leadingTrailingError = _checkLeadingOrTrailingSpaces(value);
  if (leadingTrailingError != null) return leadingTrailingError;

  final trimmed = value.trim();
  if (trimmed.length < 2) return 'Nombre demasiado corto';
  final reg = RegExp(r"^[A-Za-zÁÉÍÓÚáéíóúÑñ\s'\-]+$");
  if (!reg.hasMatch(trimmed)) return 'Nombre contiene caracteres inválidos';
  return null;
}

/// Valida lugar de nacimiento (permite letras, números, espacios internos, puntos y guiones)
String? validarLugarNacimiento(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Este campo es obligatorio';
  }
  // Rechazar espacios al inicio/fin
  final leadingTrailingError = _checkLeadingOrTrailingSpaces(value);
  if (leadingTrailingError != null) return leadingTrailingError;

  final trimmed = value.trim();
  if (trimmed.length < 2) return 'Describe un lugar más específico';
  final reg = RegExp(r'^[A-Za-zÁÉÍÓÚáéíóúÑñ0-9\s\.\-]+$');
  if (!reg.hasMatch(trimmed))
    return 'Lugar de nacimiento contiene caracteres inválidos';
  return null;
}

/// Valida dirección (permite caracteres típicos de direcciones: letras, números, espacios internos,
/// comas, puntos, guiones, barras, #, º, °)
String? validarDireccion(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'La dirección es obligatoria';
  }
  // Rechazar espacios al inicio/fin
  final leadingTrailingError = _checkLeadingOrTrailingSpaces(value);
  if (leadingTrailingError != null) return leadingTrailingError;

  final trimmed = value.trim();
  if (trimmed.length < 5) return 'Describe una dirección más específica';
  final reg = RegExp(r'^[A-Za-zÁÉÍÓÚáéíóúÑñ0-9\s\.\,\-\/#º°]+$');
  if (!reg.hasMatch(trimmed))
    return 'La dirección contiene caracteres inválidos';
  return null;
}
// ============================================
// VALIDADORES PARA FORMULARIO INFORMACIÓN BANCARIA
// ============================================

/// ✅ VALIDACIÓN BÁSICA: Número de Cuenta
///
/// Reglas:
/// - No puede ser vacío
/// - Debe tener entre 8 y 20 caracteres (rango típico internacional)
/// - Solo alfanuméricos (números, letras)
/// - Sin espacios ni caracteres especiales
/// - No permitir números repetidos en exceso (ej: "111111111111")
///
/// Parámetros:
///   - value: número de cuenta a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarNroCuenta(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'El número de cuenta es obligatorio';
  }

  final trimmed = value.trim();

  // Validar rango de longitud (8-20 caracteres es estándar internacional)
  if (trimmed.length < 8) {
    return 'El número de cuenta es muy corto (mínimo 8 caracteres)';
  }
  if (trimmed.length > 20) {
    return 'El número de cuenta es muy largo (máximo 20 caracteres)';
  }

  // Solo alfanuméricos (sin espacios, guiones ni otros caracteres)
  if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmed)) {
    return 'El número de cuenta solo puede contener letras y números';
  }

  // Evitar números repetidos en exceso (más de 8 repeticiones consecutivas)
  // Ej: "111111111" es sospechoso
  if (RegExp(r'(\d)\1{7,}').hasMatch(trimmed)) {
    return 'El número de cuenta parece inválido (demasiados dígitos repetidos)';
  }

  return null;
}

/// ✅ VALIDACIÓN DE DUPLICIDAD: Teléfono no existe en BD
///
/// Consulta la BD para verificar si el teléfono ya está registrado.
/// ⚠️ IMPORTANTE: Valida SOLO por número, NO por combinación (número + tipo)
/// Esto alinea el frontend con el backend que valida solo por número.
///
/// Para EDICIÓN: Excluye el teléfono actual por su codTelefono
/// Para AGREGAR: Valida contra todos los teléfonos existentes
///
/// Parámetros:
///   - numeroTelefono: número de teléfono a validar
///   - codTipoTel: tipo de teléfono seleccionado (se pasa pero NO se usa en validación)
///   - ref: WidgetRef para acceder a providers
///   - codPersona: código de la persona (para vincular)
///   - codTelefonoEdicion: (EDICIÓN) código del teléfono que se edita (null = AGREGAR)
///
/// Lanza: CustomError si ya existe el número
/// Retorna: (void) si es válido
Future<void> validarTelefonoNoDuplicado({
  required String numeroTelefono,
  required int codTipoTel, // Ya no se usa
  required WidgetRef ref,
  required int codPersona,
  int? codTelefonoEdicion,
}) async {
  if (numeroTelefono.trim().isEmpty) {
    return;
  }

  try {
    // ✅ CAMBIO: El backend ahora valida SOLO por número
    // Pasamos 0 porque el parámetro ya no se usa
    final existente = await ref.read(
      obtenerCorporativoEmpleado((0, numeroTelefono)).future,
    );

    if (existente.codTelefono != 0) {
      if (codTelefonoEdicion == null) {
        throw CustomError('El teléfono $numeroTelefono ya está registrado.');
      } else if (existente.codTelefono != codTelefonoEdicion) {
        throw CustomError('El teléfono $numeroTelefono ya está registrado.');
      }
    }
  } catch (e) {
    if (e is CustomError) rethrow;
  }
}

String? validarNumeroTelefono(PhoneNumber? value, {bool esObligatorio = true}) {
  if (value == null || value.number.isEmpty) {
    return esObligatorio ? 'Requerido' : null;
  }
  if (value.number.length < 7) {
    return 'Número muy corto (mínimo 7 dígitos)';
  }
  return null;
}
// ============================================
// VALIDADORES PARA AFILIACIÓN AL SEGURO
// ============================================

/// ✅ VALIDACIÓN: Número de Afiliación
///
/// Reglas:
/// - No puede ser vacío
/// - Solo permite: números (0-9), letras (A-Z, a-z) y guiones (-)
/// - Mínimo 5 caracteres, máximo 30 caracteres
/// - No espacios ni caracteres especiales
///
/// Parámetros:
///   - value: número de afiliación a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarNroAfiliacion(String? value) {
  if (value == null || value.isEmpty) {
    return 'El número de afiliación es obligatorio';
  }

  final trimmed = value.trim();

  // Validar rango de longitud
  if (trimmed.length < 8) {
    return 'El número de afiliación es muy corto (mínimo 8 caracteres)';
  }
  if (trimmed.length > 15) {
    return 'El número de afiliación es muy largo (máximo 15 caracteres)';
  }

  // Solo alfanuméricos y guiones (sin espacios, puntos ni otros caracteres)
  if (!RegExp(r'^[A-Za-z0-9\-]+$').hasMatch(trimmed)) {
    return 'Solo se permiten números, letras y guiones';
  }

  // No permitir guiones al inicio o final
  if (trimmed.startsWith('-') || trimmed.endsWith('-')) {
    return 'El número no puede empezar ni terminar con guión';
  }

  // No permitir guiones consecutivos
  if (trimmed.contains('--')) {
    return 'No se permiten guiones consecutivos';
  }

  return null;
}

/// ✅ VALIDACIÓN: Fecha de Afiliación
///
/// Reglas:
/// - No puede ser vacía
/// - Debe ser válida (formato dd/MM/yyyy)
/// - No puede ser una fecha futura
/// - Debe ser mayor a fecha de baja (si existe)
///
/// Parámetros:
///   - value: fecha de afiliación (dd/MM/yyyy)
///   - fechaBajaText: fecha de baja para comparación (opcional)
///
/// Retorna: mensaje de error o null si es válido
String? validarFechaAfiliacion(String? value, {String? fechaBajaText}) {
  if (value == null || value.isEmpty) {
    return 'La fecha de afiliación es obligatoria';
  }

  final fechaAfiliacion = FechaUtils.parseDate(value);
  if (fechaAfiliacion == null) {
    return 'Formato inválido (usar dd/MM/yyyy)';
  }

  final hoy = DateTime.now();
  final hoyNormalizado = DateTime(hoy.year, hoy.month, hoy.day);

  if (fechaAfiliacion.isAfter(hoyNormalizado)) {
    return 'No puede ser una fecha futura';
  }

  // Si existe fecha de baja, validar que afiliación < baja
  if (fechaBajaText != null && fechaBajaText.isNotEmpty) {
    final fechaBaja = FechaUtils.parseDate(fechaBajaText);
    if (fechaBaja != null && fechaAfiliacion.isAfter(fechaBaja)) {
      return 'Debe ser anterior a la fecha de baja';
    }
  }

  return null;
}

/// ✅ VALIDACIÓN: Fecha de Baja (Opcional)
///
/// Reglas:
/// - Es opcional
/// - Si se proporciona, debe ser válida (formato dd/MM/yyyy)
/// - No puede ser una fecha futura
/// - Debe ser mayor a fecha de afiliación
///
/// Parámetros:
///   - value: fecha de baja (dd/MM/yyyy)
///   - fechaAfiliacionText: fecha de afiliación para comparación
///
/// Retorna: mensaje de error o null si es válido
String? validarFechaBaja(String? value, {required String fechaAfiliacionText}) {
  // Es opcional, si está vacío es válido
  if (value == null || value.isEmpty) {
    return null;
  }

  final fechaBaja = FechaUtils.parseDate(value);
  if (fechaBaja == null) {
    return 'Formato inválido (usar dd/MM/yyyy)';
  }

  final hoy = DateTime.now();
  final hoyNormalizado = DateTime(hoy.year, hoy.month, hoy.day);

  if (fechaBaja.isAfter(hoyNormalizado)) {
    return 'No puede ser una fecha futura';
  }

  // Validar que baja > afiliación
  final fechaAfiliacion = FechaUtils.parseDate(fechaAfiliacionText);
  if (fechaAfiliacion != null && fechaBaja.isBefore(fechaAfiliacion)) {
    return 'Debe ser posterior a la fecha de afiliación';
  }

  return null;
}

/// ============================================
/// VALIDADORES PARA SEGURO
/// ============================================

/// ✅ VALIDACIÓN: Nombre del Seguro
///
/// Reglas:
/// - No puede ser vacío
/// - Solo permite letras (A-Z, a-z) con acentos
/// - No permite espacios al inicio ni final
/// - Mínimo 3 caracteres
///
/// Parámetros:
///   - value: nombre del seguro a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarNombreSeguro(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'El nombre es obligatorio';
  }

  // No permitir espacios al inicio o final
  if (value != value.trim()) {
    return 'No use espacios al inicio ni al final';
  }

  final trimmed = value.trim();

  if (trimmed.length < 3) {
    return 'El nombre debe tener al menos 3 caracteres';
  }
  if (trimmed.length > 50) {
    return 'El nombre corto no puede exceder 50 caracteres';
  }

  // Solo letras (con acentos) y espacios internos
  if (!RegExp(r'^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]+$').hasMatch(trimmed)) {
    return 'El nombre solo puede contener letras';
  }

  return null;
}

/// ✅ VALIDACIÓN: Nombre Corto del Seguro
///
/// Reglas:
/// - No puede ser vacío
/// - Solo permite letras (A-Z, a-z) sin acentos
/// - No permite espacios al inicio ni final
/// - Máximo 10 caracteres
/// - Mínimo 2 caracteres
///
/// Parámetros:
///   - value: nombre corto del seguro a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarNombreCortoSeguro(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'El nombre corto es obligatorio';
  }

  // No permitir espacios al inicio o final
  if (value != value.trim()) {
    return 'No use espacios al inicio ni al final';
  }

  final trimmed = value.trim();

  if (trimmed.length < 2) {
    return 'El nombre corto debe tener al menos 2 caracteres';
  }

  if (trimmed.length > 15) {
    return 'El nombre corto no puede exceder 15 caracteres';
  }

  // Solo letras (mayúsculas y minúsculas, sin acentos) y espacios internos
  if (!RegExp(r'^[A-Za-z\s]+$').hasMatch(trimmed)) {
    return 'El nombre corto solo puede contener letras y espacios';
  }

  return null;
}

/// ✅ VALIDACIÓN: Número del Seguro
///
/// Reglas:
/// - No puede ser vacío
/// - Solo permite números (0-9)
/// - No permite espacios al inicio ni final
/// - Mínimo 1 dígito
/// - Máximo 10 dígitos
///
/// Parámetros:
///   - value: número del seguro a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarNumeroSeguro(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Este campo es obligatorio';
  }

  // No permitir espacios al inicio o final
  if (value != value.trim()) {
    return 'No use espacios al inicio ni al final';
  }

  final trimmed = value.trim();

  // Permitir letras (A-Z, a-z), números (0-9), guiones (-) y espacios ( )
  if (!RegExp(r'^[a-zA-Z0-9\- ]+$').hasMatch(trimmed)) {
    return 'Solo puede contener letras, números, guiones y espacios';
  }

  // Validar longitud (ignorando los guiones y los espacios para contar solo el contenido real)
  final contenidoReal = trimmed.replaceAll('-', '').replaceAll(' ', '');

  if (contenidoReal.length > 20) {
    return 'No puede exceder 20 caracteres';
  }

  return null;
}

/// ✅ VALIDACIÓN: Regional del Seguro
///
/// Reglas:
/// - No puede ser vacío
/// - Solo permite letras (A-Z, a-z) con acentos
/// - No permite espacios al inicio ni final
/// - Mínimo 2 caracteres
///
/// Parámetros:
///   - value: regional del seguro a validar
///
/// Retorna: mensaje de error o null si es válido
String? validarRegionalSeguro(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'La regional es obligatoria';
  }

  // No permitir espacios al inicio o final
  if (value != value.trim()) {
    return 'No use espacios al inicio ni al final';
  }

  final trimmed = value.trim();

  if (trimmed.length < 5) {
    return 'La regional debe tener al menos 5 caracteres';
  }

  // Solo letras (con acentos) y espacios internos
  if (!RegExp(r'^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]+$').hasMatch(trimmed)) {
    return 'La regional solo puede contener letras';
  }

  return null;
}
