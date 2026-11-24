import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';

/// Módulo de limpieza de predios (`/limpieza`). Un método por endpoint. El
/// usuario y el empleado salen del token: nunca viajan en el cuerpo. Los
/// rechazos del negocio (400) se lanzan como excepción con el texto del servidor.
abstract class LimpiezaRepository {
  /// Predios activos de la sucursal del cargo del empleado.
  Future<List<PredioEntity>> misPredios();

  /// Elementos vigentes hoy en el predio, con su marca (false si no hay).
  Future<List<DetLimpiezaEntity>> obtenerMarcacion(BigInt idPredio);

  /// Marca o desmarca un elemento (solo hoy). Devuelve `idDetLimpieza`.
  Future<BigInt> marcarElemento({
    required BigInt idPredio,
    required BigInt idElemento,
    required bool limpiado,
    String? obs,
  });

  Future<List<PredioEntity>> obtenerPredios({
    BigInt? idPredio,
    BigInt? codSucursal,
    int? estado,
  });
  Future<BigInt> registrarPredio(PredioEntity predio);
  Future<BigInt> eliminarPredio(BigInt idPredio);

  Future<List<ElementoEntity>> obtenerElementos({
    BigInt? idElemento,
    String? nombre,
    int? estado,
  });
  Future<BigInt> registrarElemento(ElementoEntity elemento);
  Future<BigInt> eliminarElemento(BigInt idElemento);

  Future<List<PredioElementoEntity>> obtenerPredioElementos({
    BigInt? idPredio,
    BigInt? idElemento,
    int? estado,
  });
  Future<BigInt> registrarPredioElemento(PredioElementoEntity predioElemento);
  Future<BigInt> eliminarPredioElemento(BigInt idPredioElemento);

  /// Un registro por predio activo, con esperados, cumplidos y su revisión.
  Future<List<RevisionMensualEntity>> resumenRevision({
    required int anio,
    required int mes,
    BigInt? codSucursal,
    BigInt? idPredio,
  });

  /// [estado] es 1 (aprobado) o 2 (observado). Devuelve `idRevision`.
  Future<BigInt> registrarRevision({
    BigInt? idRevision,
    required BigInt idPredio,
    required int anio,
    required int mes,
    required int estado,
    String? obs,
    BigInt? idBitTarea,
  });
  Future<BigInt> eliminarRevision(BigInt idRevision);

  /// Fechas `yyyy-MM-dd`.
  Future<List<LimpiezaEntity>> obtenerLimpiezas({
    BigInt? idPredio,
    BigInt? codSucursal,
    String? fechaDesde,
    String? fechaHasta,
  });
  Future<List<DetLimpiezaEntity>> obtenerDetalleLimpieza(BigInt idLimpieza);
}
