import 'dart:typed_data';
import 'package:bosque_flutter/domain/entities/aguinaldo_entity.dart';
import 'package:bosque_flutter/domain/entities/aguinaldo_detalle_entity.dart';
import 'package:bosque_flutter/data/models/aguinaldo_model.dart';

abstract class AguinaldoRepository {
  Future<List<AguinaldoEntity>> listarAguinaldo({
    required int pagina,
    required int tamanoPagina,
    int? codEmpresa,
    String? estado,
    int? gestion,
    String? tipo,
  });

  Future<List<Map<String, dynamic>>> listarGestiones();

  Future<List<Map<String, dynamic>>> listarTipos({int? gestion});

  Future<List<AguinaldoDetalleEntity>> listarAguinaldoDetalle({
    required int pagina,
    required int tamanoPagina,
    required int codAguinaldo,
    String? search,
  });

  Future<AguinaldoResponse> generarAguinaldo({
    required int gestion,
    required String tipo,
    required int audUsuarioI,
  });

  Future<AguinaldoResponse> ejecutarAguinaldo({
    required int gestion,
    required String tipo,
    bool soloValidar = false,
    int? audUsuarioI,
  });

  Future<AguinaldoResponse> abmDetalle({required Map<String, dynamic> datos});

  Future<Uint8List> descargarExcelAguinaldo({required int codAguinaldo});

  Future<Uint8List> descargarBoletaAguinaldo({
    required int codAguinaldo,
    int? codEmpleado,
  });

  Future<Uint8List> descargarPlanillaAguinaldo({required int codAguinaldo});

  Future<Uint8List> descargarPlanillaAguinaldoInterno({
    required int codAguinaldo,
  });

  Future<Uint8List> descargarPdfDescuentosAguinaldo({
    int? codAguinaldo,
    int? gestion,
  });

  /// Informe Estimado Pago Aguinaldo (igual al de planillas mensuales):
  /// p_list_Aguinaldo ACCION R1 (bancos) y R2 (completo), sólo NO EJECUTADO.
  /// [tipo] acepta código o descripción de v_tipos grupo 64; vacío = todos.
  Future<Uint8List> descargarPdfEstimadoPagoAguinaldo({
    required int gestion,
    String? tipo,
  });
}
