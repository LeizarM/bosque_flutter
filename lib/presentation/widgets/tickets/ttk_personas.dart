import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/ttk_bingo_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/ui/visor_pdf.dart';
import 'package:bosque_flutter/core/utils/tablas_utils.dart';
import 'package:bosque_flutter/domain/entities/ttk_bingo_entity.dart';
import 'package:bosque_flutter/domain/entities/ttk_empleado_bingo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/tickets/ttk_comun.dart';
import 'package:bosque_flutter/presentation/widgets/tickets/ttk_eventos_dialogos.dart'
    show conEsperaTtk;
import 'package:bosque_flutter/presentation/widgets/tickets/ttk_pdf.dart';

/// Reporte «Personas»: quién tiene cartón y quién no, con filtro, conteos y PDF.
class PersonasBingoTtk extends ConsumerStatefulWidget {
  const PersonasBingoTtk({super.key, required this.bingo});

  final TtkBingoEntity bingo;

  @override
  ConsumerState<PersonasBingoTtk> createState() => _PersonasBingoTtkState();
}

class _PersonasBingoTtkState extends ConsumerState<PersonasBingoTtk> {
  final _buscador = TextEditingController();
  Timer? _espera;
  String _buscar = '';

  /// null: todos; true: con cartón; false: sin cartón.
  bool? _conCarton;

  @override
  void dispose() {
    _espera?.cancel();
    _buscador.dispose();
    super.dispose();
  }

  void _alEscribir(String t) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _buscar = t.trim());
    });
  }

  List<TtkEmpleadoBingoEntity> _filtrar(List<TtkEmpleadoBingoEntity> l) =>
      _conCarton == null
          ? l
          : [
            for (final e in l)
              if ((e.cartonesAsignados > 0) == _conCarton) e,
          ];

  String _detalle(TtkEmpleadoBingoEntity e) =>
      e.cargo?.isNotEmpty == true ? e.cargo! : e.categoriaTexto;

  Future<void> _pdf(List<TtkEmpleadoBingoEntity> lista) async {
    final titulo = switch (_conCarton) {
      null => 'Personas',
      true => 'Personas con cartón',
      false => 'Personas sin cartón',
    };
    try {
      final bytes = await conEsperaTtk(
        context,
        'Preparando la lista…',
        () => ttkPdfPersonas(
          [
            for (final e in lista)
              (
                nombre: ttkOGuion(e.nombreCompleto),
                detalle: _detalle(e),
                cartones: e.cartonesAsignados,
              ),
          ],
          nombreEvento: widget.bingo.nombreEvento,
          titulo: titulo,
        ),
      );
      if (!mounted || bytes == null) return;
      await mostrarPdf(
        context,
        bytes: bytes,
        titulo: '$titulo · ${widget.bingo.nombreEvento}',
        nombreArchivo: 'personas_bingo.pdf',
      );
    } catch (e) {
      if (mounted) {
        mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtro = (codBingo: widget.bingo.codBingo!, buscar: _buscar);
    final datos = ref.watch(ttkEmpleadosBingoProvider(filtro));
    return datos.when(
      skipLoadingOnReload: true,
      loading: () => const EsqueletoListaTtk(),
      error:
          (e, _) => MensajeError(
            error: e,
            onReintentar:
                () => ref.invalidate(ttkEmpleadosBingoProvider(filtro)),
          ),
      data: (todas) {
        final con = todas.where((e) => e.cartonesAsignados > 0).length;
        final lista = _filtrar(todas);
        return ListadoTtk<TtkEmpleadoBingoEntity>(
          filas: lista,
          buscador: _buscador,
          alBuscar: _alEscribir,
          pistaBuscar: 'Nombre de la persona',
          filtros: [
            Text(
              '${todas.length} personas · $con con cartón · '
              '${todas.length - con} sin cartón',
              style: context.apagado(),
            ),
            DropdownButtonHideUnderline(
              child: DropdownButton<bool?>(
                value: _conCarton,
                borderRadius: BorderRadius.circular(Esquina.chica),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Todos')),
                  DropdownMenuItem(value: true, child: Text('Con cartón')),
                  DropdownMenuItem(value: false, child: Text('Sin cartón')),
                ],
                onChanged: (v) => setState(() => _conCarton = v),
              ),
            ),
            OutlinedButton.icon(
              onPressed: lista.isEmpty ? null : () => _pdf(lista),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('PDF'),
            ),
          ],
          columnas: [
            BosqueColumn(
              label: 'Nombre',
              flex: 5,
              cellBuilder: (e) => Text(ttkOGuion(e.nombreCompleto)),
            ),
            BosqueColumn(
              label: 'Cargo o condición',
              flex: 3,
              cellBuilder: (e) => Text(_detalle(e), style: context.apagado()),
            ),
            BosqueColumn(
              label: 'Cartones',
              flex: 2,
              alignment: Alignment.center,
              cellBuilder:
                  (e) =>
                      e.cartonesAsignados > 0
                          ? Etiqueta(
                            texto: '${e.cartonesAsignados}',
                            tono: TonoEtiqueta.exito,
                          )
                          : const Etiqueta(
                            texto: 'Sin cartón',
                            tono: TonoEtiqueta.aviso,
                          ),
            ),
          ],
          tarjeta:
              (e) => TarjetaTtk(
                titulo: ttkOGuion(e.nombreCompleto),
                subtitulo: _detalle(e),
                etiquetas: [
                  e.cartonesAsignados > 0
                      ? Etiqueta(
                        texto:
                            e.cartonesAsignados == 1
                                ? '1 cartón'
                                : '${e.cartonesAsignados} cartones',
                        tono: TonoEtiqueta.exito,
                      )
                      : const Etiqueta(
                        texto: 'Sin cartón',
                        tono: TonoEtiqueta.aviso,
                      ),
                ],
              ),
        );
      },
    );
  }
}
