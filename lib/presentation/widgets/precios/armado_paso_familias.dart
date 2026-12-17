/// Paso 2 del asistente, para una propuesta por familias: elegir la familia y
/// cargarle el costo. Reemplaza a `dlgProd`.
///
/// Se carga de a una (editor, donde también se cambian los porcentajes) o en lote
/// (la lógica está aquí; su dibujo, en `armado_lote_familias.dart` y
/// `armado_lote_tabla.dart`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/armado_propuesta_provider.dart';
import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/alcance_familias.dart';
import 'package:bosque_flutter/domain/entities/armado_propuesta_entity.dart';
import 'package:bosque_flutter/domain/entities/articulo_precio_entity.dart';
import 'package:bosque_flutter/domain/entities/gramaje_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cabeza_y_lista.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_editor_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_fila_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_franja_modo.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_familias.dart';
import 'package:bosque_flutter/presentation/widgets/precios/armado_lote_tabla.dart';
import 'package:bosque_flutter/presentation/widgets/precios/articulos_de_familia.dart';
import 'package:bosque_flutter/presentation/widgets/precios/cifra_resumen.dart';
import 'package:bosque_flutter/presentation/widgets/precios/familia_vista.dart';
import 'package:bosque_flutter/presentation/widgets/precios/panel_alcance.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_dialogos.dart';
import 'package:bosque_flutter/presentation/widgets/precios/propuesta_detalle_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/precios/tabla_propuestas.dart';

/// Solo las activas: el servidor rechaza repreciar una familia inactiva.
const FiltroFamilias _soloActivas = FiltroFamilias(estado: 1);

/// Que familias se ven.
enum _Vista {
  todas('Todas'),
  cargadas('En la propuesta'),
  sinCargar('Sin cargar');

  const _Vista(this.etiqueta);

  final String etiqueta;

  bool deja(FilaFamilia f) => switch (this) {
    _Vista.todas => true,
    _Vista.cargadas => f.enPropuesta,
    _Vista.sinCargar => !f.enPropuesta,
  };
}

class ArmadoPasoFamilias extends ConsumerStatefulWidget {
  const ArmadoPasoFamilias({super.key, required this.aire});

  final Aire aire;

  @override
  ConsumerState<ArmadoPasoFamilias> createState() => _ArmadoPasoFamiliasState();
}

class _ArmadoPasoFamiliasState extends ConsumerState<ArmadoPasoFamilias> {
  String _busqueda = '';
  FiltroAlcance _alcance = const FiltroAlcance();
  _Vista _vista = _Vista.todas;

  // Carga en lote
  bool _enLote = false;

  /// Solo las familias a las que se les escribio un costo nuevo.
  bool _soloEscritas = false;

  /// Solo las marcadas que estan en este estado (los contadores de la barra
  /// de abajo): "ver solo con problemas".
  EstadoLote? _verSolo;

  /// Lo escrito en la columna de costo, por familia. Nace con el costo ya
  /// guardado en la propuesta, si lo hay.
  final Map<int, TextEditingController> _costos = {};

  final Set<int> _marcadas = {};

  /// «Solo las del escenario»: encendido por defecto cuando la propuesta sale
  /// de un escenario de tipos.
  bool _soloEscenario = true;

  /// El interruptor se apago solo porque el usuario uso la busqueda o un
  /// filtro: se dice en una nota hasta que lo vuelva a encender.
  bool _apagadoSolo = false;

  void _cambiarSoloEscenario(bool v) => setState(() {
    _soloEscenario = v;
    _apagadoSolo = false;
  });

  /// Con el interruptor encendido, escribir en el buscador o cambiar grupo,
  /// tipo, marca o gramaje lo apaga: mandan los filtros del usuario.
  void _alFiltrar() {
    if (_soloEscenario) {
      _soloEscenario = false;
      _apagadoSolo = true;
    }
  }

  static bool _cambiaFiltroPrincipal(FiltroAlcance a, FiltroAlcance b) =>
      a.grupo != b.grupo ||
      a.tipo != b.tipo ||
      a.proveedores.length != b.proveedores.length ||
      !a.proveedores.containsAll(b.proveedores) ||
      a.gramajeDesde != b.gramajeDesde ||
      a.gramajeHasta != b.gramajeHasta;

  /// La ultima vista previa de cada familia. Vale mientras el costo escrito
  /// sea el mismo con el que se calculo (lo decide [estadoLote]).
  final Map<int, CalculoFamiliaEntity> _previas = {};

  /// Las filas del ultimo dibujo, por codigo: el oyente de cada campo necesita
  /// saber el costo guardado de su familia para decidir si lo escrito es nuevo.
  final Map<int, FilaFamilia> _filasPorCodigo = {};

  /// Mientras calcula o guarda.
  ({int hechas, int total, bool guardando})? _avance;

  bool get _procesando => _avance != null;

  @override
  void dispose() {
    for (final c in _costos.values) {
      c.dispose();
    }
    super.dispose();
  }

  // De a una

  Future<void> _abrir(FilaFamilia fila) async {
    final idAntes = ref.read(armadoProvider).idPropuesta;
    // En lote, el editor abre con el costo escrito en la tabla.
    final escrito = _enLote ? _costoDe(fila.codigo) : null;
    final guardada = await abrirEditorFamilia(
      context,
      codigoFamilia: fila.codigo,
      familia: fila.familia,
      costoInicial: escrito != null && escrito > 0 ? escrito : null,
    );
    if (guardada == null || !mounted) return;

    if (_enLote) {
      setState(() {
        _previas.remove(fila.codigo);
        final c = guardada.costo;
        if (c != null) _costos[fila.codigo]?.text = fmtMonto.format(c);
      });
    }

    final nacio = idAntes == null && guardada.idPropuesta != null;
    final detalle = _detalleLineas(guardada);
    avisar(
      context,
      nacio
          ? 'Se creó la propuesta N.º ${guardada.idPropuesta} con la familia '
              '${fila.codigo}$detalle.'
          : 'Familia ${fila.codigo} guardada en la propuesta$detalle.',
    );
  }

