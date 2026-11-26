import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/domain/entities/solicitud_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/prestamo_piezas.dart';

/// Las solicitudes del empleado con su estado. Cuerpo de una pestaña: sin Scaffold propio.
class SolicitudVehiculosScreen extends ConsumerStatefulWidget {
  const SolicitudVehiculosScreen({super.key});

  @override
  ConsumerState<SolicitudVehiculosScreen> createState() =>
      _SolicitudVehiculosScreenState();
}

/// 'yyyy-MM-dd HH:mm:ss' → 'dd/MM/yyyy'; si no se puede leer, lo que venga.
String _fecha(String cad) {
  final f = DateTime.tryParse(cad);
  return f != null ? fechaCorta(f) : (cad.isEmpty ? '--' : cad.split(' ').first);
}

TonoEtiqueta _tono(String estado) {
  final e = estado.toLowerCase();
  if (e.startsWith('aprob')) return TonoEtiqueta.exito;
  if (e.startsWith('rechaz')) return TonoEtiqueta.error;
  if (e.startsWith('pend')) return TonoEtiqueta.aviso;
  return TonoEtiqueta.neutro;
}

class _SolicitudVehiculosScreenState
    extends ConsumerState<SolicitudVehiculosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    final codEmpleado = await ref.read(userProvider.notifier).getCodEmpleado();
    if (!mounted) return;
    await ref
        .read(solicitudesNotifierProvider.notifier)
        .cargarSolicitudesEmpleado(codEmpleado);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(solicitudesNotifierProvider);

    if (state.status == FetchStatus.initial ||
        state.status == FetchStatus.loading) {
      return const EsqueletoLista();
    }
    if (state.status == FetchStatus.error) {
      return MensajeError(error: state.errorMessage, onReintentar: _cargar);
    }
    if (state.solicitudes.isEmpty) {
      return const MensajeVacio(
        icono: Icons.assignment_outlined,
        titulo: 'Aún no tienes solicitudes',
        detalle:
            'Cuando pidas un vehículo aparecerá aquí con su estado. Usa «Nueva solicitud» para hacer la primera.',
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ListaPrestamo<SolicitudChoferEntity>(
        items: state.solicitudes,
        columnas: const [
          ColumnaPrestamo('N.º', ancho: 56),
          ColumnaPrestamo('Fecha', flex: 2),
          ColumnaPrestamo('Motivo', flex: 5),
          ColumnaPrestamo('A nombre de', flex: 3),
          ColumnaPrestamo('Cargo', flex: 3, soloAmplio: true),
          ColumnaPrestamo('Chofer', ancho: 72),
          ColumnaPrestamo('Estado', flex: 2),
        ],
        celdas:
            (s) => [
              CeldaTexto('${s.idSolicitud}'),
              CeldaTexto(_fecha(s.fechaSolicitudCad)),
              CeldaTexto(s.motivo),
              // El solicitante y, si otra persona la registró por él, quién fue.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CeldaTexto(s.solicitante.isEmpty ? '--' : s.solicitante),
                  if (s.registradoPor.isNotEmpty)
                    CeldaTexto(
                      'Registrada por ${s.registradoPor}',
                      apagado: true,
                      maxLines: 1,
                    ),
                ],
              ),
              CeldaTexto(s.cargo, apagado: true),
              CeldaTexto(s.requiereChofer == 1 ? 'Sí' : 'No'),
              Align(
                alignment: Alignment.centerLeft,
                child: Etiqueta(texto: s.estadoCad, tono: _tono(s.estadoCad)),
              ),
            ],
        tarjeta:
            (s) => TarjetaPrestamo(
              titulo: 'Solicitud #${s.idSolicitud}',
              etiqueta: Etiqueta(texto: s.estadoCad, tono: _tono(s.estadoCad)),
              datos: [
                ('Fecha', _fecha(s.fechaSolicitudCad)),
                ('Motivo', s.motivo),
                if (s.solicitante.isNotEmpty) ('A nombre de', s.solicitante),
                if (s.registradoPor.isNotEmpty)
                  ('Registrada por', s.registradoPor),
                ('Cargo', s.cargo),
                ('Chofer', s.requiereChofer == 1 ? 'Sí' : 'No'),
              ],
            ),
      ),
    );
  }
}
