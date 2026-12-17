/// El PDF del reporte de articulos del escenario de tipos. Se arma en el
/// cliente con las filas ya cargadas.
///
/// Dos pasos, los dos puros y sin pantalla:
/// 1. [armarDatosPdfEscenario] decide QUE se imprime: solo articulos con
///    disponible mayor a cero (siempre), el grupo y el buscador activos, las
///    listas de precio que tienen algun valor, que articulos cambian y cuales
///    no, y el efecto en el costo de cada tipo.
/// 2. [generarPdfEscenario] lo dibuja: siempre A3 horizontal (las listas de
///    precio no caben en A4).
///
/// Orden del documento: la pagina 1 es un resumen (cuanto y que cambia), luego
/// los articulos que cambian agrupados por gramaje y, en hoja nueva, los que
/// no cambian en gris para que no compitan.
///
/// La fuente por defecto del pdf es Helvetica: solo dibuja Latin-1. Por eso no
/// hay flechas ni simbolos: el cambio se dibuja con dos cajas de color y la
/// palabra "pasa a", y todo texto que viene de la base pasa por [_latin1].
library;

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:bosque_flutter/core/utils/escenario_filtros.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';

/// Nombre que se imprime cuando no hay escenario elegido.
const String nombreSinCambiosPdf = 'Sin cambios (real)';

/// Un gramaje que el escenario tiene en un tipo distinto del real.
class CambioPdfEscenario {
  const CambioPdfEscenario({
    required this.grupo,
    required this.gramaje,
    required this.tipoReal,
    required this.tipoEscenario,
  });

  final String grupo;
  final String gramaje;
  final String tipoReal;
  final String tipoEscenario;

  String get texto => '$grupo $gramaje g: $tipoReal pasa a $tipoEscenario';
}

/// Un movimiento del escenario: los articulos de un grupo que pasan de un tipo
/// a otro. El reporte de articulos no trae el gramaje de cada articulo, asi que
/// se agrupa por (grupo, tipo real, tipo del escenario); los gramajes que
/// hacen ese mismo movimiento se listan juntos. Lo normal es un solo gramaje.
class MovimientoPdfEscenario {
  const MovimientoPdfEscenario({
    required this.grupo,
    required this.gramajes,
    required this.tipoReal,
    required this.tipoEscenario,
    required this.toneladas,
    required this.filas,
  });

  final String grupo;

  /// Gramajes legibles ("90", "115.5") que hacen este movimiento; vacio si
  /// solo se conoce por sus articulos.
  final List<String> gramajes;
  final String tipoReal;
  final String tipoEscenario;

  /// Suma de las toneladas de sus gramajes (la tabla de gramajes, sin filtro
  /// de buscador).
  final double toneladas;

  /// Articulos con disponible que cambian, ordenados por familia y codigo.
  final List<EscenarioArticuloEntity> filas;

  int get articulos => filas.length;
  int get familias => filas.map((a) => a.codigoFamilia).toSet().length;

  /// "90 g" o "90 g, 115 g"; "-" si no se conoce el gramaje.
  String get gramajesTexto =>
      gramajes.isEmpty ? '-' : gramajes.map((g) => '$g g').join(', ');

  /// "Couche 90 g: LIVIANO pasa a PESADO".
  String get titulo {
    final cambiaTipo = tipoReal != tipoEscenario;
    final que =
        cambiaTipo
            ? '$tipoReal pasa a $tipoEscenario'
            : 'el tipo NO cambia, pero si el costo promedio (sale o entra un gramaje de su tipo)';
    final cuales =
        gramajes.isEmpty ? '' : ' ${gramajes.map((g) => '$g g').join(' y ')}';
    return '$grupo$cuales: $que';
  }

  /// El titulo mas la cuenta: "Couche 90 g: LIVIANO pasa a PESADO - 32 articulos".
  String get tituloConArticulos =>
      '$titulo - $articulos ${articulos == 1 ? 'artículo' : 'artículos'}';
}

/// Que paso con el costo de una fila en el escenario.
enum TonoCosto {
  /// El costo promedio sube.
  sube,

  /// El costo promedio baja.
  baja,

  /// Cambia el tipo pero el costo queda igual.
  tipo,

  /// Nada cambia.
  igual,
}

/// Diferencias menores a medio centavo son ruido de redondeo.
const double _tolerancia = 0.005;

/// El tono de una diferencia de costo (escenario menos real). [cambiaTipo]
/// decide el amarillo cuando el costo no se mueve.
TonoCosto tonoDeCosto(double? diferencia, {required bool cambiaTipo}) {
  if (diferencia != null && diferencia > _tolerancia) return TonoCosto.sube;
  if (diferencia != null && diferencia < -_tolerancia) return TonoCosto.baja;
  return cambiaTipo ? TonoCosto.tipo : TonoCosto.igual;
}

TonoCosto tonoDeFila(EscenarioArticuloEntity a) =>
    tonoDeCosto(a.diferencia, cambiaTipo: a.cambiaDeTipo);

