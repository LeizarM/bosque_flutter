import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/ban_bancarizacion_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/bancarizacion_excel_service.dart';
import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_formatos.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_parametros.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_piezas.dart';
import 'package:bosque_flutter/presentation/widgets/bancarizacion/ban_tabla.dart';
import 'package:bosque_flutter/presentation/widgets/horas-extras/hex_pestanas.dart';

/// `tbanBancarizacion/Reporte`: Contabilidad elige base de SAP, mes y año, ve
/// transacciones, ventas y compras en una pestaña cada una, corrige lo que haga falta y exporta las tres a un Excel para
/// subir al SIAT. Las correcciones no se guardan: solo viajan en el Excel.
class BanBancarizacionScreen extends ConsumerStatefulWidget {
  const BanBancarizacionScreen({super.key});

  @override
  ConsumerState<BanBancarizacionScreen> createState() =>
      _BanBancarizacionScreenState();
}

class _BanBancarizacionScreenState extends ConsumerState<BanBancarizacionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _pestanas = TabController(
    length: BanReporte.values.length,
    vsync: this,
  );

  String? _base;
  late int _anio;
  late int _mes;
  bool _exportando = false;

  /// Del año actual hacia atrás: la bancarización se declara sobre meses
  /// cerrados.
  late final List<int> _anios = [
    for (var a = DateTime.now().year; a >= DateTime.now().year - 5; a--) a,
  ];

  BanReporte get _reporte => BanReporte.values[_pestanas.index];

  @override
  void initState() {
    super.initState();
    // El mes anterior: es el que se declara.
    final anterior = DateTime(DateTime.now().year, DateTime.now().month - 1);
    _anio = anterior.year;
    _mes = anterior.month;
    _pestanas.addListener(_alCambiarPestana);
  }

  @override
  void dispose() {
    _pestanas
      ..removeListener(_alCambiarPestana)
      ..dispose();
    super.dispose();
  }

  void _alCambiarPestana() {
    if (_pestanas.indexIsChanging) return;
    ref.read(banBancarizacionProvider.notifier).ver(_reporte);
    setState(() {});
  }

  /// Confirma antes de perder correcciones; true si no había o se aceptó.
  Future<bool> _perderCorrecciones(int cuantas, String accion) async {
    if (cuantas == 0) return true;
    final ok = await confirmar(
      context,
      titulo: 'Se pierden las correcciones',
      detalle:
          'Hay ${cuentaBan(cuantas, 'fila corregida', 'filas corregidas')}. '
          'Las correcciones no se guardan en ningún lado: si continúas, se '
          'pierden.',
      textoConfirmar: accion,
      destructiva: true,
    );
    return ok && mounted;
  }

  Future<void> _consultar() async {
    final base = _base;
    if (base == null) return;
    final estado = ref.read(banBancarizacionProvider);
    if (!await _perderCorrecciones(estado.totalCorregidas, 'Consultar')) {
      return;
    }
    ref.read(banBancarizacionProvider.notifier).consultar((
      baseDatos: base,
      anio: _anio,
      mes: _mes,
    ), _reporte);
  }

  Future<void> _recargar(BanReporte r) async {
    final estado = ref.read(banBancarizacionProvider);
    if (!await _perderCorrecciones(estado.corregidas(r), 'Recargar')) return;
    ref.read(banBancarizacionProvider.notifier).recargar(r);
  }

  Future<void> _descartar(BanReporte r) async {
    final estado = ref.read(banBancarizacionProvider);
    if (!await _perderCorrecciones(estado.corregidas(r), 'Descartar')) return;
    ref.read(banBancarizacionProvider.notifier).descartar(r);
  }

  /// Pide los reportes que falten y entrega el Excel con las tres hojas.
  Future<void> _exportar() async {
    final consulta = ref.read(banBancarizacionProvider).consulta;
    if (consulta == null || _exportando) return;
    setState(() => _exportando = true);
    try {
      final reportes =
          await ref.read(banBancarizacionProvider.notifier).paraExcel();
      final guardado = await BancarizacionExcelService.exportar(
        consulta: consulta,
        reportes: reportes,
      );
      if (!mounted || !guardado) return;
      final cuantas = reportes.values.fold(0, (s, f) => s + f.length);
      mostrarAviso(
        context,
        'Excel generado: ${cuentaBan(cuantas, 'fila', 'filas')} en '
        'Transacciones, Ventas y Compras.',
      );
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoErrorBan(e), tono: TonoAviso.error);
      }
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(banBancarizacionProvider);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final relleno = Aire.de(c.maxWidth).esChico ? Esp.m : Esp.xl;
          final arriba = <Widget>[
            const EncabezadoBan(
              titulo: 'Bancarización',
              detalle:
                  'Transacciones, ventas y compras del mes por base de SAP. '
                  'Corrige lo necesario y exporta las tres hojas a Excel para '
                  'subirlas al SIAT.',
            ),
            const SizedBox(height: Esp.l),
            ParametrosBan(
              base: _base,
              anio: _anio,
              mes: _mes,
              anios: _anios,
              alElegirBase: (b) => setState(() => _base = b),
              alElegirAnio: (a) => setState(() => _anio = a),
              alElegirMes: (m) => setState(() => _mes = m),
              alConsultar: _base == null ? null : _consultar,
              alExportar: estado.consulta == null ? null : _exportar,
              exportando: _exportando,
            ),
            const SizedBox(height: Esp.m),
            BarraPestanasHex(
              controlador: _pestanas,
              anchoMaximo: 560,
              pestanas: [
                for (final r in BanReporte.values)
                  pestanaHex(
                    icono: _icono(r),
                    texto: r.titulo,
                    cuenta: estado.de(r)?.valueOrNull?.length,
                  ),
              ],
            ),
            const SizedBox(height: Esp.m),
          ];
          final contenido = _contenido(estado);

          // Con alto de sobra la tabla ocupa el resto de la ventana; en un
          // teléfono la página se desplaza y la tabla tiene un alto fijo.
          if (c.maxHeight >= 640) {
            return Padding(
              padding: EdgeInsets.all(relleno),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...arriba, Expanded(child: contenido)],
              ),
            );
          }
          return SingleChildScrollView(
            padding: EdgeInsets.all(relleno),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...arriba, SizedBox(height: 520, child: contenido)],
            ),
          );
        },
      ),
    );
  }

  static IconData _icono(BanReporte r) => switch (r) {
    BanReporte.transacciones => Icons.handshake_outlined,
    BanReporte.ventas => Icons.point_of_sale_outlined,
    BanReporte.compras => Icons.shopping_cart_outlined,
  };

  Widget _contenido(BanEstado estado) {
    final consulta = estado.consulta;
    if (consulta == null) {
      return const MensajeVacio(
        icono: Icons.account_balance_outlined,
        titulo: 'Elige la base de datos y el mes',
        detalle:
            'Con «Consultar» se carga la pestaña abierta; las otras se cargan '
            'al abrirlas o al exportar a Excel.',
      );
    }
    final r = _reporte;
    final valor = estado.de(r);
    if (valor == null) return const EsqueletoLista();
    return valor.when(
      skipLoadingOnReload: false,
      loading: () => const EsqueletoLista(),
      error:
          (e, _) => vistaErrorBan(
            e,
            reintentar:
                () => ref.read(banBancarizacionProvider.notifier).recargar(r),
          ),
      data: (filas) {
        if (filas.isEmpty) {
          return MensajeVacio(
            icono: Icons.inbox_outlined,
            titulo: 'Sin ${r.titulo.toLowerCase()} en el mes',
            detalle:
                '${consulta.baseDatos} no tiene ${r.descripcion.toLowerCase()} '
                'para ${periodoBan(consulta.anio, consulta.mes)}. En el Excel '
                'su hoja sale solo con los encabezados.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _barraReporte(estado, r, filas.length),
            const SizedBox(height: Esp.s),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Esquina.chica),
                child: TablaBan(
                  key: ValueKey(estado.claveTabla(r)),
                  reporte: r,
                  filas: filas,
                  alEditar:
                      (indice, campo, v) => ref
                          .read(banBancarizacionProvider.notifier)
                          .editar(r, indice, campo, v),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Qué se ve (base, mes y filas), cuántas se corrigieron y las acciones
  /// sobre el reporte abierto.
  Widget _barraReporte(BanEstado estado, BanReporte r, int filas) {
    final consulta = estado.consulta!;
    final corregidas = estado.corregidas(r);
    final cs = Theme.of(context).colorScheme;
    return Wrap(
      spacing: Esp.m,
      runSpacing: Esp.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${consulta.baseDatos} · ${periodoBan(consulta.anio, consulta.mes)} · '
          '${cuentaBan(filas, 'fila', 'filas')}',
          style: context.tituloSeccion(),
        ),
        if (corregidas > 0)
          Text(
            cuentaBan(corregidas, 'corregida', 'corregidas'),
            style: TextStyle(color: cs.tertiary, fontWeight: Peso.titulo),
          ),
        Text(
          'Doble clic o Enter en una celda para corregirla; solo se usa en '
          'el Excel, no se guarda.',
          style: context.apagado(),
        ),
        if (corregidas > 0)
          TextButton.icon(
            onPressed: () => _descartar(r),
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Descartar correcciones'),
          ),
        IconButton(
          tooltip: 'Volver a consultar ${r.titulo.toLowerCase()}',
          onPressed: () => _recargar(r),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}

/// «1 fila», «3 filas».
String cuentaBan(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';
