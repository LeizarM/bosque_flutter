// Repositorio falso del módulo de limpieza: datos en memoria y un registro de
// lo que las pantallas le pidieron, sin backend ni login.
import 'package:bosque_flutter/domain/entities/det_limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/limpieza_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_elemento_entity.dart';
import 'package:bosque_flutter/domain/entities/predio_entity.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';
import 'package:bosque_flutter/domain/repositories/limpieza_repository.dart';

class LimpiezaFalsa implements LimpiezaRepository {
  /// Si no es null, `marcarElemento` lanza este texto (un 400 del servidor).
  String? rechazo;

  final marcas =
      <({BigInt idPredio, BigInt idElemento, bool limpiado, String? obs})>[];

  /// Último (anio, mes) pedido a `resumenRevision`.
  ({int anio, int mes})? ultimoResumen;

  final revisiones =
      <
        ({
          BigInt idPredio,
          int estado,
          String? obs,
          BigInt? idRevision,
          BigInt? idBitTarea,
        })
      >[];
  final revisionesEliminadas = <BigInt>[];
  final prediosGuardados = <PredioEntity>[];

  final _marcado = <BigInt>{};

  static final predioCentral = PredioEntity(
    idPredio: BigInt.one,
    codSucursal: BigInt.from(3),
    nombre: 'Predio Central',
    nombreSucursal: 'Sucursal La Paz',
  );
  static final predioNorte = PredioEntity(
    idPredio: BigInt.two,
    codSucursal: BigInt.from(3),
    nombre: 'Predio Norte',
    nombreSucursal: 'Sucursal La Paz',
  );

  static const _nombres = ['Gradas', 'Oficinas', 'Baños'];

  @override
  Future<List<PredioEntity>> misPredios() async => [predioCentral, predioNorte];

  @override
  Future<List<DetLimpiezaEntity>> obtenerMarcacion(BigInt idPredio) async => [
    for (var i = 0; i < _nombres.length; i++)
      DetLimpiezaEntity(
        idElemento: BigInt.from(idPredio.toInt() * 10 + i),
        nombreElemento: _nombres[i],
        limpiado: _marcado.contains(BigInt.from(idPredio.toInt() * 10 + i)),
        fechaMarcado:
            _marcado.contains(BigInt.from(idPredio.toInt() * 10 + i))
                ? '2026-11-23 08:15:00'
                : null,
      ),
  ];

  @override
  Future<BigInt> marcarElemento({
    required BigInt idPredio,
    required BigInt idElemento,
    required bool limpiado,
    String? obs,
  }) async {
    if (rechazo != null) throw Exception(rechazo);
    marcas.add((
      idPredio: idPredio,
      idElemento: idElemento,
      limpiado: limpiado,
      obs: obs,
    ));
    limpiado ? _marcado.add(idElemento) : _marcado.remove(idElemento);
    return BigInt.from(100);
  }

  @override
  Future<List<PredioEntity>> obtenerPredios({
    BigInt? idPredio,
    BigInt? codSucursal,
    int? estado,
  }) async => [predioCentral, predioNorte];

  @override
  Future<BigInt> registrarPredio(PredioEntity predio) async {
    prediosGuardados.add(predio);
    return BigInt.from(7);
  }

  @override
  Future<BigInt> eliminarPredio(BigInt idPredio) async => BigInt.one;

  @override
  Future<List<ElementoEntity>> obtenerElementos({
    BigInt? idElemento,
    String? nombre,
    int? estado,
  }) async => [
    for (var i = 0; i < _nombres.length; i++)
      ElementoEntity(idElemento: BigInt.from(i + 1), nombre: _nombres[i]),
  ];

  @override
  Future<BigInt> registrarElemento(ElementoEntity elemento) async => BigInt.one;

  @override
  Future<BigInt> eliminarElemento(BigInt idElemento) async => BigInt.one;

  @override
  Future<List<PredioElementoEntity>> obtenerPredioElementos({
    BigInt? idPredio,
    BigInt? idElemento,
    int? estado,
  }) async => [
    PredioElementoEntity(
      idPredioElemento: BigInt.one,
      idPredio: idPredio ?? BigInt.one,
      idElemento: BigInt.one,
      fechaInicio: '2026-01-01',
      nombrePredio: 'Predio Central',
      nombreElemento: 'Gradas',
    ),
  ];

  @override
  Future<BigInt> registrarPredioElemento(PredioElementoEntity e) async =>
      BigInt.one;

  @override
  Future<BigInt> eliminarPredioElemento(BigInt idPredioElemento) async =>
      BigInt.one;

  @override
  Future<List<RevisionMensualEntity>> resumenRevision({
    required int anio,
    required int mes,
    BigInt? codSucursal,
    BigInt? idPredio,
  }) async {
    ultimoResumen = (anio: anio, mes: mes);
    return [
      RevisionMensualEntity(
        idPredio: BigInt.one,
        anio: anio,
        mes: mes,
        esperados: 26,
        cumplidos: 20,
        nombrePredio: 'Predio Central',
        nombreSucursal: 'Sucursal La Paz',
      ),
      RevisionMensualEntity(
        idRevision: BigInt.from(5),
        idPredio: BigInt.two,
        anio: anio,
        mes: mes,
        esperados: 26,
        cumplidos: 26,
        estado: RevisionMensualEntity.aprobado,
        nombrePredio: 'Predio Norte',
        nombreSucursal: 'Sucursal La Paz',
      ),
      RevisionMensualEntity(
        idRevision: BigInt.from(6),
        idPredio: BigInt.from(3),
        anio: anio,
        mes: mes,
        esperados: 20,
        cumplidos: 8,
        estado: RevisionMensualEntity.observado,
        obs: 'Faltaron los baños toda la semana',
        nombrePredio: 'Predio Sur',
        nombreSucursal: 'Sucursal El Alto',
      ),
    ];
  }

  @override
  Future<BigInt> registrarRevision({
    BigInt? idRevision,
    required BigInt idPredio,
    required int anio,
    required int mes,
    required int estado,
    String? obs,
    BigInt? idBitTarea,
  }) async {
    revisiones.add((
      idPredio: idPredio,
      estado: estado,
      obs: obs,
      idRevision: idRevision,
      idBitTarea: idBitTarea,
    ));
    return BigInt.from(9);
  }

  @override
  Future<BigInt> eliminarRevision(BigInt idRevision) async {
    revisionesEliminadas.add(idRevision);
    return idRevision;
  }

  @override
  Future<List<LimpiezaEntity>> obtenerLimpiezas({
    BigInt? idPredio,
    BigInt? codSucursal,
    String? fechaDesde,
    String? fechaHasta,
  }) async => [
    LimpiezaEntity(
      idLimpieza: BigInt.from(40),
      idPredio: idPredio ?? BigInt.one,
      fecha: '2026-10-05',
      elementosLimpiados: 3,
      obs: 'Todo en orden',
    ),
  ];

  @override
  Future<List<DetLimpiezaEntity>> obtenerDetalleLimpieza(
    BigInt idLimpieza,
  ) async => [
    DetLimpiezaEntity(
      idElemento: BigInt.one,
      nombreElemento: 'Gradas',
      limpiado: true,
      fechaMarcado: '2026-10-05 07:40:00',
    ),
    DetLimpiezaEntity(idElemento: BigInt.two, nombreElemento: 'Oficinas'),
  ];
}