/// Una fila del reporte lleva cambio si su costo se mueve o su tipo cambia.
bool filaConCambio(EscenarioArticuloEntity a) =>
    tonoDeFila(a) != TonoCosto.igual;

/// Como queda un precio frente al costo promedio de su fila.
enum EstadoPrecio {
  /// Sin nada que marcar (o sin costo con que comparar).
  normal,

  /// Vende por debajo del costo del escenario y NO estaba por debajo del
  /// real: es culpa del escenario. Texto rojo en negrita y fondo rojo fuerte.
  bajoCostoEscenario,

  /// Ya estaba por debajo del costo real: no es culpa del escenario. Solo
  /// texto rojo.
  bajoCostoReal,
}

bool _hayCosto(double? c) => c != null && c > 0;

/// Compara [precio] con los costos de [a] (los dos en USD por tonelada, como
/// el precio). Con costo nulo o cero no se colorea.
EstadoPrecio estadoDePrecio(double? precio, EscenarioArticuloEntity a) {
  final esc = a.costoPromedioEscenario;
  if (precio == null || !_hayCosto(esc) || precio >= esc!) {
    return EstadoPrecio.normal;
  }
  final real = a.costoPromedioReal;
  return _hayCosto(real) && precio < real!
      ? EstadoPrecio.bajoCostoReal
      : EstadoPrecio.bajoCostoEscenario;
}

/// Todo lo que el PDF imprime, ya decidido.
class DatosPdfEscenario {
  const DatosPdfEscenario({
    required this.nombreEscenario,
    required this.generado,
    required this.fechaCorte,
    required this.grupo,
    required this.busqueda,
    required this.cambios,
    required this.movimientos,
    required this.resultado,
    required this.filas,
    required this.listas,
  });

  final String nombreEscenario;
  final DateTime generado;

  /// Null: la foto de costos nunca se cargo.
  final DateTime? fechaCorte;

  /// Filtros de pantalla que se imprimen en el encabezado. Vacio: sin filtro.
  final String grupo;
  final String busqueda;

  /// Un renglon por gramaje que el escenario cambia (sin filtros: es un hecho
  /// del escenario, no de lo que se imprime).
  final List<CambioPdfEscenario> cambios;

  /// Los mismos cambios agrupados por movimiento, cada uno con sus articulos
  /// con disponible que cambian. Ordenados por grupo y gramaje.
  final List<MovimientoPdfEscenario> movimientos;
  final List<EscenarioResultadoEntity> resultado;

  /// Solo articulos con disponible mayor a cero.
  final List<EscenarioArticuloEntity> filas;

  /// Las listas de precio que se imprimen, de 1 a 12: solo las que tienen al
  /// menos un valor entre las [filas].
  final List<int> listas;

  bool get tieneCambios => cambios.isNotEmpty;

  /// Los movimientos de la tabla "QUE CAMBIA": los que mueven un gramaje o
  /// cambian de tipo. Un articulo que solo cambia de costo (mismo tipo, sin
  /// gramaje) se imprime con los que cambian pero no es un movimiento.
  List<MovimientoPdfEscenario> get queCambia => [
    for (final m in movimientos)
      if (m.gramajes.isNotEmpty || m.tipoReal != m.tipoEscenario) m,
  ];

  /// Articulos con disponible que cambian, en el orden en que se imprimen:
  /// por movimiento (grupo y gramaje), familia y codigo.
  List<EscenarioArticuloEntity> get filasConCambio => [
    for (final m in movimientos) ...m.filas,
  ];

  /// Articulos con disponible que no cambian, por grupo, familia y codigo.
  List<EscenarioArticuloEntity> get filasSinCambio => [
    for (final a in filas)
      if (!filaConCambio(a)) a,
  ]..sort((a, b) {
    final g = compararNatural(a.grpFam, b.grpFam);
    if (g != 0) return g;
    final f = a.codigoFamilia.compareTo(b.codigoFamilia);
    return f != 0 ? f : compararNatural(a.codArticulo, b.codArticulo);
  });

  int get conCambio => filasConCambio.length;
  int get sinCambio => filas.length - conCambio;

  /// Tipos cuyo costo promedio se mueve con el escenario.
  List<EscenarioResultadoEntity> get efectos => _ordenarResultado([
    for (final r in resultado)
      if (_mueveCosto(r)) r,
  ]);

  /// Tipos cuyo costo queda igual.
  List<EscenarioResultadoEntity> get sinEfecto => _ordenarResultado([
    for (final r in resultado)
      if (!_mueveCosto(r)) r,
  ]);

  /// La linea gris del pie: "Sin cambio: MEDIANO B 868.41, PESADO 866.08".
  /// Con varios grupos cada tipo lleva el suyo. Vacia si no hay tipos asi.
  String get textoSinEfecto {
    final rows = sinEfecto;
    if (rows.isEmpty) return '';
    final variosGrupos =
        rows.map((r) => r.grpFam).toSet().length > 1 ||
        resultado.map((r) => r.grpFam).toSet().length > 1;
    final partes = [
      for (final r in rows)
        '${variosGrupos ? '${r.grpFam} ' : ''}${r.tipo} '
            '${r.costoReal == null ? 'sin costo' : _fmtImporte.format(r.costoReal)}',
    ];
    return 'Sin cambio: ${partes.join(', ')}';
  }