  String _detalleLineas(CalculoFamiliaEntity c) {
    final partes = [
      if (c.lineasNuevas > 0)
        '${c.lineasNuevas} ${c.lineasNuevas == 1 ? 'lista nueva' : 'listas nuevas'}',
      if (c.lineasActualizadas > 0)
        '${c.lineasActualizadas} '
            '${c.lineasActualizadas == 1 ? 'actualizada' : 'actualizadas'}',
      if (c.porcentajesCambiados > 0)
        '${c.porcentajesCambiados} '
            '${c.porcentajesCambiados == 1 ? 'porcentaje registrado' : 'porcentajes registrados'}',
    ];
    return partes.isEmpty ? '' : ' (${partes.join(', ')})';
  }

  void _verArticulos(FilaFamilia f, List<ArticuloPrecioEntity>? articulos) {
    if (articulos == null) return;
    mostrarArticulosDeFamilia(
      context,
      codigoFamilia: f.codigo,
      descripcion: f.descripcion,
      articulos: articulos,
    );
  }

  // Lote

  TextEditingController _campo(FilaFamilia f) => _costos.putIfAbsent(
    f.codigo,
    () =>
        TextEditingController(text: _textoGuardado(f))
          ..addListener(() => _alEscribir(f.codigo)),
  );

  static String _textoGuardado(FilaFamilia f) =>
      f.costoPropuesto == null ? '' : fmtMonto.format(f.costoPropuesto!);

  /// **La casilla dice qué entra en el lote.** Escribir un costo nuevo en una fila
  /// la marca sola; desmarcarla descarta lo escrito ([_descartar]). Así "Guardar"
  /// guarda exactamente las marcadas.
  void _alEscribir(int codigo) {
    if (!mounted) return;
    final f = _filasPorCodigo[codigo];
    if (f != null && f.activa && !_marcadas.contains(codigo) && _escrita(f)) {
      _marcadas.add(codigo);
    }
    setState(() {});
  }

  /// Deja la familia como estaba: con su costo guardado, o sin costo, y sin
  /// calculo.
  void _descartar(FilaFamilia f) {
    _previas.remove(f.codigo);
    final c = _costos[f.codigo];
    if (c != null && c.text != _textoGuardado(f)) c.text = _textoGuardado(f);
  }

  double? _costoDe(int codigo) =>
      importeDesdeTexto(_costos[codigo]?.text ?? '');

  EstadoLote _estado(FilaFamilia f) => estadoLote(
    activa: f.activa,
    escrito: _costos[f.codigo]?.text ?? '',
    costoGuardado: f.costoPropuesto,
    previa: _previas[f.codigo],
  );

  /// Tiene un costo escrito que todavia no esta guardado.
  bool _escrita(FilaFamilia f) => switch (_estado(f)) {
    EstadoLote.sinCalcular ||
    EstadoLote.lista ||
    EstadoLote.conProblema ||
    EstadoLote.invalido => true,
    _ => false,
  };

  CuentaLote _cuenta(List<FilaFamilia> filas) {
    var sinCalcular = 0, listas = 0, conProblema = 0, invalidos = 0;
    var lineas = 0;
    for (final f in filas) {
      if (!_marcadas.contains(f.codigo)) continue;
      switch (_estado(f)) {
        case EstadoLote.sinCalcular:
          sinCalcular++;
        case EstadoLote.lista:
          listas++;
          lineas += _previas[f.codigo]?.lineasAEscribir ?? 0;
        case EstadoLote.conProblema:
          conProblema++;
        case EstadoLote.invalido:
          invalidos++;
        default:
          break;
      }
    }
    return CuentaLote(
      sinCalcular: sinCalcular,
      listas: listas,
      conProblema: conProblema,
      invalidos: invalidos,
      lineas: lineas,
    );
  }

