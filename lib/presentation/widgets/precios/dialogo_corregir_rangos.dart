/// Corregir rangos de gramaje que se pisan (tpr_grupoFamTipoRangoGram).
///
/// Un solo dialogo con dos modos:
/// * uno por uno ([DialogoCorregirRangos.lote] en false): un grupo, todos sus
///   tipos con Desde/Hasta editables, ya llenos con la sugerencia.
/// * en lote: la lista de grupos a revisar con una casilla cada uno. Se marcan
///   los que tienen sugerencia; los otros se corrigen uno por uno.
///
/// Cada cambio de valores o de casilla vuelve a pedir el impacto al backend con
/// una sola llamada (con una pequena espera mientras se escribe). Aplicar queda
/// apagado si hay un valor invalido, si el impacto todavia no llego o fallo, o si
/// algun grupo quedaria con mas pares que se pisan que hoy. El mensaje de un 400
/// al aplicar se queda en el dialogo.
///
/// Tres disposiciones segun el ancho de la ventana:
/// * escritorio (>= 1000 px): tabla ancha, Grupo | Tipo | Actual | Nuevo |
///   Familias | Articulos fuera | Se pisan.
/// * tableta (600 a 1000 px): una tarjeta por grupo en un dialogo de una columna.
/// * movil (< 600 px): pantalla completa, tarjetas por grupo y acciones en una
///   barra inferior; sin scroll horizontal.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/solapes_rango.dart';
import 'package:bosque_flutter/domain/entities/ajuste_rango_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';

/// Lo que devuelve aplicar: cuantos pares quedaron ajustados, o el mensaje de
/// error del backend.
typedef ResultadoAjuste = ({int aplicados, String? error});

/// Lo que el dialogo devuelve a la pantalla al cerrarse con exito.
typedef CorreccionAplicada = ({int rangos, int grupos});

/// "Se corrigieron 3 rangos en 2 grupos." con sus singulares.
String mensajeCorreccion(CorreccionAplicada c) {
  final rangos = c.rangos == 1 ? '1 rango' : '${c.rangos} rangos';
  final grupos = c.grupos == 1 ? '1 grupo' : '${c.grupos} grupos';
  return '${c.rangos == 1 ? 'Se corrigió' : 'Se corrigieron'} $rangos en '
      '$grupos.';
}

/// Espera tras la ultima tecla antes de pedir el impacto.
const Duration _espera = Duration(milliseconds: 400);

int _c(double x) => (x * 100).round();

String _rango(RangoTipo f) =>
    '${gramajeATexto(f.min)} a ${gramajeATexto(f.max)} g';

class DialogoCorregirRangos extends ConsumerStatefulWidget {
  const DialogoCorregirRangos({
    super.key,
    required this.grupos,
    required this.onAplicar,
    this.lote = false,
  });

  /// En modo uno por uno, el grupo a corregir (el primero de la lista).
  final List<GrupoARevisar> grupos;
  final bool lote;

  /// Aplica los ajustes. No lanza: devuelve el mensaje de error.
  final Future<ResultadoAjuste> Function(List<AjusteRangoEntity> ajustes)
  onAplicar;

  @override
  ConsumerState<DialogoCorregirRangos> createState() =>
      _DialogoCorregirRangosState();
}

class _Campos {
  _Campos(String desde, String hasta)
    : desde = TextEditingController(text: desde),
      hasta = TextEditingController(text: hasta);

  final TextEditingController desde;
  final TextEditingController hasta;

  void dispose() {
    desde.dispose();
    hasta.dispose();
  }
}

/// Lo que se lee de los dos campos de una fila.
typedef _Lectura =
    ({double? min, double? max, String? errorDesde, String? errorHasta});

/// Numero con punto o coma y hasta dos decimales.
({double? valor, String? error}) _leer(String texto) {
  final t = texto.trim().replaceAll(',', '.');
  if (t.isEmpty) return (valor: null, error: 'Obligatorio');
  final m = RegExp(r'^(\d{1,10})(?:\.(\d*))?$').firstMatch(t);
  if (m == null) return (valor: null, error: 'Número no válido');
  if ((m.group(2) ?? '').length > 2) {
    return (valor: null, error: 'Máx. 2 decimales');
  }
  return (valor: double.parse(t), error: null);
}

