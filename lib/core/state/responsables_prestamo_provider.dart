import 'package:bosque_flutter/core/state/prestamo_vehiculos_provider.dart';
import 'package:bosque_flutter/domain/entities/responsable_prestamo_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quién aprueba y quién entrega/recibe coches (tabla tpre_Responsable).
final responsablesPrestamoProvider =
    FutureProvider.autoDispose<List<ResponsablePrestamoEntity>>((ref) async {
      return await ref.watch(prestamoVehiculosProvider).lstResponsables();
    });