  Future<void> _salirDelLote(List<FilaFamilia> filas) async {
    final pendientes = filas.where(_escrita).length;
    if (pendientes > 0) {
      final salir = await confirmar(
        context,
        titulo: '¿Salir de la carga en lote?',
        detalle:
            pendientes == 1
                ? 'Hay 1 familia con un costo escrito que no se guardó. Se '
                    'descarta.'
                : 'Hay $pendientes familias con un costo escrito que no se '
                    'guardó. Se descartan.',
        textoConfirmar: 'Salir sin guardar',
        textoCancelar: 'Seguir en lote',
        destructiva: true,
      );
      if (!salir || !mounted) return;
    }
    final viejos = _costos.values.toList();
    setState(() {
      _costos.clear();
      _marcadas.clear();
      _previas.clear();
      _soloEscritas = false;
      _verSolo = null;
      _enLote = false;
    });
    // Despues del cuadro: los campos que los usaban ya no estan.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in viejos) {
        c.dispose();
      }
    });
  }

  void _alternarMarca(FilaFamilia f) {
    if (_marcadas.remove(f.codigo)) {
      _descartar(f);
    } else {
      _marcadas.add(f.codigo);
    }
    setState(() {});
  }

  void _marcarVisibles(List<FilaFamilia> visibles, bool marcar) {
    for (final f in visibles) {
      if (!f.activa) continue;
      if (marcar) {
        _marcadas.add(f.codigo);
      } else if (_marcadas.remove(f.codigo)) {
        _descartar(f);
      }
    }
    setState(() {});
  }

  /// Pone el mismo costo a todas las marcadas y las calcula en el acto.
  Future<void> _ponerAMarcadas(List<FilaFamilia> filas, double costo) async {
    final marcadas = [
      for (final f in filas)
        if (f.activa && _marcadas.contains(f.codigo)) f,
    ];
    if (marcadas.isEmpty) return;
    setState(() {
      for (final f in marcadas) {
        _campo(f).text = fmtMonto.format(costo);
      }
    });
    await _calcularLote(
      filas,
      antes:
          'USD ${fmtMonto.format(costo)} puesto a '
          '${marcadas.length == 1 ? '1 familia' : '${marcadas.length} familias'}. ',
    );
  }

  void _deshacerEscrito(List<FilaFamilia> filas) => setState(() {
    for (final f in filas) {
      final c = _costos[f.codigo];
      if (c == null) continue;
      c.text =
          f.costoPropuesto == null ? '' : fmtMonto.format(f.costoPropuesto!);
    }
    _previas.clear();
  });

  Future<void> _calcularLote(
    List<FilaFamilia> filas, {
    String antes = '',
  }) async {
    final pedidos = <int, double>{
      for (final f in filas)
        if (_marcadas.contains(f.codigo) && _estado(f).seCalcula)
          f.codigo: _costoDe(f.codigo)!,
    };
    if (pedidos.isEmpty) return;

    setState(
      () => _avance = (hechas: 0, total: pedidos.length, guardando: false),
    );
    final r = await ref
        .read(armadoProvider.notifier)
        .calcularFamilias(
          pedidos,
          alAvanzar: (hechas, total) {
            if (mounted) {
              setState(
                () =>
                    _avance = (hechas: hechas, total: total, guardando: false),
              );
            }
          },
        );
    if (!mounted) return;
    setState(() {
      _avance = null;
      if (r.salio) {
        for (final c in r.valor!) {
          _previas[c.codigoFamilia] = c;
        }
      }
    });
    if (!r.salio) {
      avisar(context, r.error!, esError: true);
      return;
    }
    final problemas = r.valor!.where((c) => !c.sePuedeGuardar).length;
    final n = r.valor!.length;
    avisar(
      context,
      antes +
          (problemas == 0
              ? (n == 1
                  ? 'Familia calculada: se puede guardar.'
                  : 'Se calcularon $n familias: todas se pueden guardar.')
              : 'Se calcularon $n familias; '
                  '${problemas == 1 ? '1 tiene problemas' : '$problemas tienen problemas'}. '
                  'Revíselas antes de guardar.'),
      esError: problemas > 0,
    );
  }

  Future<void> _guardarLote(List<FilaFamilia> filas) async {
    final listas = [
      for (final f in filas)
        if (_marcadas.contains(f.codigo) && _estado(f) == EstadoLote.lista) f,
    ];
    final problemas = [
      for (final f in filas)
        if (_marcadas.contains(f.codigo) &&
            _estado(f) == EstadoLote.conProblema)
          f,
    ];
    if (listas.isEmpty) return;

    final n = listas.length;
    final lineas = listas.fold<int>(
      0,
      (s, f) => s + (_previas[f.codigo]?.lineasAEscribir ?? 0),
    );
    final existe = ref.read(armadoProvider).existe;
    final confirmado = await confirmar(
      context,
      titulo:
          n == 1
              ? 'Guardar 1 familia en la propuesta'
              : 'Guardar $n familias en la propuesta',
      detalle:
          'Se escriben $lineas precios por tonelada, con el costo que escribió '
          'para cada familia y los porcentajes de sus listas.'
          '${existe ? '' : ' La propuesta se crea con este lote.'}'
          '${problemas.isEmpty ? '' : '\n\nNo se ${problemas.length == 1 ? 'guarda 1 familia' : 'guardan ${problemas.length} familias'} con problemas: '
                  '${problemas.take(8).map((f) => f.codigo).join(', ')}'
                  '${problemas.length > 8 ? '…' : ''}. Ábralas en el editor para ver qué pasa.'}',
      textoConfirmar: n == 1 ? 'Guardar 1' : 'Guardar $n',
    );
    if (!confirmado || !mounted) return;

    final costos = {for (final f in listas) f.codigo: _costoDe(f.codigo)!};
    final idAntes = ref.read(armadoProvider).idPropuesta;
    setState(
      () => _avance = (hechas: 0, total: costos.length, guardando: true),
    );
    final r = await ref
        .read(armadoProvider.notifier)
        .guardarFamilias(
          costos,
          alAvanzar: (hechas, total) {
            if (mounted) {
              setState(
                () => _avance = (hechas: hechas, total: total, guardando: true),
              );
            }
          },
        );
    if (!mounted) return;
    setState(() {
      _avance = null;
      // Con un corte a mitad de camino no se sabe cuáles entraron: se borran todas las
      // vistas previas del lote y cada fila vuelve a decir lo que es (igual o sin calcular).
      for (final c in costos.keys) {
        _previas.remove(c);
      }
      if (r.salio) _marcadas.removeAll(costos.keys);
    });
    if (!r.salio) {
      avisar(context, r.error!, esError: true);
      return;
    }
    final v = r.valor!;
    final nacio = idAntes == null && v.idPropuesta > BigInt.zero;
    final familias = v.familiasRecalculadas;
    avisar(
      context,
      '${nacio ? 'Se creó la propuesta N.º ${v.idPropuesta} con' : 'Se guardaron en la propuesta'} '
      '${familias == 1 ? '1 familia' : '$familias familias'} '
      '(${v.lineasEscritas} ${v.lineasEscritas == 1 ? 'precio' : 'precios'}).',
    );
  }

  // Dibujo

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(armadoProvider);
    final familias = ref.watch(familiasProvider(_soloActivas));
    final armadas =
        estado.existe
            ? ref.watch(familiasArmadasProvider(estado.idPropuesta!))
            : const AsyncValue<List<FamiliaArmadaEntity>>.data([]);

    final chico = widget.aire.esChico;
    final margen = chico ? Esp.m : Esp.xl;

    return familias.when(
      loading: () => const EsqueletoLista(altoFila: 64),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar: () => ref.invalidate(familiasProvider(_soloActivas)),
          ),
      data: (crudas) {
        final porCodigo = <int, FamiliaArmadaEntity>{
          for (final a in armadas.valueOrNull ?? const <FamiliaArmadaEntity>[])
            a.codigoFamilia: a,
        };
        final catalogo =
            crudas.map(FamiliaVista.deMapa).toList()
              ..sort((a, b) => a.codigoFamilia.compareTo(b.codigoFamilia));

        final filas = <FilaFamilia>[
          for (final f in catalogo)
            FilaFamilia(
              codigo: f.codigoFamilia,
              familia: f,
              armada: porCodigo[f.codigoFamilia],
            ),
          // Las que estan en la propuesta pero ya no son activas tambien se
          // muestran: al aprobar se aplican igual.
          for (final a in porCodigo.values)
            if (!catalogo.any((f) => f.codigoFamilia == a.codigoFamilia))
              FilaFamilia(codigo: a.codigoFamilia, armada: a),
        ];
        _filasPorCodigo
          ..clear()
          ..addEntries(filas.map((f) => MapEntry(f.codigo, f)));

        // Los articulos de todas las familias en una sola lectura: el
        // procedimiento recibe la lista de codigos entera.
        final asyncArticulos = ref.watch(
          articulosPorFamiliasProvider(
            ClaveFamilias([for (final f in catalogo) f.codigoFamilia]),
          ),
        );
        final articulos = asyncArticulos.whenData(articulosPorFamilia);
        List<ArticuloPrecioEntity>? articulosDe(int codigo) {
          final mapa = articulos.valueOrNull;
          if (mapa == null) return null;
          return mapa[codigo] ?? const <ArticuloPrecioEntity>[];
        }

        final grupos =
            {
                for (final f in filas)
                  if (f.grupo.trim().isNotEmpty) f.grupo.trim(),
              }.toList()
              ..sort();

        // Alcance: el tipo de un articulo sale de tpr_gramajeTipo cuando su
        // grupo tiene filas. Si esa lectura falla se sigue con el tipo de la
        // familia, como antes de que existiera la tabla.
        final asyncGramajes = ref.watch(gramajesTipoProvider);
        final gramajesTipo =
            asyncGramajes.valueOrNull ?? const <GramajeTipoEntity>[];
        final familiasAlcance = [
          for (final f in filas)
            FamiliaAlcance(
              codigo: f.codigo,
              grupo: f.grupo,
              idGrupo: f.familia?.idGrpFamiliaSap,
              tipo: f.familia?.tipo ?? '',
              proveedor: f.proveedor,
            ),
        ];
        final proveedoresAlcance = proveedoresDisponibles(familiasAlcance);
        List<String> tiposPara(String? g) => tiposDisponibles(
          familias: familiasAlcance,
          gramajesTipo: gramajesTipo,
          grupo: g,
        );

        // Los filtros de tipo y gramaje miran los articulos: hasta que lleguen
        // no se sabe el alcance.
        final datosListos =
            !_alcance.filtraArticulos ||
            (articulos.hasValue && !asyncGramajes.isLoading);
        final alcance =
            datosListos
                ? aplicarAlcance(
                  familias: familiasAlcance,
                  articulosPorFamilia: articulos.valueOrNull ?? const {},
                  gramajesTipo: gramajesTipo,
                  filtro: _alcance,
                )
                : null;
        final dentroDelAlcance = alcance?.familias.toSet() ?? const <int>{};

        // Si la propuesta sale de un escenario de tipos, se arranca en lote con
        // las familias que toca el cruce ya marcadas (solo las activas).
        final preseleccion = estado.preseleccion;
        if (preseleccion.isNotEmpty && filas.isNotEmpty) {
          final marcar = preseleccion.toSet();
          for (final f in filas) {
            if (f.activa && marcar.contains(f.codigo)) _marcadas.add(f.codigo);
          }
          _enLote = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ref.read(armadoProvider.notifier).consumirPreseleccion();
            }
          });
        }

        // En lote hay que esperar lo que ya tiene cargado la propuesta: los
        // campos nacen con el costo guardado.
        final enLote = _enLote;
        final esperandoPropuesta =
            enLote && armadas.isLoading && armadas.valueOrNull == null;

        final cuenta = enLote ? _cuenta(filas) : null;
        // El filtro de la barra de abajo solo vale mientras haya familias en
        // ese estado: si se arreglan todas, la lista vuelve sola.
        final verSolo =
            cuenta != null && _verSolo != null && cuenta.cuantas(_verSolo!) > 0
                ? _verSolo
                : null;

        // El filtro de estado no cuenta para los numeros de los chips: cada
        // chip dice cuantas veria con el resto de los filtros puestos.
        final texto = _busqueda.trim().toLowerCase();
        final filtradas = [
          for (final f in filas)
            if (dentroDelAlcance.contains(f.codigo) &&
                (texto.isEmpty || f.textoBuscable.contains(texto)))
              f.conParcial(alcance?.parciales[f.codigo]),
        ];
        // Si la propuesta sale de un escenario: la lista arranca reducida a sus
        // familias (y a las que el usuario marque de mas, etiquetadas).
        final delEscenario =
            estado.cambiosTipo?.familias.toSet() ?? const <int>{};
        final hayArranque = enLote && delEscenario.isNotEmpty;
        final delEscenarioPresentes = {
          for (final f in filas)
            if (delEscenario.contains(f.codigo)) f.codigo,
        };
        final soloEscenario = hayArranque && _soloEscenario;
        final candidatas =
            soloEscenario
                ? [
                  for (final f in filtradas)
                    if (delEscenarioPresentes.contains(f.codigo) ||
                        _marcadas.contains(f.codigo))
                      f,
                ]
                : filtradas;

        final visiblesSinOrden = [
          for (final f in candidatas)
            if (_vista.deja(f) &&
                (!enLote || !_soloEscritas || _escrita(f)) &&
                (verSolo == null ||
                    (_marcadas.contains(f.codigo) && _estado(f) == verSolo)))
              f,
        ];
        // Sin el interruptor, las marcadas del escenario van arriba, ancladas.
        final ancladas = [
          if (hayArranque && !soloEscenario)
            for (final f in visiblesSinOrden)
              if (f.activa &&
                  delEscenarioPresentes.contains(f.codigo) &&
                  _marcadas.contains(f.codigo))
                f,
        ];
        final visibles =
            ancladas.isEmpty
                ? visiblesSinOrden
                : [
                  ...ancladas,
                  for (final f in visiblesSinOrden)
                    if (!ancladas.contains(f)) f,
                ];
        int cuantas(_Vista v) => candidatas.where(v.deja).length;

        final cargadas = porCodigo.length;
        final listas = porCodigo.values.fold<int>(0, (s, a) => s + a.lineas);
        final variaciones = [
          for (final f in filas)
            if (f.variacionCosto != null) f.variacionCosto!,
        ];
        final variacionMedia =
            variaciones.isEmpty
                ? null
                : variaciones.reduce((a, b) => a + b) / variaciones.length;

        final escritas = enLote ? filas.where(_escrita).length : 0;
        final marcables = visibles.where((f) => f.activa).toList();
        final marcadasVisibles =
            marcables.where((f) => _marcadas.contains(f.codigo)).length;

        final lote = LoteFamilias(
          campo: _campo,
          estado: _estado,
          previa: (c) => _previas[c],
          costoDe: _costoDe,
          marcadas: _marcadas,
          habilitado: !_procesando,
          articulosDe: articulosDe,
          onMarcar: _alternarMarca,
          onAbrir: _abrir,
          onVerArticulos: _verArticulos,
          agregadas:
              hayArranque ? _marcadas.difference(delEscenario) : const <int>{},
          anclar: ancladas.length,
        );
        Widget barraAcciones() => BarraAccionesLote(
          aire: widget.aire,
          habilitado: !_procesando,
          marcadas: _marcadas.length,
          marcables: marcables.length,
          marcadasVisibles: marcadasVisibles,
          escritas: escritas,
          soloEscritas: _soloEscritas,
          onMarcarVisibles: (m) => _marcarVisibles(marcables, m),
          onPoner: (costo) => _ponerAMarcadas(filas, costo),
          onDeshacer: () => _deshacerEscrito(filas),
          onSoloEscritas: (v) => setState(() => _soloEscritas = v),
        );

        final Widget cuerpo;
        if (!datosListos && articulos.hasError) {
          cuerpo = MensajeError(
            error: articulos.error!,
            onReintentar: () => ref.invalidate(articulosPorFamiliasProvider),
          );
        } else if (esperandoPropuesta || !datosListos) {
          cuerpo = const EsqueletoLista(filas: 8, altoFila: 52);
        } else if (visibles.isEmpty) {
          cuerpo = _SinResultados(
            vista: _vista,
            total: filas.length,
            soloEscritas: enLote && _soloEscritas,
            verSolo: verSolo != null,
            onVerTodas:
                _vista == _Vista.todas &&
                        !(enLote && _soloEscritas) &&
                        verSolo == null
                    ? null
                    : () => setState(() {
                      _vista = _Vista.todas;
                      _soloEscritas = false;
                      _verSolo = null;
                    }),
          );
        } else if (widget.aire == Aire.amplio) {
          cuerpo = Padding(
            padding: EdgeInsets.fromLTRB(margen, Esp.xs, margen, Esp.m),
            child:
                enLote
                    ? TablaLoteFamilias(
                      filas: visibles,
                      lote: lote,
                      barra: barraAcciones(),
                    )
                    : _Tabla(
                      filas: visibles,
                      articulosDe: articulosDe,
                      onAbrir: _abrir,
                      onVerArticulos: _verArticulos,
                    ),
          );
        } else {
          cuerpo =
              enLote
                  ? TarjetasLoteFamilias(
                    filas: visibles,
                    lote: lote,
                    margen: margen,
                    columnas: widget.aire == Aire.medio ? 2 : 1,
                  )
                  : _Tarjetas(
                    filas: visibles,
                    margen: margen,
                    articulosDe: articulosDe,
                    onAbrir: _abrir,
                    onVerArticulos: _verArticulos,
                  );
        }

        // Las cifras de la propuesta: arriba como tablero al cargar de a una; en
        // lote, que quiere la tabla a la vista, bajan a una linea de la franja.
        final conTablero = !enLote && estado.existe;
        final resumen =
            enLote && estado.existe
                ? 'En la propuesta: $cargadas de ${catalogo.length} familias · '
                    '$listas ${listas == 1 ? 'lista' : 'listas'}'
                    '${variacionMedia == null ? '' : ' · costo ${variacionLegible(variacionMedia)}'}'
                : null;

        // Con el teclado abierto en teléfono (buscador, costo del lote) los encabezados no
        // dejan lugar a la lista: CabezaYLista los acota.
        return CabezaYLista(
          cabeza: [
            if (conTablero)
              Padding(
                padding: EdgeInsets.fromLTRB(margen, Esp.m, margen, 0),
                child: _Tablero(
                  compacto: chico,
                  cargadas: cargadas,
                  activas: catalogo.length,
                  listas: listas,
                  variacionMedia: variacionMedia,
                  conVariacion: variaciones.length,
                  cargando: armadas.isLoading,
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                margen,
                conTablero ? Esp.s : Esp.m,
                margen,
                Esp.s,
              ),
              child: FranjaModoFamilias(
                enLote: enLote,
                compacto: chico,
                habilitado: !_procesando,
                conPasos: !estado.existe,
                resumen: resumen,
                onEntrar: () => setState(() => _enLote = true),
                onSalir: () => _salirDelLote(filas),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margen, 0, margen, Esp.s),
              child: PanelAlcance(
                compacto: chico,
                filtro: _alcance,
                onCambio:
                    (f) => setState(() {
                      if (_cambiaFiltroPrincipal(_alcance, f)) _alFiltrar();
                      _alcance = f;
                    }),
                grupos: grupos,
                proveedores: proveedoresAlcance,
                tiposPara: tiposPara,
                resultado: alcance,
                busqueda: _busqueda,
                onBusqueda:
                    (t) => setState(() {
                      if (t.trim().isNotEmpty) _alFiltrar();
                      _busqueda = t;
                    }),
                escenario:
                    hayArranque
                        ? (
                          etiqueta:
                              'Solo las del escenario (${delEscenarioPresentes.length})',
                          activo: _soloEscenario,
                          onCambio: _cambiarSoloEscenario,
                          nota:
                              soloEscenario
                                  ? 'Mostrando ${delEscenarioPresentes.length} '
                                      '${delEscenarioPresentes.length == 1 ? 'familia' : 'familias'} '
                                      'del escenario ${estado.cambiosTipo!.nombre}. '
                                      'Para agregar otra, apague el filtro o busque.'
                                  : _apagadoSolo
                                  ? 'Se apagó «Solo las del escenario» porque usó la '
                                      'búsqueda o un filtro. Las familias marcadas se '
                                      'conservan.'
                                  : null,
                        )
                        : null,
                // En el telefono el campo es angosto: la pista corta no se corta.
                pistaBusqueda:
                    chico
                        ? 'Buscar familia'
                        : 'Código, grupo, proveedor, tipo o color',
                // Sin propuesta todas estan sin cargar: los chips no
                // separarian nada.
                vistas: [
                  if (estado.existe)
                    for (final v in _Vista.values)
                      (
                        etiqueta: '${v.etiqueta} (${cuantas(v)})',
                        elegida: _vista == v,
                        onElegir: () => setState(() => _vista = v),
                      ),
                ],
                aviso:
                    asyncGramajes.hasError && _alcance.tipo != null
                        ? 'No se pudo leer el tipo por gramaje: el filtro de '
                            'tipo usa el tipo de la familia.'
                        : null,
              ),
            ),
            // En escritorio la barra de acciones es parte de la tabla.
            if (enLote && widget.aire != Aire.amplio)
              Padding(
                padding: EdgeInsets.fromLTRB(margen, 0, margen, Esp.xs),
                child: barraAcciones(),
              ),
          ],
          lista: cuerpo,
          pie:
              enLote && cuenta != null
                  ? BarraLote(
                    cuenta: cuenta,
                    margen: margen,
                    compacto: chico,
                    avance: _avance,
                    verSolo: verSolo,
                    onVerSolo: (e) => setState(() => _verSolo = e),
                    // En el telefono el costo sube a la barra: a mano del pulgar.
                    costo:
                        chico
                            ? CostoParaMarcadas(
                              marcadas: _marcadas.length,
                              habilitado: !_procesando,
                              compacto: true,
                              onPoner: (costo) => _ponerAMarcadas(filas, costo),
                            )
                            : null,
                    onCalcular:
                        _procesando ||
                                cuenta.aCalcular == 0 ||
                                cuenta.invalidos > 0
                            ? null
                            : () => _calcularLote(filas),
                    onGuardar:
                        _procesando ||
                                cuenta.listas == 0 ||
                                cuenta.sinCalcular > 0 ||
                                cuenta.invalidos > 0
                            ? null
                            : () => _guardarLote(filas),
                  )
                  : null,
        );
      },
    );
  }
}