class _DialogoCorregirRangosState extends ConsumerState<DialogoCorregirRangos> {
  final _campos = <String, _Campos>{};
  late final Set<int> _marcados;
  Timer? _temporizador;
  ConsultaAjustesRango? _consulta;
  bool _guardando = false;
  String? _error;

  bool get _lote => widget.lote;

  /// Las filas que se ven de un grupo: en lote solo las que tienen sugerencia;
  /// uno por uno, todos sus tipos.
  List<RangoTipo> _filasDe(GrupoARevisar g) =>
      _lote ? [for (final s in g.sugerencias) s.fila] : g.filas;

  @override
  void initState() {
    super.initState();
    for (final g in widget.grupos) {
      for (final f in _filasDe(g)) {
        final base = g.sugerenciaDe(f)?.nuevo ?? f;
        _campos[f.clave] = _Campos(
          gramajeATexto(base.min),
          gramajeATexto(base.max),
        );
      }
    }
    // Los sin sugerencia no se marcan solos: no hay nada que aplicar.
    _marcados = {
      for (final g in widget.grupos)
        if (!_lote || g.tieneSugerencia) g.idGrpFamiliaSap,
    };
    _consulta = _calcularConsulta();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  // Lectura de los campos

  _Lectura _lectura(RangoTipo f) {
    final c = _campos[f.clave]!;
    final d = _leer(c.desde.text);
    final h = _leer(c.hasta.text);
    var errorHasta = h.error;
    if (d.valor != null && h.valor != null && _c(d.valor!) > _c(h.valor!)) {
      errorHasta = 'Menor que Desde';
    }
    return (
      min: d.valor,
      max: h.valor,
      errorDesde: d.error,
      errorHasta: errorHasta,
    );
  }

  bool _valida(_Lectura l) => l.errorDesde == null && l.errorHasta == null;

  /// El ajuste de una fila, o null si esta invalida o no cambia el rango.
  AjusteRangoEntity? _ajusteDe(RangoTipo f) {
    final l = _lectura(f);
    if (!_valida(l)) return null;
    if (_c(l.min!) == _c(f.min) && _c(l.max!) == _c(f.max)) return null;
    return AjusteRangoEntity(
      idGrpFamiliaSap: BigInt.from(f.idGrpFamiliaSap),
      idTipo: BigInt.from(f.idTipo),
      min: l.min!,
      max: l.max!,
    );
  }

  Iterable<GrupoARevisar> get _gruposMarcados =>
      widget.grupos.where((g) => _marcados.contains(g.idGrpFamiliaSap));

  List<AjusteRangoEntity> get _ajustes => [
    for (final g in _gruposMarcados)
      for (final f in _filasDe(g))
        if (_ajusteDe(f) case final a?) a,
  ];

  bool get _hayError =>
      _gruposMarcados.any((g) => _filasDe(g).any((f) => !_valida(_lectura(f))));

  ConsultaAjustesRango? _calcularConsulta() {
    if (_hayError) return null;
    final ajustes = _ajustes;
    return ajustes.isEmpty ? null : ConsultaAjustesRango(ajustes);
  }

  /// Un cambio de valores o de casilla: se pide el impacto cuando el usuario
  /// deja de escribir, no con cada tecla.
  void _cambio() {
    _temporizador?.cancel();
    setState(() {});
    _temporizador = Timer(_espera, () {
      if (!mounted) return;
      setState(() => _consulta = _calcularConsulta());
    });
  }

  void _alternar(GrupoARevisar g, bool marcado) {
    if (marcado) {
      _marcados.add(g.idGrpFamiliaSap);
    } else {
      _marcados.remove(g.idGrpFamiliaSap);
    }
    _cambio();
  }

  void _marcarTodos(bool marcar) {
    for (final g in widget.grupos) {
      if (marcar && g.tieneSugerencia) _marcados.add(g.idGrpFamiliaSap);
      if (!marcar) _marcados.remove(g.idGrpFamiliaSap);
    }
    _cambio();
  }

  Future<void> _aplicar() async {
    _temporizador?.cancel();
    final ajustes = _ajustes;
    setState(() {
      _guardando = true;
      _error = null;
    });
    final r = await widget.onAplicar(ajustes);
    if (!mounted) return;
    if (r.error == null) {
      Navigator.pop<CorreccionAplicada>(context, (
        rangos: r.aplicados,
        grupos: {for (final a in ajustes) a.idGrpFamiliaSap}.length,
      ));
    } else {
      setState(() {
        _guardando = false;
        _error = r.error;
      });
    }
  }

  void _cerrar() => Navigator.pop(context);

  // Construccion

  @override
  Widget build(BuildContext context) {
    final tam = MediaQuery.sizeOf(context);
    final aire = Aire.de(tam.width);

    final esperando = _temporizador?.isActive == true;
    final consulta = _consulta;
    final impacto =
        consulta == null
            ? null
            : ref.watch(impactoAjusteRangosProvider(consulta));
    final datos = esperando ? null : impacto?.valueOrNull;
    final errorImpacto =
        esperando || impacto == null || !impacto.hasError
            ? null
            : impacto.error;
    final estado = _EstadoImpacto(
      porClave: {
        for (final i in datos ?? const <AjusteRangoImpactoEntity>[]) i.clave: i,
      },
      cargando: esperando || (impacto?.isLoading ?? false),
    );

    final ajustes = _ajustes;
    final hayError = _hayError;
    final empeora = datos?.any((i) => i.empeora) ?? false;
    final fuera = datos?.fold<int>(0, (s, i) => s + i.articulosFuera) ?? 0;
    final puede =
        !_guardando &&
        !hayError &&
        ajustes.isNotEmpty &&
        !esperando &&
        datos != null &&
        !empeora;
    // Un grupo marcado cuenta si cambia algo o si tiene un valor por corregir: asi
    // el boton no cambia de numero mientras un error lo tiene apagado.
    final nCorrecciones =
        _gruposMarcados
            .where(
              (g) => _filasDe(
                g,
              ).any((f) => _ajusteDe(f) != null || !_valida(_lectura(f))),
            )
            .length;

    final avisos = <Widget>[
      if (errorImpacto != null)
        NotaDelDato(
          tono: TonoNota.error,
          texto:
              'No se pudo calcular el impacto de los cambios. '
              '${textoParaUsuario(errorImpacto)}',
          accion: TextButton(
            onPressed: () => ref.invalidate(impactoAjusteRangosProvider),
            child: const Text('Reintentar'),
          ),
        ),
      if (empeora)
        const NotaDelDato(
          tono: TonoNota.error,
          texto:
              'Con estos valores algún grupo quedaría con más rangos que se '
              'pisan que hoy. Ajuste los valores: no se puede aplicar.',
        )
      else if (fuera > 0)
        NotaDelDato(
          tono: TonoNota.aviso,
          texto:
              fuera == 1
                  ? '1 artículo quedaría fuera del rango de su tipo.'
                  : '$fuera artículos quedarían fuera del rango de su tipo.',
        ),
      if (hayError)
        const NotaDelDato(
          tono: TonoNota.aviso,
          texto:
              'Revise los valores marcados: Desde y Hasta son obligatorios, con '
              'hasta 2 decimales, y Desde no puede ser mayor que Hasta.',
        )
      else if (ajustes.isEmpty)
        NotaDelDato(
          texto:
              _lote
                  ? 'No hay correcciones para aplicar: marque al menos un grupo '
                      'con sugerencia.'
                  : 'Cambie el rango de al menos un tipo para poder aplicar.',
        ),
    ];

    final resumen =
        _lote
            ? _Resumen(
              grupos: nCorrecciones,
              todosMarcados: widget.grupos
                  .where((g) => g.tieneSugerencia)
                  .every((g) => _marcados.contains(g.idGrpFamiliaSap)),
              familias: datos?.fold<int>(0, (s, i) => s + i.familias),
              fuera: datos == null ? null : fuera,
              cargando: estado.cargando,
              onMarcarTodos: _guardando ? null : _marcarTodos,
            )
            : null;

    final cuerpo = [
      if (resumen != null) resumen,
      ...avisos,
      const SizedBox(height: Esp.s),
      if (aire == Aire.amplio)
        _TablaEscritorio(
          grupos: widget.grupos,
          estado: estado,
          lote: _lote,
          construirFila: _filaTabla,
          construirGrupoSinFilas: _grupoSinFilas,
          filasDe: _filasDe,
        )
      else
        for (final g in widget.grupos) _grupoTarjeta(g, estado),
    ];

    final acciones = _Acciones(
      guardando: _guardando,
      puede: puede,
      etiqueta:
          _lote
              ? switch (nCorrecciones) {
                0 => 'Aplicar correcciones',
                1 => 'Aplicar 1 corrección',
                _ => 'Aplicar $nCorrecciones correcciones',
              }
              : 'Aplicar',
      onCancelar: _cerrar,
      onAplicar: _aplicar,
    );
    final error =
        _error == null
            ? null
            : NotaDelDato(tono: TonoNota.error, texto: _error!);

    final titulo =
        _lote ? 'Corregir en lote' : 'Corregir: ${widget.grupos.first.grupo}';
    final bajada =
        _lote
            ? 'Marque los grupos a corregir. Cada corrección sube el «Desde» '
                'del tipo más pesado hasta justo después del «Hasta» del más '
                'liviano; el «Hasta» no cambia.'
            : (widget.grupos.first.tieneSugerencia
                ? 'Ajuste el rango de cada tipo para que no se pisen. Ya viene '
                    'con la corrección sugerida.'
                : 'Este grupo no tiene corrección automática: ajuste los '
                    'rangos a mano para que no se pisen.');

    final Widget dialogo = switch (aire) {
      Aire.justo => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Cerrar',
              icon: const Icon(Icons.close),
              onPressed: _guardando ? null : _cerrar,
            ),
            title: Text(titulo, overflow: TextOverflow.ellipsis),
          ),
          // Columna y no ListView: son pocos grupos y asi todas las tarjetas
          // existen aunque no se vean (los campos conservan lo escrito).
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Esp.l, Esp.s, Esp.l, Esp.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(bajada, style: context.apagado()),
                const SizedBox(height: Esp.m),
                if (estado.cargando)
                  const LinearProgressIndicator(minHeight: 2),
                ...cuerpo,
              ],
            ),
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: context.cs.surface,
              border: Border(top: BorderSide(color: context.cs.outlineVariant)),
            ),
            child: SafeArea(
              top: false,
              child: _Pie(error: error, acciones: acciones, movil: true),
            ),
          ),
        ),
      ),
      _ => _Cuadro(
        ancho: aire == Aire.amplio ? 1120 : 680,
        alto: tam.height,
        titulo: titulo,
        bajada: bajada,
        guardando: _guardando,
        cargando: estado.cargando,
        onCerrar: _cerrar,
        cuerpo: cuerpo,
        pie: _Pie(error: error, acciones: acciones),
      ),
    };

    // Mientras graba no se cierra: el resultado tiene que llegar a la pantalla.
    return PopScope(canPop: !_guardando, child: dialogo);
  }

  // Campos y celdas de impacto

  Widget _campo(
    TextEditingController c,
    String etiqueta,
    String? error,
    bool habilitado,
  ) => TextField(
    controller: c,
    enabled: habilitado && !_guardando,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    onChanged: (_) => _cambio(),
    decoration: InputDecoration(
      isDense: true,
      labelText: etiqueta,
      errorText: error,
      border: const OutlineInputBorder(),
    ),
  );

  Widget _celdaCheck(GrupoARevisar g, {required bool marcado}) {
    if (!_lote) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: Esp.xs),
      child: Checkbox(
        value: marcado,
        visualDensity: VisualDensity.compact,
        onChanged:
            g.tieneSugerencia && !_guardando
                ? (v) => _alternar(g, v ?? false)
                : null,
      ),
    );
  }

  /// "Hoy: LIVIANO 35 a 65 g · MEDIANO 50 a 240 g": el contexto de los tipos que
  /// no se muestran porque no cambian.
  String _contexto(GrupoARevisar g) =>
      'Hoy: ${g.filas.map((f) => '${f.tipo} ${_rango(f)}').join(' · ')}';

  static const _sinSugerencia =
      'Sin sugerencia automática: el rango más pesado queda dentro del más '
      'liviano. Corríjalo uno por uno desde la lista.';

  // Tarjetas (tableta y movil)

  Widget _grupoTarjeta(GrupoARevisar g, _EstadoImpacto estado) {
    final marcado = _marcados.contains(g.idGrpFamiliaSap);
    final filas = _filasDe(g);

    return Card(
      margin: const EdgeInsets.only(bottom: Esp.m),
      child: Padding(
        padding: const EdgeInsets.all(Esp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _celdaCheck(g, marcado: marcado),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.grupo,
                        style: context.tituloSeccion(),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_lote) Text(_contexto(g), style: context.apagado()),
                    ],
                  ),
                ),
              ],
            ),
            if (filas.isEmpty)
              const NotaDelDato(texto: _sinSugerencia)
            else
              for (final f in filas) _filaTarjeta(f, marcado, estado),
          ],
        ),
      ),
    );
  }

  Widget _filaTarjeta(RangoTipo f, bool marcado, _EstadoImpacto estado) {
    final c = _campos[f.clave]!;
    final l = _lectura(f);
    final cambia = _ajusteDe(f) != null;

    return Padding(
      padding: const EdgeInsets.only(top: Esp.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Esp.s,
            runSpacing: Esp.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Etiqueta(texto: f.tipo),
              Text('Hoy ${_rango(f)}', style: context.apagado()),
            ],
          ),
          const SizedBox(height: Esp.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _campo(c.desde, 'Desde', l.errorDesde, marcado)),
              const SizedBox(width: Esp.s),
              Expanded(child: _campo(c.hasta, 'Hasta', l.errorHasta, marcado)),
            ],
          ),
          const SizedBox(height: Esp.s),
          _ImpactoEnLinea(
            marcado: marcado,
            cambia: cambia,
            impacto: estado.porClave[f.clave],
            cargando: estado.cargando,
          ),
        ],
      ),
    );
  }

  // Tabla (escritorio)

  Widget _filaTabla(
    GrupoARevisar g,
    RangoTipo f, {
    required bool primera,
    required _EstadoImpacto estado,
  }) {
    final marcado = _marcados.contains(g.idGrpFamiliaSap);
    final c = _campos[f.clave]!;
    final l = _lectura(f);
    final cambia = _ajusteDe(f) != null;
    final i = estado.porClave[f.clave];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
      child: Row(
        children: [
          Expanded(
            flex: _fGrupo,
            child:
                primera
                    ? _CeldaGrupo(
                      check: _celdaCheck(g, marcado: marcado),
                      nombre: g.grupo,
                      contexto: _lote ? _contexto(g) : null,
                    )
                    : const SizedBox.shrink(),
          ),
          Expanded(
            flex: _fTipo,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Etiqueta(texto: f.tipo),
            ),
          ),
          Expanded(
            flex: _fActual,
            child: Text(_rango(f), style: context.numero()),
          ),
          SizedBox(
            width: _anchoNuevo,
            // Respiro a la derecha: sin el, la cifra de "Familias" pega con el campo.
            child: Padding(
              padding: const EdgeInsets.only(right: Esp.l),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _campo(c.desde, 'Desde', l.errorDesde, marcado),
                  ),
                  const SizedBox(width: Esp.s),
                  Expanded(
                    child: _campo(c.hasta, 'Hasta', l.errorHasta, marcado),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: _fFamilias,
            child: _CeldaImpacto(
              columna: _Columna.familias,
              marcado: marcado,
              cambia: cambia,
              impacto: i,
              cargando: estado.cargando,
            ),
          ),
          Expanded(
            flex: _fFuera,
            child: _CeldaImpacto(
              columna: _Columna.fuera,
              marcado: marcado,
              cambia: cambia,
              impacto: i,
              cargando: estado.cargando,
            ),
          ),
          Expanded(
            flex: _fPisan,
            child: _CeldaImpacto(
              columna: _Columna.pisan,
              marcado: marcado,
              cambia: cambia,
              impacto: i,
              cargando: estado.cargando,
            ),
          ),
        ],
      ),
    );
  }

  Widget _grupoSinFilas(GrupoARevisar g) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Esp.m, vertical: Esp.s),
    child: Row(
      children: [
        Expanded(
          flex: _fGrupo,
          child: _CeldaGrupo(
            check: _celdaCheck(g, marcado: false),
            nombre: g.grupo,
            contexto: _contexto(g),
          ),
        ),
        const Expanded(
          flex: _fTipo + _fActual + _fFamilias + _fFuera + _fPisan,
          child: NotaDelDato(texto: _sinSugerencia),
        ),
        const SizedBox(width: _anchoNuevo),
      ],
    ),
  );
}

