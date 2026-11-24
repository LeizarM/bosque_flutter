import 'package:flutter/material.dart';

/// Utilidades de texto de la Ficha Trabajador. Antes cada sección tenía su
/// copia idéntica de estas cuatro funciones.

/// Palabras que se muestran siempre en mayúsculas al capitalizar.
const _especiales = {'s.a.', 's.r.l.', 'ipx', 'esppapel'};

/// Primera letra en mayúscula y el resto en minúscula.
String capitalize(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1).toLowerCase();
}

/// Capitaliza cada palabra, salvo las siglas de [_especiales].
String capitalizeWords(String text) => text
    .split(' ')
    .map((w) {
      if (w.isEmpty) return w;
      if (_especiales.contains(w.toLowerCase())) return w.toUpperCase();
      return capitalize(w);
    })
    .join(' ');

/// En escritorio, todo en mayúsculas; en móvil, capitalizado por palabra.
String formatText(String text, bool isDesktop) =>
    isDesktop ? text.toUpperCase() : capitalizeWords(text);

/// Texto de una línea que se achica antes de cortarse.
Widget autoText(
  String text,
  TextStyle style, {
  int maxLines = 1,
  TextAlign? textAlign,
}) {
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      softWrap: false,
    ),
  );
}