class _SinResultados extends StatelessWidget {
  const _SinResultados({
    required this.vista,
    required this.total,
    required this.soloEscritas,
    required this.verSolo,
    required this.onVerTodas,
  });

  final _Vista vista;
  final int total;
  final bool soloEscritas;

  /// Se filtra por el estado de la barra de abajo.
  final bool verSolo;
  final VoidCallback? onVerTodas;

  @override
  Widget build(BuildContext context) {
    final (titulo, detalle) =
        verSolo
            ? (
              'Ninguna de las familias a la vista está en ese estado',
              'Quite el filtro de estado o cambie los filtros de arriba.',
            )
            : soloEscritas
            ? (
              'Todavía no escribió ningún costo nuevo',
              'Escriba el costo en la columna Propuesto, o marque familias y '
                  'use «Aplicar a las marcadas».',
            )
            : switch (vista) {
              _Vista.cargadas => (
                'Ninguna familia de la propuesta coincide',
                'Pruebe con otro texto, amplíe el alcance o vea todas.',
              ),
              _Vista.sinCargar => (
                'No quedan familias sin cargar que coincidan',
                'Pruebe con otro texto, amplíe el alcance o vea todas.',
              ),
              _Vista.todas => (
                'Ninguna familia coincide',
                'Hay $total familias activas. Pruebe con otro texto o amplíe '
                    'el alcance.',
              ),
            };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: MensajeVacio(
            icono: Icons.search_off,
            titulo: titulo,
            detalle: detalle,
          ),
        ),
        if (onVerTodas != null)
          TextButton(
            onPressed: onVerTodas,
            child: const Text('Ver todas las familias'),
          ),
      ],
    );
  }
}

