/// Orden alfabético "natural" para las opciones de un combo.
///
/// No distingue mayúsculas ni tildes (la ñ cuenta como n) y compara las rachas
/// de dígitos como número: "Lista 2" va antes que "Lista 10" y "50 a 57 g"
/// antes que "100 a 120 g". No importa nada de Flutter.
library;

const _plano = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', //
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', //
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', //
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o', //
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', //
  'ñ': 'n', 'ç': 'c', //
};

final _trozos = RegExp(r'\d+|\D+');

String _clave(String texto) {
  final sb = StringBuffer();
  for (final r in texto.trim().toLowerCase().runes) {
    final c = String.fromCharCode(r);
    sb.write(_plano[c] ?? c);
  }
  return sb.toString();
}

bool _esNumero(String trozo) =>
    trozo.codeUnitAt(0) >= 48 && trozo.codeUnitAt(0) <= 57;

/// Compara dos números dados como texto, sin pasar por `int` (no se desborda).
int _compararNumeros(String a, String b) {
  final x = a.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final y = b.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (x.length != y.length) return x.length.compareTo(y.length);
  return x.compareTo(y);
}

int _compararClaves(String a, String b) {
  final x = _trozos.allMatches(a).map((m) => m[0]!).toList();
  final y = _trozos.allMatches(b).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final nx = _esNumero(x[i]);
    final ny = _esNumero(y[i]);
    // Un número va antes que un texto en la misma posición.
    final c =
        nx && ny
            ? _compararNumeros(x[i], y[i])
            : (nx != ny ? (nx ? -1 : 1) : x[i].compareTo(y[i]));
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

/// Negativo si [a] va antes que [b], positivo si va después, 0 si empatan.
int compararNatural(String a, String b) =>
    _compararClaves(_clave(a), _clave(b));

/// Copia de [items] ordenada por la etiqueta que el usuario ve. Los empates
/// conservan el orden de entrada (`List.sort` no es estable por sí solo).
List<T> ordenadosPor<T>(Iterable<T> items, String Function(T) etiqueta) {
  var i = 0;
  final lista = [for (final it in items) (i++, it, _clave(etiqueta(it)))];
  lista.sort((a, b) {
    final c = _compararClaves(a.$3, b.$3);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in lista) e.$2];
}