// Proporciones de las columnas de la tabla de escritorio. "Nuevo" es fijo: son
// dos campos de texto y no deben estirarse con el ancho de la ventana.
const int _fGrupo = 5;
const int _fTipo = 3;
const int _fActual = 3;
const int _fFamilias = 2;
const int _fFuera = 3;
const int _fPisan = 2;
const double _anchoNuevo = 252;

/// Lo que el impacto sabe de cada fila, ya indexado por clave natural.
class _EstadoImpacto {
  const _EstadoImpacto({required this.porClave, required this.cargando});

  final Map<String, AjusteRangoImpactoEntity> porClave;
  final bool cargando;
}

// ---------------------------------------------------------------------------
// Piezas
// ---------------------------------------------------------------------------

/// Tableta y escritorio: dialogo con cabecera y pie fijos y cuerpo que scrollea.
class _Cuadro extends StatelessWidget {
  const _Cuadro({
    required this.ancho,
    required this.alto,
    required this.titulo,
    required this.bajada,
    required this.guardando,
    required this.cargando,
    required this.onCerrar,
    required this.cuerpo,
    required this.pie,
  });

  final double ancho;
  final double alto;
  final String titulo;
  final String bajada;
  final bool guardando;
  final bool cargando;
  final VoidCallback onCerrar;
  final List<Widget> cuerpo;
  final Widget pie;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final altoDialogo = alto * 0.9 < 800 ? alto * 0.9 : 800.0;