// Resumen y modo

/// Cuanto va armado: es lo primero que se lee al volver al paso.
class _Tablero extends StatelessWidget {
  const _Tablero({
    required this.compacto,
    required this.cargadas,
    required this.activas,
    required this.listas,
    required this.variacionMedia,
    required this.conVariacion,
    required this.cargando,
  });

  final bool compacto;
  final int cargadas;
  final int activas;
  final int listas;
  final double? variacionMedia;

  /// De cuantas familias sale la variacion media.
  final int conVariacion;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = variacionMedia;
    final espera = cargando ? '…' : null;

    final cifras = [
      CifraResumen(
        compacto: compacto,
        matiz: matizAzul,
        icono: Icons.inventory_2_outlined,
        rotulo: compacto ? 'Familias' : 'Familias en la propuesta',
        valor: espera ?? '$cargadas',
        detalle: 'de $activas activas',
      ),
      CifraResumen(
        compacto: compacto,
        matiz: matizVioleta,
        icono: Icons.price_change_outlined,
        rotulo: compacto ? 'Listas' : 'Listas con precio propuesto',
        valor: espera ?? '$listas',
        detalle: compacto ? 'con precio' : 'entre todas las sucursales',
      ),
      CifraResumen(
        compacto: compacto,
        matiz: v == null ? cs.outline : colorVariacion(cs, v),
        icono: v == null ? Icons.trending_flat_rounded : iconoVariacion(v),
        rotulo: compacto ? 'Costo' : 'Costo propuesto vs. actual',
        valor: espera ?? (v == null ? '--' : variacionLegible(v)),
        colorValor: v == null ? null : colorVariacion(cs, v),
        detalle:
            v == null
                ? 'sin costos que comparar'
                : (compacto
                    ? 'en promedio'
                    : 'promedio de $conVariacion '
                        '${conVariacion == 1 ? 'familia' : 'familias'}'),
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < cifras.length; i++) ...[
          if (i > 0) SizedBox(width: compacto ? Esp.s : Esp.m),
          Expanded(child: cifras[i]),
        ],
      ],
    );
  }
}