  /// Hay artículos que no cambian de tipo pero sí de costo (por los gramajes
  /// que salen o entran a su tipo): hay que explicarlo a quien lee.
  bool get hayCostoSinCambioDeTipo =>
      filas.any((a) => !a.cambiaDeTipo && filaConCambio(a));

  /// Las lineas del recuadro "por que cambia el costo", en lenguaje comun y
  /// con los numeros de este escenario. Vacio si no hace falta.
  List<String> get explicacionCostoSinTipo {
    if (!hayCostoSinCambioDeTipo) return const [];
    final mueven = [
      for (final m in queCambia)
        if (m.tipoReal != m.tipoEscenario) m,
    ];
    return [
      'El costo promedio de un tipo se calcula con TODOS los gramajes que '
          'tiene ese tipo, según sus toneladas y sus dólares.',
      for (final m in mueven.take(3))
        '${m.grupo} ${m.gramajesTexto}: sale del promedio de ${m.tipoReal} y '
            'entra al de ${m.tipoEscenario}.',
      for (final r in efectos.take(4))
        if (r.costoReal != null && r.costoEscenario != null)
          'Por eso el costo de ${r.grpFam} ${r.tipo} pasa de '
              '${_fmtImporte.format(r.costoReal)} a '
              '${_fmtImporte.format(r.costoEscenario)} (${_signo(r.diferencia)}).',
      'Los artículos que se quedan en ese tipo muestran el costo nuevo aunque '
          'nadie los tocó: aparecen con fondo de color y las dos cajas de tipo '
          'IGUALES (por ejemplo LIVIANO y LIVIANO). Su tipo NO cambia; solo '
          'cambia el costo con el que se comparan sus precios.',
    ];
  }

  /// Siempre A3: con las columnas de precio no cabe en A4 sin cortar texto.
  bool get esA3 => true;
  PdfPageFormat get formato =>
      (esA3 ? PdfPageFormat.a3 : PdfPageFormat.a4).landscape;

  int _contar(TonoCosto t) => filas.where((a) => tonoDeFila(a) == t).length;
  int get suben => _contar(TonoCosto.sube);
  int get bajan => _contar(TonoCosto.baja);
  int get cambianSoloTipo => _contar(TonoCosto.tipo);

  int _celdas(EstadoPrecio e) =>
      [
        for (final a in filas)
          for (final l in listas)
            if (estadoDePrecio(_precioDe(a, l), a) == e) 1,
      ].length;

  /// Celdas de precio que el escenario deja por debajo del costo.
  int get celdasEnPerdida => _celdas(EstadoPrecio.bajoCostoEscenario);

  /// Celdas que ya estaban por debajo del costo real.
  int get celdasBajoCostoReal => _celdas(EstadoPrecio.bajoCostoReal);

  /// Articulos con al menos una lista en perdida por el escenario.
  int get articulosEnPerdida =>
      filas
          .where(
            (a) => listas.any(
              (l) =>
                  estadoDePrecio(_precioDe(a, l), a) ==
                  EstadoPrecio.bajoCostoEscenario,
            ),
          )
          .length;
}

bool _mueveCosto(EscenarioResultadoEntity r) {
  final d = r.diferencia;
  return d != null && d.abs() > _tolerancia;
}

List<EscenarioResultadoEntity> _ordenarResultado(
  List<EscenarioResultadoEntity> rows,
) =>
    rows..sort((a, b) {
      final g = compararNatural(a.grpFam, b.grpFam);
      return g != 0 ? g : compararNatural(a.tipo, b.tipo);
    });

/// Acumulador de un movimiento mientras se arma.
class _Acum {
  _Acum(this.grupo, this.tipoReal, this.tipoEscenario);
  final String grupo;
  final String tipoReal;
  final String tipoEscenario;
  final List<String> gramajes = [];
  final List<EscenarioArticuloEntity> filas = [];
  double toneladas = 0;
}

String _llave(String grupo, String real, String escenario) =>
    '$grupo\u0000$real\u0000$escenario';