    return Dialog(
      insetPadding: const EdgeInsets.all(Esp.l),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: ancho, maxHeight: altoDialogo),
        child: SizedBox(
          width: ancho,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Esp.l, Esp.m, Esp.s, Esp.m),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(Esp.s),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_fix_high,
                        color: cs.onPrimaryContainer,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: Esp.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(bajada, style: context.apagado()),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close),
                      onPressed: guardando ? null : onCerrar,
                    ),
                  ],
                ),
              ),
              // Dos pixeles siempre reservados: si la barra apareciera y
              // desapareciera el cuerpo saltaria en cada calculo.
              cargando
                  ? const LinearProgressIndicator(minHeight: 2)
                  : Divider(height: 2, thickness: 1, color: cs.outlineVariant),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Esp.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cuerpo,
                  ),
                ),
              ),
              Divider(height: 1, color: cs.outlineVariant),
              pie,
            ],
          ),
        ),
      ),
    );
  }
}

/// Pie con el error del backend (si hay) y las acciones.
class _Pie extends StatelessWidget {
  const _Pie({required this.error, required this.acciones, this.movil = false});

  final Widget? error;
  final Widget acciones;
  final bool movil;

  @override
  Widget build(BuildContext context) {
    final e = error;
    return Padding(
      padding: EdgeInsets.fromLTRB(Esp.l, Esp.s, Esp.l, movil ? Esp.s : Esp.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (e != null) e, acciones],
      ),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.guardando,
    required this.puede,
    required this.etiqueta,
    required this.onCancelar,
    required this.onAplicar,
  });

  final bool guardando;
  final bool puede;
  final String etiqueta;
  final VoidCallback onCancelar;
  final VoidCallback onAplicar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: guardando ? null : onCancelar,
          child: const Text('Cancelar'),
        ),
        const SizedBox(width: Esp.s),
        Flexible(
          child: BotonAccion(
            etiqueta: etiqueta,
            etiquetaOcupado: 'Aplicando…',
            icono: Icons.check,
            ocupado: guardando,
            onPressed: puede ? onAplicar : null,
          ),
        ),
      ],
    );
  }
}