// Celdas

/// "Cargar precios" en el tono principal y "Editar" en el ambar de editar de
/// las propuestas: el mismo color hace lo mismo en todo el modulo.
class _BotonFamilia extends StatelessWidget {
  const _BotonFamilia({required this.fila, required this.onPressed});

  final FilaFamilia fila;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (!fila.enPropuesta) {
      return FilledButton.tonalIcon(
        onPressed: onPressed,
        icon: const Icon(Icons.add_circle_outline, size: 18),
        label: const Text('Cargar precios'),
        style: FilledButton.styleFrom(
          backgroundColor: cs.primaryContainer,
          foregroundColor: cs.onPrimaryContainer,
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    final t = AccionDePropuesta.editar.tonos(cs);
    // El ambar puro sobre su propio fondo claro no se lee como texto: en claro
    // se oscurece; en oscuro [tonosDeMatiz] ya lo aclaro.
    final tinta =
        cs.brightness == Brightness.dark
            ? t.icono
            : Color.lerp(t.icono, Colors.black, 0.4)!;
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: const Icon(Icons.edit_outlined, size: 18),
      label: const Text('Editar'),
      style: FilledButton.styleFrom(
        backgroundColor: t.fondo,
        foregroundColor: tinta,
        side: BorderSide(color: t.icono.withValues(alpha: 0.45)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// El codigo con un circulo que dice si la familia ya esta en la propuesta.
class _CeldaCodigo extends StatelessWidget {
  const _CeldaCodigo({required this.fila});

  final FilaFamilia fila;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final verde = tonosDeMatiz(matizVerde, cs).icono;

    return Tooltip(
      message: fila.enPropuesta ? 'Ya está en la propuesta' : 'Sin cargar',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            fila.enPropuesta
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: fila.enPropuesta ? verde : cs.outlineVariant,
          ),
          const SizedBox(width: Esp.s),
          celdaNumero(context, '${fila.codigo}', fuerte: true),
        ],
      ),
    );
  }
}

/// La descripcion y, debajo, el proveedor: dos datos en un renglon de 52 px
/// en lugar de dos columnas.
class _CeldaFamilia extends StatelessWidget {
  const _CeldaFamilia({required this.fila});

  final FilaFamilia fila;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final p = fila.parcial;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                fila.descripcion,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(
                  fontWeight: Peso.titulo,
                  color: fila.familia == null ? cs.error : cs.onSurface,
                ),
              ),
            ),
            if (p != null) ...[
              const SizedBox(width: Esp.xs),
              EtiquetaParcial(dentro: p.dentro, total: p.total),
            ],
          ],
        ),
        if (fila.proveedor.trim().isNotEmpty)
          Text(
            fila.proveedor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );
  }
}

