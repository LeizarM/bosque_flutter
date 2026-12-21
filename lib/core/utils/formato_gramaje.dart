/// Gramaje como texto de pantalla: "90" y "90,5" (coma decimal), sin ceros de
/// relleno.
String gramajeATexto(double g) {
  final entero = g == g.roundToDouble();
  final texto = entero ? g.toStringAsFixed(0) : g.toStringAsFixed(2);
  return (entero ? texto : texto.replaceFirst(RegExp(r'0+$'), '')).replaceAll(
    '.',
    ',',
  );
}
