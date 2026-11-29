/// Texto de una celda de bancarización y su lectura al corregirla, según el
/// tipo de la columna. La tabla trabaja con texto ya formateado y el estado
/// guarda el valor tipado.
library;

import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';

const List<String> kMesesBan = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// «Marzo 2026».
String periodoBan(int anio, int mes) =>
    mes >= 1 && mes <= 12 ? '${kMesesBan[mes - 1]} $anio' : '$mes/$anio';

/// El valor como se ve y se edita: montos con coma de miles y 2 decimales con
/// punto (`1,500.50`), fechas `dd/mm/aaaa`, sin dato como texto vacío. Los
/// enteros van sin separador: son códigos, cuotas o números de documento.
String textoCeldaBan(BanTipoDato tipo, Object? v) {
  if (v == null) return '';
  return switch (tipo) {
    BanTipoDato.texto => v.toString().trim(),
    BanTipoDato.entero => (v as num).toInt().toString(),
    BanTipoDato.decimal => montoBan(v as num),
    BanTipoDato.fecha => _fecha(v as DateTime),
  };
}

/// `1234567.8` → `1,234,567.80`.
String montoBan(num v) {
  final fijo = v.abs().toStringAsFixed(2);
  final punto = fijo.indexOf('.');
  final entera = fijo.substring(0, punto);
  final miles = StringBuffer();
  for (var i = 0; i < entera.length; i++) {
    if (i > 0 && (entera.length - i) % 3 == 0) miles.write(',');
    miles.write(entera[i]);
  }
  // -0.001 redondea a 0.00: sin signo.
  final negativo = v < 0 && fijo != '0.00';
  return '${negativo ? '-' : ''}$miles${fijo.substring(punto)}';
}

/// Lo escrito en una celda, convertido al tipo de la columna. `ok` es falso
/// si no se puede leer (la celda vuelve a su valor). Vacío es un valor válido:
/// deja la celda sin dato.
({bool ok, Object? valor}) leerCeldaBan(BanTipoDato tipo, String texto) {
  final t = texto.trim();
  if (t.isEmpty) return (ok: true, valor: null);
  return switch (tipo) {
    BanTipoDato.texto => (ok: true, valor: t),
    BanTipoDato.entero => _resultado(int.tryParse(t)),
    BanTipoDato.decimal => _resultado(_decimal(t)),
    BanTipoDato.fecha => _resultado(_leerFecha(t)),
  };
}

/// Qué se espera en una columna, para el aviso cuando no se pudo leer.
String formatoEsperadoBan(BanTipoDato tipo) => switch (tipo) {
  BanTipoDato.texto => 'texto',
  BanTipoDato.entero => 'un número entero',
  BanTipoDato.decimal => 'un monto, por ejemplo 1500.50',
  BanTipoDato.fecha => 'una fecha dd/mm/aaaa',
};

({bool ok, Object? valor}) _resultado(Object? v) => (ok: v != null, valor: v);

/// Acepta `1500.50`, `1500,50`, `1,500.50` y `1.500,50`: el último separador
/// es el decimal y los demás se descartan.
double? _decimal(String t) {
  final limpio = t.replaceAll(RegExp(r'[\s]'), '');
  final ultimo = limpio.lastIndexOf(RegExp(r'[.,]'));
  if (ultimo < 0) return double.tryParse(limpio);
  final entera = limpio.substring(0, ultimo).replaceAll(RegExp(r'[.,]'), '');
  final decimales = limpio.substring(ultimo + 1);
  // «1.500» o «12,345» (un solo separador, 1 a 3 cifras delante que no
  // empiezan en 0 y 3 detrás) es separador de miles; «0.125» sigue decimal.
  if (decimales.length == 3 &&
      !limpio.contains(RegExp(r'[.,].*[.,]')) &&
      RegExp(r'^-?[1-9]\d{0,2}$').hasMatch(entera)) {
    return double.tryParse('$entera$decimales');
  }
  return double.tryParse('$entera.$decimales');
}

final RegExp _formatoFecha = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4})$');

/// `dd/mm/aaaa` (también con `-` o `.`); null si no es una fecha real.
DateTime? _leerFecha(String t) {
  final m = _formatoFecha.firstMatch(t);
  if (m == null) return null;
  final dia = int.parse(m[1]!);
  final mes = int.parse(m[2]!);
  final anio = int.parse(m[3]!);
  final f = DateTime(anio, mes, dia);
  // DateTime(2026, 2, 30) da el 2 de marzo: se rechaza en vez de corregirlo.
  if (f.year != anio || f.month != mes || f.day != dia) return null;
  return f;
}

String _fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/'
    '${f.month.toString().padLeft(2, '0')}/${f.year}';