// De a una

class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.filas,
    required this.articulosDe,
    required this.onAbrir,
    required this.onVerArticulos,
  });

  final List<FilaFamilia> filas;
  final List<ArticuloPrecioEntity>? Function(int codigo) articulosDe;
  final ValueChanged<FilaFamilia> onAbrir;
  final void Function(FilaFamilia, List<ArticuloPrecioEntity>?) onVerArticulos;

  @override
  Widget build(BuildContext context) {
    // 1.072 px: el proveedor va debajo de la familia y no en una columna.
    return TablaPropuesta<FilaFamilia>(
      filas: filas,
      alTocarFila: onAbrir,
      columnas: [
        ColumnaPropuesta(
          'Código',
          96,
          (c, f) => _CeldaCodigo(fila: f),
          alinear: Alignment.centerLeft,
        ),
        ColumnaPropuesta(
          'Familia y proveedor',
          304,
          (c, f) => _CeldaFamilia(fila: f),
          alinear: Alignment.centerLeft,
        ),
        ColumnaPropuesta(
          'Artículos',
          124,
          (c, f) => BotonArticulos(
            articulos: articulosDe(f.codigo),
            onVer: () => onVerArticulos(f, articulosDe(f.codigo)),
          ),
          alinear: Alignment.centerLeft,
          ayuda:
              'Los artículos del catálogo que cambian de precio con la '
              'familia. Tóquelo para verlos.',
        ),
        ColumnaPropuesta(
          'Actual',
          108,
          (c, f) => celdaNumero(
            c,
            f.costoActual == null ? '--' : fmtMonto.format(f.costoActual!),
          ),
          banda: 'Costo por tonelada (USD)',
          ayuda: 'Costo vigente de la familia.',
        ),
        ColumnaPropuesta(
          'Propuesto',
          116,
          (c, f) => celdaNumero(
            c,
            f.costoPropuesto == null
                ? '--'
                : fmtMonto.format(f.costoPropuesto!),
            fuerte: true,
          ),
          banda: 'Costo por tonelada (USD)',
          ayuda: 'El costo cargado en esta propuesta.',
        ),
        ColumnaPropuesta(
          'Variación',
          100,
          (c, f) => CeldaVariacion(variacion: f.variacionCosto),
          banda: 'Costo por tonelada (USD)',
          ayuda: 'Cuánto sube o baja el costo propuesto contra el actual.',
        ),
        ColumnaPropuesta(
          'Listas',
          64,
          (c, f) =>
              celdaNumero(c, f.enPropuesta ? '${f.armada!.lineas}' : '--'),
          ayuda: 'Listas de precios con precio propuesto.',
        ),
        ColumnaPropuesta(
          '',
          160,
          (c, f) => _BotonFamilia(fila: f, onPressed: () => onAbrir(f)),
          alinear: Alignment.centerRight,
        ),
      ],
    );
  }
}