/// Decide que se imprime. [articulos] es todo el reporte cargado; el
/// disponible mayor a cero se exige siempre, tenga o no puesto el interruptor
/// de la pantalla.
DatosPdfEscenario armarDatosPdfEscenario({
  required String nombre,
  required List<EscenarioArticuloEntity> articulos,
  required List<EscenarioGramajeEntity> gramajes,
  required List<EscenarioResultadoEntity> resultado,
  required DateTime? fechaCorte,
  String grupo = '',
  String busqueda = '',
  DateTime? generado,
}) {
  final cambiados = [
    for (final g in gramajes)
      if (g.cambiado) g,
  ];
  final cambios = [
    for (final g in cambiados)
      CambioPdfEscenario(
        grupo: g.grpFam,
        gramaje: g.gramajeLegible,
        tipoReal: g.tipoReal,
        tipoEscenario: g.tipoEscenario,
      ),
  ]..sort((a, b) {
    final c = compararNatural(a.grupo, b.grupo);
    return c != 0 ? c : compararNatural(a.gramaje, b.gramaje);
  });

  final filas = filtrarArticulosEscenario(
    articulos,
    grupo: grupo,
    busqueda: busqueda,
    soloDisponible: true,
  );

  // Un movimiento por (grupo, tipo real, tipo del escenario): sale de los
  // gramajes cambiados y de los articulos que cambian.
  final acum = <String, _Acum>{};
  _Acum de(String g, String r, String e) =>
      acum.putIfAbsent(_llave(g, r, e), () => _Acum(g, r, e));
  for (final g in cambiados) {
    final m = de(g.grpFam, g.tipoReal, g.tipoEscenario);
    m.gramajes.add(g.gramajeLegible);
    m.toneladas += g.toneladas;
  }
  for (final a in filas.where(filaConCambio)) {
    de(a.grpFam, a.tipoReal, a.tipoEscenario).filas.add(a);
  }

  final movimientos = [
    for (final m in acum.values)
      MovimientoPdfEscenario(
        grupo: m.grupo,
        gramajes: [...m.gramajes]..sort(compararNatural),
        tipoReal: m.tipoReal,
        tipoEscenario: m.tipoEscenario,
        toneladas: m.toneladas,
        filas: [...m.filas]..sort((a, b) {
          final f = a.codigoFamilia.compareTo(b.codigoFamilia);
          return f != 0 ? f : compararNatural(a.codArticulo, b.codArticulo);
        }),
      ),
  ]..sort((a, b) {
    final g = compararNatural(a.grupo, b.grupo);
    if (g != 0) return g;
    final p = compararNatural(
      a.gramajes.isEmpty ? '' : a.gramajes.first,
      b.gramajes.isEmpty ? '' : b.gramajes.first,
    );
    if (p != 0) return p;
    final t = compararNatural(a.tipoReal, b.tipoReal);
    return t != 0 ? t : compararNatural(a.tipoEscenario, b.tipoEscenario);
  });

  return DatosPdfEscenario(
    nombreEscenario: nombre.isEmpty ? nombreSinCambiosPdf : nombre,
    generado: generado ?? DateTime.now(),
    fechaCorte: fechaCorte,
    grupo: grupo,
    busqueda: busqueda.trim(),
    cambios: cambios,
    movimientos: movimientos,
    // Con un grupo elegido, el costo por tipo tambien es solo de ese grupo.
    resultado: [
      for (final r in resultado)
        if (grupo.isEmpty || r.grpFam == grupo) r,
    ],
    filas: filas,
    // No se imprimen columnas vacias.
    listas: [
      for (var l = 1; l <= 12; l++)
        if (filas.any((a) => a.precios.length >= l && _precioDe(a, l) != null))
          l,
    ],
  );
}

final NumberFormat _fmtImporte = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _fmtCantidad = NumberFormat('#,##0.##', 'en_US');
final NumberFormat _fmtToneladas = NumberFormat('#,##0.0', 'en_US');
final DateFormat _fmtFechaHora = DateFormat('dd/MM/yyyy HH:mm');

/// La fuente por defecto solo dibuja Latin-1: lo demas se cambia por algo
/// parecido o por "?".
String _latin1(String t) {
  const parecidos = {
    '–': '-',
    '—': '-',
    '‘': "'",
    '’': "'",
    '“': '"',
    '”': '"',
    '→': ' a ',
    '…': '...',
  };
  final sb = StringBuffer();
  for (final r in t.runes) {
    final c = String.fromCharCode(r);
    sb.write(r <= 255 ? c : (parecidos[c] ?? '?'));
  }
  return sb.toString();
}

String _costo(double? v) => v == null ? '-' : _fmtImporte.format(v);
String _cantidad(double? v) => v == null ? '-' : _fmtCantidad.format(v);
String _signo(double? v) =>
    v == null ? '-' : '${v > _tolerancia ? '+' : ''}${_fmtImporte.format(v)}';
String _porcentaje(double? v) =>
    v == null ? '-' : '${v > _tolerancia ? '+' : ''}${_fmtImporte.format(v)} %';

const double _tamano = 7.5;
const double _tamanoPrecio = 6.5;

// Colores suaves: se distinguen en pantalla y, junto con las palabras, en
// blanco y negro.
const PdfColor _colorSube = PdfColors.red100;
const PdfColor _colorBaja = PdfColors.green100;
const PdfColor _colorTipo = PdfColors.yellow100;
const PdfColor _colorPerdida = PdfColors.red300;
const PdfColor _textoRojo = PdfColors.red900;
const PdfColor _textoVerde = PdfColors.green900;
const PdfColor _colorAviso = PdfColors.amber300;
const PdfColor _colorBarra = PdfColors.amber100;
const PdfColor _colorTipoActual = PdfColors.grey300;
const PdfColor _colorTipoNuevo = PdfColors.amber400;
const PdfColor _gris = PdfColors.grey600;