/// Totales del lote: grupos que se aplican, familias que tocan y articulos que
/// quedarian fuera del rango.
class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.grupos,
    required this.todosMarcados,
    required this.familias,
    required this.fuera,
    required this.cargando,
    required this.onMarcarTodos,
  });

  final int grupos;

  /// Todos los grupos que tienen sugerencia estan marcados.
  final bool todosMarcados;
  final int? familias;
  final int? fuera;
  final bool cargando;
  final ValueChanged<bool>? onMarcarTodos;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;

    Widget dato(String rotulo, String valor, {Color? color}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: context.apagado(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            valor,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: Peso.dato,
              fontFeatures: cifrasTabulares,
              color: color,
            ),
          ),
        ],
      ),
    );

    String n(int? v) => v == null ? (cargando ? '…' : '—') : '$v';

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Esquina.chica),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              dato('Grupos a corregir', '$grupos'),
              dato('Familias que se tocan', n(familias)),
              dato(
                'Artículos que quedan fuera',
                n(fuera),
                color: (fuera ?? 0) > 0 ? cs.error : null,
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed:
                  onMarcarTodos == null
                      ? null
                      : () => onMarcarTodos!(!todosMarcados),
              child: Text(todosMarcados ? 'Desmarcar todos' : 'Marcar todos'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encabezado de columnas y filas de escritorio.
class _TablaEscritorio extends StatelessWidget {
  const _TablaEscritorio({
    required this.grupos,
    required this.estado,
    required this.lote,
    required this.construirFila,
    required this.construirGrupoSinFilas,
    required this.filasDe,
  });

  final List<GrupoARevisar> grupos;
  final _EstadoImpacto estado;
  final bool lote;
  final Widget Function(
    GrupoARevisar g,
    RangoTipo f, {
    required bool primera,
    required _EstadoImpacto estado,
  })
  construirFila;
  final Widget Function(GrupoARevisar g) construirGrupoSinFilas;
  final List<RangoTipo> Function(GrupoARevisar g) filasDe;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final estilo = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: Peso.titulo,
      color: cs.onSurfaceVariant,
      letterSpacing: 0.4,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Esp.m,
            vertical: Esp.s,
          ),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Esquina.chica),
            ),
          ),
          child: Row(
            children: [
              Expanded(flex: _fGrupo, child: Text('GRUPO', style: estilo)),
              Expanded(flex: _fTipo, child: Text('TIPO', style: estilo)),
              Expanded(flex: _fActual, child: Text('ACTUAL', style: estilo)),
              SizedBox(
                width: _anchoNuevo,
                child: Text('NUEVO (DESDE / HASTA)', style: estilo),
              ),
              Expanded(
                flex: _fFamilias,
                child: Text('FAMILIAS', style: estilo),
              ),
              Expanded(
                flex: _fFuera,
                child: Text('ARTÍCULOS FUERA', style: estilo),
              ),
              Expanded(flex: _fPisan, child: Text('SE PISAN', style: estilo)),
            ],
          ),
        ),
        for (final g in grupos) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: cs.outlineVariant, width: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (filasDe(g).isEmpty)
                  construirGrupoSinFilas(g)
                else
                  for (var i = 0; i < filasDe(g).length; i++)
                    construirFila(
                      g,
                      filasDe(g)[i],
                      primera: i == 0,
                      estado: estado,
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Primera celda de un grupo: casilla (lote), nombre y el contexto de sus tipos.
class _CeldaGrupo extends StatelessWidget {
  const _CeldaGrupo({required this.check, required this.nombre, this.contexto});

  final Widget check;
  final String nombre;
  final String? contexto;

  @override
  Widget build(BuildContext context) {
    final c = contexto;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        check,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: Peso.titulo),
              ),
              if (c != null) Text(c, style: context.apagado()),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Columna { familias, fuera, pisan }

/// Lo que dice una celda de impacto cuando todavia no hay cifras.
String? _sinCifras({
  required bool marcado,
  required bool cambia,
  required AjusteRangoImpactoEntity? impacto,
  required bool cargando,
}) {
  if (!marcado) return 'Sin aplicar';
  if (!cambia) return 'Sin cambios';
  if (impacto == null) return cargando ? '…' : '—';
  return null;
}

/// Una celda de la tabla de escritorio: la cifra de esa columna.
class _CeldaImpacto extends StatelessWidget {
  const _CeldaImpacto({
    required this.columna,
    required this.marcado,
    required this.cambia,
    required this.impacto,
    required this.cargando,
  });

  final _Columna columna;
  final bool marcado;
  final bool cambia;
  final AjusteRangoImpactoEntity? impacto;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final i = impacto;
    final vacio = _sinCifras(
      marcado: marcado,
      cambia: cambia,
      impacto: i,
      cargando: cargando,
    );
    if (vacio != null || i == null) {
      // El aviso ("Sin cambios") solo en la primera columna: repetirlo en las
      // tres llena la fila de ruido.
      return Text(
        columna == _Columna.familias ? (vacio ?? '') : '',
        style: context.apagado(),
      );
    }

    switch (columna) {
      case _Columna.familias:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${i.familias}', style: context.numero(fuerte: true)),
            Text('${i.familiasActivas} activas', style: context.apagado()),
          ],
        );
      case _Columna.fuera:
        return Text(
          '${i.articulosFuera} de ${i.articulos}',
          style: context.numero(
            fuerte: i.articulosFuera > 0,
            color: i.articulosFuera > 0 ? context.cs.error : null,
          ),
        );
      case _Columna.pisan:
        return _Pisan(impacto: i);
    }
  }
}