/// El telefono: tarjetas; la tarjeta entera abre la familia y el boton lo
/// dice.
class _Tarjetas extends StatelessWidget {
  const _Tarjetas({
    required this.filas,
    required this.margen,
    required this.articulosDe,
    required this.onAbrir,
    required this.onVerArticulos,
  });

  final List<FilaFamilia> filas;
  final double margen;
  final List<ArticuloPrecioEntity>? Function(int codigo) articulosDe;
  final ValueChanged<FilaFamilia> onAbrir;
  final void Function(FilaFamilia, List<ArticuloPrecioEntity>?) onVerArticulos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(margen, Esp.xs, margen, Esp.xl),
      itemCount: filas.length,
      itemBuilder: (context, i) {
        final f = filas[i];
        final v = f.variacionCosto;
        final articulos = articulosDe(f.codigo);
        return TarjetaPropuesta(
          titulo: 'Familia ${f.codigo}',
          subtitulo: f.descripcion,
          etiqueta:
              f.enPropuesta
                  ? const Etiqueta(texto: 'Cargada', tono: TonoEtiqueta.exito)
                  : null,
          alTocar: () => onAbrir(f),
          destacado: Row(
            children: [
              Expanded(
                child: _Dato(
                  rotulo: 'Costo actual',
                  valor:
                      f.costoActual == null
                          ? '--'
                          : montoLegible(f.costoActual!, moneda: 'USD'),
                ),
              ),
              if (f.costoPropuesto != null) ...[
                Icon(Icons.arrow_forward, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: Esp.s),
                Expanded(
                  child: _Dato(
                    rotulo: 'Propuesto',
                    valor: montoLegible(f.costoPropuesto!, moneda: 'USD'),
                  ),
                ),
                if (v != null) CeldaVariacion(variacion: v),
              ],
            ],
          ),
          datos: [
            if (f.proveedor.isNotEmpty)
              FilaDeDato(
                rotulo: 'Proveedor',
                valor: f.proveedor,
                esNumero: false,
              ),
            if (f.enPropuesta)
              FilaDeDato(
                rotulo: 'Listas propuestas',
                valor: '${f.armada!.lineas}',
              ),
            if (f.parcial != null)
              Align(
                alignment: Alignment.centerLeft,
                child: EtiquetaParcial(
                  dentro: f.parcial!.dentro,
                  total: f.parcial!.total,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: Esp.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Flexible: con la letra grande los dos botones no entran.
                  Flexible(
                    child: BotonArticulos(
                      articulos: articulos,
                      onVer: () => onVerArticulos(f, articulos),
                    ),
                  ),
                  const SizedBox(width: Esp.s),
                  _BotonFamilia(fila: f, onPressed: () => onAbrir(f)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(rotulo, style: context.apagado()),
      Text(valor, style: context.numero(fuerte: true)),
    ],
  );
}
