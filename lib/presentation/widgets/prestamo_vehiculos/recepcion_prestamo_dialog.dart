import 'package:flutter/material.dart';

import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/dialogo_estado_coche.dart';

/// Devolución del coche: quien lo recibe verifica las 5 zonas. Devuelve el mapa
/// de la recepción, o null si se cancela.
class RecepcionPrestamoDialog extends StatelessWidget {
  final PrestamoChoferEntity solicitud;

  const RecepcionPrestamoDialog({super.key, required this.solicitud});

  @override
  Widget build(BuildContext context) =>
      DialogoEstadoCoche(modo: ModoCoche.recepcion, solicitud: solicitud);
}