/// "2 → 0": en el color de error si empeora, en el principal si mejora.
class _Pisan extends StatelessWidget {
  _Pisan({required this.impacto})
    : super(key: ValueKey('pisan-${impacto.clave}'));

  final AjusteRangoImpactoEntity impacto;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final i = impacto;
    final color =
        i.solapesDespues > i.solapesAntes
            ? cs.error
            : (i.solapesDespues < i.solapesAntes ? cs.primary : null);
    final estilo = context.numero(fuerte: true, color: color);
    // La flecha es un icono y no el caracter: no depende de que la fuente la traiga.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${i.solapesAntes}', style: estilo),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Esp.xs),
          child: Icon(
            Icons.arrow_forward,
            size: 14,
            color: color ?? context.cs.onSurfaceVariant,
          ),
        ),
        Text('${i.solapesDespues}', style: estilo),
      ],
    );
  }
}

/// El impacto de una fila de tarjeta, en una linea que se parte si hace falta.
class _ImpactoEnLinea extends StatelessWidget {
  const _ImpactoEnLinea({
    required this.marcado,
    required this.cambia,
    required this.impacto,
    required this.cargando,
  });

  final bool marcado;
  final bool cambia;
  final AjusteRangoImpactoEntity? impacto;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final i = impacto;
    final vacio = _sinCifras(
      marcado: marcado,
      cambia: cambia,
      impacto: i,
      cargando: cargando,
    );
    if (vacio != null || i == null) {
      return Text(
        vacio == '…' ? 'Calculando el impacto…' : (vacio ?? ''),
        style: context.apagado(),
      );
    }

    Widget par(String rotulo, Widget valor) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [Text('$rotulo ', style: context.apagado()), valor],
    );

    return Wrap(
      spacing: Esp.l,
      runSpacing: Esp.xs,
      children: [
        par(
          'Familias',
          Text(
            i.familias == i.familiasActivas
                ? '${i.familias}'
                : '${i.familias} (${i.familiasActivas} activas)',
            style: context.numero(fuerte: true),
          ),
        ),
        par(
          'Artículos fuera',
          Text(
            '${i.articulosFuera} de ${i.articulos}',
            style: context.numero(
              fuerte: i.articulosFuera > 0,
              color: i.articulosFuera > 0 ? context.cs.error : null,
            ),
          ),
        ),
        par('Se pisan', _Pisan(impacto: i)),
      ],
    );
  }
}
