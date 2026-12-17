import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/domain/entities/historial_prestamo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';

/// El color solo dice en qué quedó el préstamo: devuelto = éxito, en uso o por aprobar = aviso,
/// rechazada = error.
TonoEtiqueta tonoDeHistorial(String estado) {
  if (estado == 'Devuelto') return TonoEtiqueta.exito;
  if (estado == 'En uso' || estado.startsWith('Pendiente')) {
    return TonoEtiqueta.aviso;
  }
  if (estado == 'Rechazada') return TonoEtiqueta.error;
  return TonoEtiqueta.neutro;
}

String _km(double? v) => v == null ? '--' : '${v.toStringAsFixed(1)} km';

/// Historial de solicitudes y préstamos de la sucursal entre dos fechas de solicitud.
/// Por defecto, los últimos 30 días.
class HistorialPrestamosVista extends ConsumerStatefulWidget {
  const HistorialPrestamosVista({super.key, required this.codSucursal});
  final int codSucursal;

  @override
  ConsumerState<HistorialPrestamosVista> createState() =>
      _HistorialPrestamosVistaState();
}

class _HistorialPrestamosVistaState
    extends ConsumerState<HistorialPrestamosVista> {
  late DateTimeRange _rango;

  @override
  void initState() {
    super.initState();
    final hoy = DateUtils.dateOnly(DateTime.now());
    _rango = DateTimeRange(
      start: hoy.subtract(const Duration(days: 30)),
      end: hoy,
    );
  }

  Future<void> _elegirRango() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _rango,
      helpText: 'Fecha de solicitud: desde y hasta',
      saveText: 'Aplicar',
    );
    if (r != null) setState(() => _rango = r);
  }

  @override
  Widget build(BuildContext context) {
    final filtro = (
      codSucursal: widget.codSucursal,
      desde: _rango.start,
      hasta: _rango.end,
    );
    final datos = ref.watch(historialPrestamosProvider(filtro));
    final total = datos.valueOrNull?.length;

    return Column(
      children: [
        PanelFiltros(
          resumen:
              '${total ?? '…'} registros · ${fechaCorta(_rango.start)} a ${fechaCorta(_rango.end)}',
          children: [
            OutlinedButton.icon(
              onPressed: _elegirRango,
              icon: const Icon(Icons.date_range),
              label: Text(
                '${fechaCorta(_rango.start)} - ${fechaCorta(_rango.end)}',
              ),
            ),
          ],
        ),
        Expanded(
          child: datos.when(
            loading: () => const EsqueletoLista(),
            error:
                (e, _) => MensajeError(
                  error: e.toString().replaceFirst('Exception: ', ''),
                  onReintentar: () => ref.invalidate(historialPrestamosProvider(filtro)),
                ),
            data:
                (lista) =>
                    lista.isEmpty
                        ? const MensajeVacio(
                          icono: Icons.history,
                          titulo: 'Sin préstamos en este rango',
                          detalle:
                              'No hay solicitudes de vehículos con esa fecha de solicitud. Amplía el rango de fechas.',
                        )
                        : ListaPrestamo<HistorialPrestamoEntity>(
                          items: lista,
                          columnas: const [
                            ColumnaPrestamo('N.º', ancho: 56, soloAmplio: true),
                            ColumnaPrestamo('Solicitud', flex: 2),
                            ColumnaPrestamo('Solicitante', flex: 3),
                            ColumnaPrestamo('Sucursal', flex: 2, soloAmplio: true),
                            ColumnaPrestamo('Vehículo', flex: 3),
                            ColumnaPrestamo('Estado', flex: 3),
                            ColumnaPrestamo('Entrega', flex: 2, soloAmplio: true),
                            ColumnaPrestamo('Devolución', flex: 2, soloAmplio: true),
                            ColumnaPrestamo('Recorrido', flex: 2),
                          ],
                          celdas:
                              (h) => [
                                CeldaTexto('${h.idSolicitud}'),
                                CeldaTexto(h.fechaSolicitud),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CeldaTexto(h.solicitante),
                                    CeldaTexto(h.motivo, apagado: true, maxLines: 1),
                                  ],
                                ),
                                CeldaTexto(h.sucursal),
                                CeldaTexto(h.coche),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Etiqueta(
                                    texto: h.estado,
                                    tono: tonoDeHistorial(h.estado),
                                  ),
                                ),
                                CeldaTexto(h.fechaEntrega.isEmpty ? '--' : h.fechaEntrega),
                                CeldaTexto(
                                  h.fechaDevolucion.isEmpty ? '--' : h.fechaDevolucion,
                                ),
                                CeldaTexto(_km(h.kmRecorridos)),
                              ],
                          tarjeta: _tarjeta,
                        ),
          ),
        ),
      ],
    );
  }

  Widget _tarjeta(HistorialPrestamoEntity h) => TarjetaPrestamo(
    titulo: 'Solicitud #${h.idSolicitud} · ${h.coche}',
    etiqueta: Etiqueta(texto: h.estado, tono: tonoDeHistorial(h.estado)),
    datos: [
      ('Solicitante', h.solicitante),
      if (h.sucursal.isNotEmpty) ('Sucursal', h.sucursal),
      ('Solicitud', h.fechaSolicitud),
      ('Motivo', h.motivo),
      if (h.fechaEntrega.isNotEmpty) ('Entrega', h.fechaEntrega),
      if (h.entregadoPor.isNotEmpty) ('Entregó', h.entregadoPor),
      if (h.fechaDevolucion.isNotEmpty) ('Devolución', h.fechaDevolucion),
      if (h.kmRecorridos != null) ('Recorrido', _km(h.kmRecorridos)),
    ],
  );
}