PdfColor? _fondoDeTono(TonoCosto t) => switch (t) {
  TonoCosto.sube => _colorSube,
  TonoCosto.baja => _colorBaja,
  TonoCosto.tipo => _colorTipo,
  TonoCosto.igual => null,
};

PdfColor? _textoDeTono(TonoCosto t) => switch (t) {
  TonoCosto.sube => _textoRojo,
  TonoCosto.baja => _textoVerde,
  _ => null,
};

/// Dibuja el PDF. [comprimir] en false deja el texto legible dentro de los
/// bytes (las pruebas lo usan para buscarlo).
Future<Uint8List> generarPdfEscenario(
  DatosPdfEscenario d, {
  bool comprimir = true,
}) async {
  final doc = pw.Document(
    compress: comprimir,
    title: 'Escenario de tipos',
    author: 'Bosque',
  );
  final negrita = pw.TextStyle(
    fontSize: _tamano,
    fontWeight: pw.FontWeight.bold,
  );
  const normal = pw.TextStyle(fontSize: _tamano);
  const der = pw.TextAlign.right;

  // Con alineacion "full" la celda llena el alto de la fila: el fondo no queda
  // cortado cuando el nombre del articulo ocupa dos lineas.
  pw.Widget celda(
    String t, {
    pw.TextAlign alinear = pw.TextAlign.left,
    bool fuerte = false,
    PdfColor? fondo,
    PdfColor? color,
  }) {
    final texto = pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2.5),
      child: pw.Text(
        _latin1(t),
        textAlign: alinear,
        style: (fuerte ? negrita : normal).copyWith(color: color),
      ),
    );
    return fondo == null ? texto : pw.Container(color: fondo, child: texto);
  }

  pw.Widget celdaPrecio(
    double? precio,
    EscenarioArticuloEntity a, {
    required bool sinCambio,
  }) {
    // En la seccion sin cambio nada se pinta: todo va en gris.
    final estado = sinCambio ? EstadoPrecio.normal : estadoDePrecio(precio, a);
    final estilo = pw.TextStyle(
      fontSize: _tamanoPrecio,
      fontWeight:
          estado == EstadoPrecio.bajoCostoEscenario
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
      color:
          sinCambio
              ? _gris
              : (estado == EstadoPrecio.normal ? null : _textoRojo),
    );
    final texto = pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2.5),
      child: pw.Text(_costo(precio), textAlign: der, style: estilo),
    );
    return estado == EstadoPrecio.bajoCostoEscenario
        ? pw.Container(color: _colorPerdida, child: texto)
        : texto;
  }

  // Una caja con el nombre de un tipo. Ocupa el ancho que le dan.
  pw.Widget caja(String t, PdfColor fondo, {bool fuerte = false}) =>
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        decoration: pw.BoxDecoration(
          color: fondo,
          border: pw.Border.all(width: 0.6, color: PdfColors.grey700),
          borderRadius: pw.BorderRadius.circular(2),
        ),
        child: pw.Center(
          heightFactor: 1,
          child: pw.Text(
            _latin1(t),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 7,
              fontWeight: fuerte ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      );

  // "antes" gris y "despues" de color; entre ambas, "pasa a" si se pide.
  pw.Widget cajasDeTipo(
    String antes,
    String despues, {
    bool conPasaA = false,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
    child: pw.Row(
      children: [
        pw.Expanded(child: caja(antes, _colorTipoActual)),
        if (conPasaA)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4),
            child: pw.Text('pasa a', style: negrita),
          )
        else
          pw.SizedBox(width: 3),
        pw.Expanded(child: caja(despues, _colorTipoNuevo, fuerte: true)),
      ],
    ),
  );

  final filtros = [
    'Grupo: ${d.grupo.isEmpty ? 'todos' : d.grupo}',
    if (d.busqueda.isNotEmpty) 'Búsqueda: "${d.busqueda}"',
    'Solo artículos con disponible mayor a cero',
  ].join('  |  ');

  // Titulo y datos, chicos: lo que manda es el banner de abajo.
  final cabecera = pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        'Escenario de tipos - Reporte de artículos',
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        _latin1(
          'Escenario: ${d.nombreEscenario}   |   '
          'Generado: ${_fmtFechaHora.format(d.generado)}   |   '
          '${d.fechaCorte == null ? 'Costos de SAP: nunca se cargaron' : 'Costos de SAP al ${_fmtFechaHora.format(d.fechaCorte!)}'}',
        ),
        style: const pw.TextStyle(fontSize: 8),
      ),
      pw.SizedBox(height: 1),
      pw.Text(
        _latin1('Filtros: $filtros'),
        style: const pw.TextStyle(fontSize: 7.5),
      ),
    ],
  );

  // El banner: en 5 segundos se ve si el escenario cambia algo y cuanto.
  final n = d.cambios.length;
  final m = d.conCambio;
  final banner = pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: d.tieneCambios ? _colorAviso : PdfColors.grey200,
      border: pw.Border.all(width: d.tieneCambios ? 2 : 0.5),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          d.tieneCambios
              ? 'ESTE ESCENARIO CAMBIA $n ${n == 1 ? 'GRAMAJE' : 'GRAMAJES'}'
              : 'SIN CAMBIOS: el escenario es igual a lo real',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        if (d.tieneCambios) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            _latin1(
              '$m ${m == 1 ? 'ARTÍCULO CON DISPONIBLE' : 'ARTÍCULOS CON DISPONIBLE'}',
            ),
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Resumen de los ${d.filas.length} artículos con disponible: '
            '${d.suben} suben de costo, ${d.bajan} bajan, '
            '${d.cambianSoloTipo} cambian de tipo con el mismo costo.',
            style: negrita,
          ),
          if (d.listas.isNotEmpty)
            pw.Text(
              'Precios por debajo del costo por el escenario: '
              '${d.articulosEnPerdida} '
              '${d.articulosEnPerdida == 1 ? 'artículo' : 'artículos'} '
              '(${d.celdasEnPerdida} '
              '${d.celdasEnPerdida == 1 ? 'celda' : 'celdas'} de lista).',
              style: negrita,
            ),
        ],
      ],
    ),
  );

  // La leyenda: un cuadrito por cada color que de verdad se usa.
  pw.Widget cuadro(PdfColor? fondo, {String muestra = '', PdfColor? letra}) =>
      pw.Container(
        width: 16,
        height: 10,
        alignment: pw.Alignment.center,
        decoration: pw.BoxDecoration(
          color: fondo,
          border: pw.Border.all(width: 0.5),
        ),
        child:
            muestra.isEmpty
                ? null
                : pw.Text(
                  muestra,
                  style: pw.TextStyle(
                    fontSize: 6.5,
                    color: letra,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
      );
  pw.Widget item(pw.Widget marca, String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        marca,
        pw.SizedBox(width: 4),
        pw.Text(_latin1(t), style: const pw.TextStyle(fontSize: 7.5)),
      ],
    ),
  );
  final leyenda = [
    if (d.tieneCambios) ...[
      item(cuadro(_colorTipoActual), 'Tipo actual'),
      item(cuadro(_colorTipoNuevo), 'Tipo nuevo en el escenario'),
    ],
    if (d.suben > 0) item(cuadro(_colorSube), 'Costo sube'),
    if (d.bajan > 0) item(cuadro(_colorBaja), 'Costo baja'),
    if (d.cambianSoloTipo > 0)
      item(cuadro(_colorTipo), 'Cambia el tipo, costo igual'),
    if (d.celdasEnPerdida > 0)
      item(
        cuadro(_colorPerdida, muestra: '9', letra: _textoRojo),
        'Precio por debajo del costo en el escenario',
      ),
    if (d.celdasBajoCostoReal > 0)
      item(
        cuadro(null, muestra: '9', letra: _textoRojo),
        'Precio por debajo del costo real',
      ),
  ];

  pw.Widget titulo(String t, {double tamano = 11}) => pw.Text(
    _latin1(t),
    style: pw.TextStyle(fontSize: tamano, fontWeight: pw.FontWeight.bold),
  );

  // QUE CAMBIA: un renglon por movimiento (un gramaje, salvo que varios
  // hagan el mismo cambio).
  pw.Widget tablaQueCambia() => pw.Table(
    border: pw.TableBorder.all(width: 0.3),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
    columnWidths: const {
      0: pw.FlexColumnWidth(2),
      1: pw.FlexColumnWidth(1.6),
      2: pw.FlexColumnWidth(3.4),
      3: pw.FlexColumnWidth(1.6),
      4: pw.FlexColumnWidth(1.1),
      5: pw.FlexColumnWidth(1.3),
    },
    children: [
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          celda('Grupo', fuerte: true),
          celda('Gramaje', fuerte: true),
          celda('Tipo actual  /  Tipo nuevo', fuerte: true),
          celda('Artículos con disponible', fuerte: true, alinear: der),
          celda('Familias', fuerte: true, alinear: der),
          celda('Toneladas', fuerte: true, alinear: der),
        ],
      ),
      for (final mv in d.queCambia)
        pw.TableRow(
          children: [
            celda(mv.grupo, fuerte: true),
            celda(mv.gramajesTexto, fuerte: true),
            cajasDeTipo(mv.tipoReal, mv.tipoEscenario, conPasaA: true),
            celda('${mv.articulos}', alinear: der),
            celda('${mv.familias}', alinear: der),
            celda(_fmtToneladas.format(mv.toneladas), alinear: der),
          ],
        ),
    ],
  );

  // EFECTO EN EL COSTO: solo los tipos cuyo costo se mueve.
  pw.Widget tablaEfecto() => pw.Table(
    border: pw.TableBorder.all(width: 0.3),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
    columnWidths: const {
      0: pw.FlexColumnWidth(2.2),
      1: pw.FlexColumnWidth(1.8),
      2: pw.FlexColumnWidth(1.5),
      3: pw.FlexColumnWidth(1.5),
      4: pw.FlexColumnWidth(1.5),
      5: pw.FlexColumnWidth(1.1),
    },
    children: [
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          celda('Grupo', fuerte: true),
          celda('Tipo', fuerte: true),
          celda('Costo actual SAP', fuerte: true, alinear: der),
          celda('Costo escenario', fuerte: true, alinear: der),
          celda('Diferencia', fuerte: true, alinear: der),
          celda('%', fuerte: true, alinear: der),
        ],
      ),
      for (final r in d.efectos)
        () {
          final tono = tonoDeCosto(r.diferencia, cambiaTipo: false);
          final fondo = _fondoDeTono(tono);
          final letra = _textoDeTono(tono);
          return pw.TableRow(
            children: [
              celda(r.grpFam),
              celda(r.tipo, fuerte: true),
              celda(_costo(r.costoReal), alinear: der),
              celda(_costo(r.costoEscenario), alinear: der),
              celda(
                _signo(r.diferencia),
                alinear: der,
                fuerte: true,
                fondo: fondo,
                color: letra,
              ),
              celda(
                _porcentaje(r.diferenciaPct),
                alinear: der,
                fuerte: true,
                fondo: fondo,
                color: letra,
              ),
            ],
          );
        }(),
    ],
  );

  // Tabla de articulos. [sinCambio] la deja toda en gris, sin cajas, sin
  // colores. El encabezado se repite en cada hoja.
  pw.Widget tablaArticulos(
    List<EscenarioArticuloEntity> rows, {
    required bool sinCambio,
  }) {
    // Las listas con muchos precios achican la columna para que quepan.
    final ancho = d.listas.length > 8 ? 38.0 : 44.0;
    final colorFondo = sinCambio ? PdfColors.grey100 : PdfColors.grey300;
    final colorLetra = sinCambio ? _gris : null;
    final columnas = <pw.Widget>[
      celda('Familia', fuerte: true, color: colorLetra),
      celda('Código', fuerte: true, color: colorLetra),
      celda('Artículo', fuerte: true, color: colorLetra),
      celda(
        'Disponible (3 empresas)',
        fuerte: true,
        alinear: der,
        color: colorLetra,
      ),
      celda('Disp. / ton', fuerte: true, alinear: der, color: colorLetra),
      celda(
        sinCambio ? 'Tipo' : 'TIPO (antes / después)',
        fuerte: true,
        color: colorLetra,
      ),
      celda(
        'Costo promedio SAP',
        fuerte: true,
        alinear: der,
        color: colorLetra,
      ),
      celda('Costo escenario', fuerte: true, alinear: der, color: colorLetra),
      celda('Diferencia', fuerte: true, alinear: der, color: colorLetra),
      for (final l in d.listas)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 2.5),
          child: pw.Text(
            'Precio $l',
            textAlign: der,
            style: pw.TextStyle(
              fontSize: _tamanoPrecio,
              fontWeight: pw.FontWeight.bold,
              color: colorLetra,
            ),
          ),
        ),
      celda('Costo TM', fuerte: true, alinear: der, color: colorLetra),
    ];
    // Anchos fijos para que ninguna palabra del encabezado se parta; solo
    // familia y articulo se reparten lo que sobra.
    final anchos = <int, pw.TableColumnWidth>{};
    var i = 0;
    anchos[i++] = const pw.FlexColumnWidth(1.1); // familia
    anchos[i++] = const pw.FixedColumnWidth(54); // codigo
    anchos[i++] = const pw.FlexColumnWidth(2.4); // articulo
    anchos[i++] = const pw.FixedColumnWidth(58); // disponible
    anchos[i++] = const pw.FixedColumnWidth(46); // disponible por tonelada
    anchos[i++] = pw.FixedColumnWidth(sinCambio ? 62 : 118); // tipo
    anchos[i++] = const pw.FixedColumnWidth(52); // costo promedio SAP
    anchos[i++] = const pw.FixedColumnWidth(52); // costo escenario
    anchos[i++] = const pw.FixedColumnWidth(54); // diferencia
    for (var k = 0; k < d.listas.length; k++) {
      anchos[i++] = pw.FixedColumnWidth(ancho);
    }
    anchos[i++] = const pw.FixedColumnWidth(46); // costo TM

    return pw.Table(
      border: pw.TableBorder.all(
        width: 0.3,
        color: sinCambio ? PdfColors.grey400 : PdfColors.black,
      ),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      columnWidths: anchos,
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: colorFondo),
          children: columnas,
        ),
        for (final a in rows)
          () {
            final tono = tonoDeFila(a);
            final fondo = sinCambio ? null : _fondoDeTono(tono);
            final letraDif = sinCambio ? _gris : _textoDeTono(tono);
            return pw.TableRow(
              decoration: fondo == null ? null : pw.BoxDecoration(color: fondo),
              children: [
                celda('${a.grpFam} / ${a.codigoFamilia}', color: colorLetra),
                celda(a.codArticulo, color: colorLetra),
                celda(a.datoArt, color: colorLetra),
                celda(_cantidad(a.disponible), alinear: der, color: colorLetra),
                celda(
                  _costo(a.disponiblePorTonelada),
                  alinear: der,
                  color: colorLetra,
                ),
                sinCambio
                    ? celda(a.tipoReal, color: colorLetra)
                    : cajasDeTipo(a.tipoReal, a.tipoEscenario),
                celda(
                  _costo(a.costoPromedioReal),
                  alinear: der,
                  color: colorLetra,
                ),
                celda(
                  _costo(a.costoPromedioEscenario),
                  alinear: der,
                  color: colorLetra,
                ),
                celda(
                  _signo(a.diferencia),
                  alinear: der,
                  fuerte: !sinCambio && filaConCambio(a),
                  color: letraDif,
                ),
                for (final l in d.listas)
                  celdaPrecio(_precioDe(a, l), a, sinCambio: sinCambio),
                celda(_costo(a.costoTM), alinear: der, color: colorLetra),
              ],
            );
          }(),
      ],
    );
  }

  // La barra que abre cada gramaje cambiado.
  pw.Widget barra(MovimientoPdfEscenario mv) => pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: pw.BoxDecoration(
      color: _colorBarra,
      border: pw.Border.all(width: 0.6),
    ),
    child: pw.Text(
      _latin1(mv.tituloConArticulos),
      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
    ),
  );

  final conMovimientos = d.movimientos.where((mv) => mv.filas.isNotEmpty);
  final sinCambio = d.filasSinCambio;

  doc.addPage(
    pw.MultiPage(
      pageFormat: d.formato,
      margin: const pw.EdgeInsets.all(20),
      footer:
          (ctx) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                _latin1(
                  'Escenario: ${d.nombreEscenario}  |  '
                  '${d.filas.length} artículos, ${d.conCambio} con cambio',
                ),
                style: const pw.TextStyle(fontSize: 7),
              ),
              pw.Text(
                'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 7),
              ),
            ],
          ),
      build:
          (ctx) => [
            // Pagina 1: el resumen.
            cabecera,
            pw.SizedBox(height: 8),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: banner),
                if (leyenda.isNotEmpty) ...[
                  pw.SizedBox(width: 14),
                  pw.SizedBox(
                    width: 270,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        titulo('Colores', tamano: 8),
                        pw.SizedBox(height: 3),
                        ...leyenda,
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (d.queCambia.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              titulo('QUÉ CAMBIA'),
              pw.SizedBox(height: 3),
              tablaQueCambia(),
            ],
            if (d.resultado.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              titulo('EFECTO EN EL COSTO PROMEDIO (USD por tonelada)'),
              pw.SizedBox(height: 3),
              if (d.efectos.isNotEmpty)
                tablaEfecto()
              else
                pw.Text('Ningún tipo cambia de costo.', style: normal),
              if (d.textoSinEfecto.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  _latin1(d.textoSinEfecto),
                  style: const pw.TextStyle(fontSize: 8, color: _gris),
                ),
              ],
            ],
            // Para quien no conoce el calculo: por que cambia el costo de
            // articulos cuyo tipo no cambia.
            if (d.explicacionCostoSinTipo.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.yellow50,
                  border: pw.Border.all(width: 0.8, color: PdfColors.orange800),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _latin1(
                        'ATENCIÓN: POR QUÉ CAMBIA EL COSTO DE ARTÍCULOS QUE NO '
                        'CAMBIAN DE TIPO',
                      ),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    for (final l in d.explicacionCostoSinTipo)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: pw.Text(
                          _latin1('- $l'),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            // Los articulos que cambian, un bloque por gramaje.
            if (d.conCambio > 0) ...[
              pw.NewPage(),
              titulo('ARTÍCULOS QUE CAMBIAN (${d.conCambio})', tamano: 13),
              for (final mv in conMovimientos) ...[
                pw.SizedBox(height: 8),
                barra(mv),
                tablaArticulos(mv.filas, sinCambio: false),
              ],
            ],
            // Los que no cambian, aparte y en gris. Sin ninguno se omite.
            if (sinCambio.isNotEmpty) ...[
              pw.NewPage(),
              titulo('ARTÍCULOS SIN CAMBIO (${sinCambio.length})', tamano: 13),
              pw.SizedBox(height: 4),
              tablaArticulos(sinCambio, sinCambio: true),
            ],
          ],
    ),
  );
  return doc.save();
}

/// El precio de la lista [l] (1 a 12); null si la fila trae menos listas.
double? _precioDe(EscenarioArticuloEntity a, int l) =>
    l <= a.precios.length ? a.precios[l - 1] : null;
