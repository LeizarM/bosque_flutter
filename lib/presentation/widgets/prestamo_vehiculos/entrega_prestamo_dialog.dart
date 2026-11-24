import 'package:flutter/material.dart';

import 'package:bosque_flutter/domain/entities/prestamo_chofer_entity.dart';
import 'package:bosque_flutter/presentation/widgets/prestamo_vehiculos/dialogo_estado_coche.dart';

/// Entrega del coche: kilometraje, combustible y estado de cada zona.
/// Devuelve el mapa de la entrega, o null si se cancela.
class EntregaPrestamoDialog extends StatelessWidget {
  final PrestamoChoferEntity solicitud;

  const EntregaPrestamoDialog({super.key, required this.solicitud});

  @override
  Widget build(BuildContext context) =>
      DialogoEstadoCoche(modo: ModoCoche.entrega, solicitud: solicitud);
}
