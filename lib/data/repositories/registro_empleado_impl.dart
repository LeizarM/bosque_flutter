import 'dart:typed_data';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/data/models/afiliacion_seguro_model.dart';
import 'package:bosque_flutter/data/models/banco_model.dart';
import 'package:bosque_flutter/data/models/cargo_sucursal_model.dart';
import 'package:bosque_flutter/data/models/educacion_model.dart';
import 'package:bosque_flutter/data/models/empleado_model.dart';
import 'package:bosque_flutter/data/models/licencia_conducir_model.dart';
import 'package:bosque_flutter/data/models/nro_cuenta_bancaria_model.dart';
import 'package:bosque_flutter/data/models/relacion_laboral_model.dart';
import 'package:bosque_flutter/data/models/seguro_model.dart';
import 'package:bosque_flutter/data/models/telefono_model.dart';
import 'package:bosque_flutter/data/models/tipo_educacion_model.dart';
import 'package:bosque_flutter/data/models/tipo_licencia_model.dart';
import 'package:bosque_flutter/data/models/tipo_motivo_fin_model.dart';
import 'package:bosque_flutter/data/models/tipo_relacion_laboral_model.dart';
import 'package:bosque_flutter/data/models/tipo_seguro_model.dart';
import 'package:bosque_flutter/domain/entities/afiliacion_seguro_entity.dart';
import 'package:bosque_flutter/domain/entities/banco_entity.dart';
import 'package:bosque_flutter/domain/entities/cargo_sucursal_entity.dart';
import 'package:bosque_flutter/domain/entities/educacion_entity.dart';
import 'package:bosque_flutter/domain/entities/empleado_cargo_entity.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/licencia_conducir_entity.dart';
import 'package:bosque_flutter/domain/entities/nro_cuenta_bancaria_entity.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/domain/entities/relacion_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/seguro_entity.dart';
import 'package:bosque_flutter/domain/entities/telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_educacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_licencia_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_motivo_fin_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_relacion_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_seguro_entity.dart';
import 'package:bosque_flutter/domain/repositories/registro_empleado_repository.dart';
import 'package:dio/dio.dart';

class RegistroEmpleadoImpl extends BaseApiRepository
    implements RegistroEmpleadoRepository {
  final Dio _dio = DioClient.getInstance();
  //OBTENDRA LA LISTA DE EMPLEADOS SEGUN FILTROS
  @override
  Future<List<EmpleadoEntity>> getLstEmpleados(
    String? search,
    int? esActivo,
    int pageNumber,
    int pageSize,
    int? codEmpresa,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerLstEmpleados,
        data: {
          'search': search,
          'esActivo': esActivo,
          'pageNumber': pageNumber,
          'pageSize': pageSize,
          'codEmpresa': codEmpresa,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => EmpleadoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } catch (e) {
      console('Error en getLstEmpleados: $e');
      return [];
    }
  }

  //REGISTRARA (I1) O ACTUALIZARA (U1) UN EMPLEADO
  // El backend devuelve el codEmpleado real en "data" (SCOPE_IDENTITY en
  // p_abm_Empleado). Antes había que esperar 500 ms y pedir "el último
  // empleado" (/ultimoCodEmpleado), con una lista de respaldo: todo eso sobra.
  // Si el SP rechaza (persona duplicada, haber < SMN...), sube su mensaje tal cual.
  @override
  Future<EmpleadoEntity> registrarEmpleado(EmpleadoEntity empleado) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.rrhhRegistroEmpleado,
      data: {
        'codEmpleado': empleado.codEmpleado,
        'codPersona': empleado.codPersona,
        'numCuenta': empleado.numCuenta,
        'codRelBeneficios': empleado.codRelBeneficios,
        'codRelPlanilla': empleado.codRelPlanilla,
        'haberBasico': empleado.haberBasico ?? 0,
      },
      errorMessage: 'No se pudo guardar el empleado.',
    );
    final codEmpleado = id.toInt() > 0 ? id.toInt() : empleado.codEmpleado;
    return empleado.copyWith(codEmpleado: codEmpleado);
  }

  //OBTENDRA UNA LISTA DE PERSONAS QUE NO SON EMPLEADOS
  @override
  Future<List<PersonaEntity>> getLstPersonas(String buscarPersona) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerLstPersonas,
        data: {'buscarPersona': buscarPersona},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => PersonaModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } catch (e) {
      console('Error en getLstPersonas: $e');
      return [];
    }
  }

  //OBTENDRA LOS DATOS DE UNA PERSONA SEGUN SU CODPERSONA
  @override
  Future<PersonaEntity> obtenerPersona(int codPersona) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerDatoPersona,
        data: {'codPersona': codPersona},
      );

      if (response.statusCode == 200 && response.data != null) {
        final personaModel = PersonaModel.fromJson(response.data);
        return personaModel.toEntity();
      } else {
        throw Exception('Error al obtener persona: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error al obtener persona: $e');
    }
  }

  //OBTENDRA LOS TELEFONOS DE UNA PERSONA SEGUN SU CODPERSONA
  @override
  Future<List<TelefonoEntity>> obtenerTelefono(int codPersona) async {
    try {
      final response = await _dio.post(
        AppConstants.perLstTelefono,
        data: {'codPersona': codPersona},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TelefonoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Teléfonos: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener Teléfonos: $e');
      return [];
    }
  }

  //OBTENDRA UNA LISTA DE EDUCACION SEGUN EL CODIGO DE EMPLEADO
  @override
  Future<List<EducacionEntity>> obtenerEducacion(int codEmpleado) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerEducacion,
        data: {'codEmpleado': codEmpleado},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => EducacionModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener educacion: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener la educacion: $e');
      return [];
    }
  }

  //REGISTRARA UNA NUEVA EDUCACION PARA UN EMPLEADO
  @override
  Future<EducacionEntity> registrarEducacion(EducacionEntity educacion) async {
    try {
      console('Enviando empleado: ${educacion.toJson()}');

      final response = await _dio.post(
        AppConstants.rrhhRegistroEducacion,
        data: educacion.toJson(),
      );

      console('Respuesta del servidor: ${response.data}');

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          response.data != null) {
        // El backend solo confirma éxito, no retorna el empleado completo
        // Por eso retornamos la misma entidad que enviamos
        if (response.data['ok'] == 'ok') {
          return educacion; // Retornar el empleado que ya tenemos
        } else {
          throw Exception('${response.data['msg'] ?? 'Error desconocido'}');
        }
      } else {
        throw Exception(
          'Error al registrar educacion: ${response.statusCode} - ${response.data}',
        );
      }
    } on DioException catch (e) {
      console('DioException: ${e.response?.data}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('Error inesperado: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  //ELIMINARA UNA EDUCACION SEGUN SU CODIGO
  @override
  Future<bool> eliminarEducacion(int codEducacion) async {
    try {
      final response = await _dio.delete(
        '${AppConstants.baseUrl}${AppConstants.rrhhEliminarEducacion}/$codEducacion',
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  //OBTENDRA LOS TIPOS DE EDUCACION
  @override
  Future<List<TipoEducacionEntity>> obtenerTipoEducacion() async {
    try {
      final response = await _dio.post(AppConstants.rrhhObtenerTipoEducacion);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TipoEducacionModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Tipo educacion: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el Tipo educacion: $e');
      return [];
    }
  }

  //OBTENER LISTA DE CARGOS POR SUCURSAL
  @override
  Future<List<CargoSucursalEntity>> obtenerCargoXsucursal(
    int codSucursal,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerCargoXSucursal,
        data: {'codSucursal': codSucursal},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => CargoSucursalModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Tipo educacion: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el Tipo educacion: $e');
      return [];
    }
  }

  // REGISTRAR RELACION LABORAL
  // La cronología (histórica / vigente, traslapes, relación activa única,
  // último cargo) la valida SIEMPRE p_abm_RelEmplEmpr. Se quitó validar /
  // esHistorico: iban en el body y el backend los esperaba en la URL, así que
  // nunca se aplicaban. Devuelve la relación con el codRelEmplEmpr real.
  @override
  Future<RelacionLaboralEntity> registrarRelacionLaboral(
    RelacionLaboralEntity relLab,
  ) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.rrhhRegistrarRelacionLaboral,
      data: {
        'codRelEmplEmpr': relLab.codRelEmplEmpr,
        'codEmpleado': relLab.codEmpleado,
        'esActivo': relLab.esActivo,
        'tipoRel': relLab.tipoRel,
        'nombreFileContrato': relLab.nombreFileContrato,
        'fechaIni': _soloFecha(relLab.fechaIni),
        'fechaFin': _soloFecha(relLab.fechaFin),
        'motivoFin': relLab.motivoFin,
      },
      errorMessage: 'No se pudo guardar la relación laboral.',
    );
    final cod = id.toInt() > 0 ? id.toInt() : relLab.codRelEmplEmpr;
    return relLab.copyWith(codRelEmplEmpr: cod);
  }

  /// Fecha sin hora (yyyy-MM-dd): el backend la toma como día de La Paz.
  static String? _soloFecha(DateTime? f) =>
      f == null
          ? null
          : '${f.year.toString().padLeft(4, '0')}-'
              '${f.month.toString().padLeft(2, '0')}-'
              '${f.day.toString().padLeft(2, '0')}';

  //OBTENER LISTA DE BANCOS
  @override
  Future<List<BancoEntity>> getBancos() async {
    try {
      final response = await _dio.post(AppConstants.bncGetBancos);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => BancoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener lista de bancos: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener los bancos: $e');
      return [];
    }
  }

  //OBTENER LISTA DE BANCOS PARA PLANILLA
  @override
  Future<List<BancoEntity>> getBancosPlanilla() async {
    try {
      final response = await _dio.post(AppConstants.bncGetBancosPlanilla);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => BancoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener lista de bancos de planilla: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener los bancos de planilla: $e');
      return [];
    }
  }
  //REGISTRAR NUEVO BANCO (PENDIENTE)

  //OBTENER NROCUENTABANCARIA X EMPLEADO
  @override
  Future<List<NroCuentaBancariaEntity>> getCuentaBancoXEmpleado(
    int codEmpleado,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhGetCuentaBancoXEmpleado,
        data: {'codEmpleado': codEmpleado},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => NroCuentaBancariaModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener nro de cuenta bancaria: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el nro de cuenta: $e');
      return [];
    }
  }

  //REGISTRAR NRO DE CUENTA BANCARIA
  @override
  Future<NroCuentaBancariaEntity> registrarCuentaBancaria(
    NroCuentaBancariaEntity cuenta,
  ) async {
    try {
      console('Enviando cuenta bancaria: ${cuenta.toJson()}');

      final response = await _dio.post(
        AppConstants.rrhhRegistrarCuentaBancaria,
        data: cuenta.toJson(),
      );

      console('Respuesta del servidor: ${response.data}');

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          response.data != null) {
        // El backend solo confirma éxito, no retorna el empleado completo
        // Por eso retornamos la misma entidad que enviamos
        if (response.data['ok'] == 'ok') {
          return cuenta; // Retornar el empleado que ya tenemos
        } else {
          throw Exception('${response.data['msg'] ?? 'Error desconocido'}');
        }
      } else {
        throw Exception(
          'Error al registrar empleado: ${response.statusCode} - ${response.data}',
        );
      }
    } on DioException catch (e) {
      console('DioException: ${e.response?.data}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('Error inesperado: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  //ELIMINAR CUENTA BANCARIA
  @override
  Future<bool> eliminarCuentaBancaria(int codCuenta) async {
    try {
      final response = await _dio.delete(
        '${AppConstants.baseUrl}${AppConstants.rrhhEliminarCuentaBancaria}/$codCuenta',
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  //OBTENDRA LOS TIPOS DE RELACION LABORAL
  @override
  Future<List<TipoRelacionLaboralEntity>> getTipoRelacionLaboral() async {
    try {
      final response = await _dio.post(AppConstants.rrhhTipoRealacionLaboral);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TipoRelacionLaboralModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Tipo educacion: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el Tipo educacion: $e');
      return [];
    }
  }

  //OBTENDRA LOS TIPOS DE MOTIVO FIN DE RELACION LABORAL
  @override
  Future<List<TipoMotivoFinEntity>> getTipoMotivoFin() async {
    try {
      final response = await _dio.post(AppConstants.rrhhTipoMotivoFin);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TipoMotivoFinModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Tipo motivo fin: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener Tipo motivo fin: $e');
      return [];
    }
  }

  //RPT nomina de empleados
  Future<Uint8List> rptNominaEmpleados() async {
    return DioClient.descargarReportePdf(
      endpoint: AppConstants.pdfRptNominaEmpleados,
    );
  }

  //RPT permisos y vacaciones (PDF)
  Future<Uint8List> rptPermVacTotalPdf() async {
    return DioClient.descargarReportePdf(
      endpoint: AppConstants.pdfRptPermVacTotal,
    );
  }

  //RPT permisos y vacaciones (Excel)
  Future<Uint8List> rptPermVacTotalExcel() async {
    return DioClient.descargarReportePdf(
      endpoint: AppConstants.excelRptPermVacTotal,
    );
  }

  //REGISTRA (existe = 0) O ACTUALIZA (existe = 1) UN CARGO DEL EMPLEADO
  // Fecha ocupada y cronología las valida p_abm_EmpleadoCargo; su mensaje sube
  // tal cual (antes se adivinaba el éxito buscando "exitosa" en el texto).
  @override
  Future<EmpleadoCargoEntity> registroEmpleadoCargo(
    EmpleadoCargoEntity empleadoCargo,
  ) async {
    await postAndReturnId(
      endpoint: AppConstants.rrhhRegistrarEmpleadoCargo,
      data: {
        'codEmpleado': empleadoCargo.codEmpleado,
        'codCargoSucursal': empleadoCargo.codCargoSucursal,
        'codCargoSucPlanilla': empleadoCargo.codCargoSucPlanilla,
        'fechaInicio': _soloFecha(empleadoCargo.fechaInicio),
        'existe': empleadoCargo.existe ?? 0,
        'fechaInicioOriginal': _soloFecha(empleadoCargo.fechaInicioOriginal),
      },
      errorMessage: 'No se pudo guardar el cargo del empleado.',
    );
    return empleadoCargo;
  }

  //ELIMINAR RELACION LABORAL
  // Antes devolvía false ante cualquier error y la pantalla seguía como si
  // nada. Ahora sube el mensaje del SP.
  @override
  Future<void> eliminarRelacionLaboral(int codRelEmplEmpr) async {
    try {
      await dio.delete(
        '${AppConstants.rrhhEliminarRelacionLaboral}/$codRelEmplEmpr',
      );
    } on DioException catch (e) {
      throw Exception(
        _mensajeBackend(e, 'No se pudo eliminar la relación laboral.'),
      );
    }
  }

  /// El "message" del ApiResponse (400 del SP / 403) o un texto genérico.
  static String _mensajeBackend(DioException e, String porDefecto) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return DioClient.handleDioError(e, porDefecto);
  }

  //obtener detalle empleado
  @override
  Future<EmpleadoEntity> obtenerDetalleEmpleado(int codEmpleado) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhDetalleEmpleado,
        data: {'codEmpleado': codEmpleado},
      );

      if (response.statusCode == 200 && response.data != null) {
        final empleadoModel = EmpleadoModel.fromJson(response.data);
        return empleadoModel.toEntity();
      } else {
        throw Exception(
          'Error al obtener detalle empleado: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error al obtener detalle del empleado: $e');
    }
  }

  //obtener  cargo actual del empleado
  @override
  Future<EmpleadoEntity> obtenerCargoActual(int codEmpleado) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerCargoActual,
        data: {'codEmpleado': codEmpleado},
      );

      if (response.statusCode == 200 && response.data != null) {
        final empleadoModel = EmpleadoModel.fromJson(response.data);
        return empleadoModel.toEntity();
      } else {
        throw Exception(
          'Error al obtener cargo actual del empleado: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error al obtener cargo del empleado: $e');
    }
  }

  //obtener historial de cargos del empleado
  @override
  Future<List<EmpleadoEntity>> obtenerHistorialCargosEmpleado(
    int codEmpleado,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerHistorialCargosEmpleado,
        data: {'codEmpleado': codEmpleado},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => EmpleadoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener cargos del empleado: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el historial de cargos del empleado: $e');
      return [];
    }
  }

  //obtener historial de relaciones laborales del empleado
  @override
  Future<List<RelacionLaboralEntity>> obtenerHistorialRelLabEmpleado(
    int codEmpleado,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.rrhhObtenerHistorialRelacionLaboral,
        data: {'codEmpleado': codEmpleado},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => RelacionLaboralModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console(
        'Error al obtener relaciones laborales del empleado: ${e.message}',
      );
      return [];
    } catch (e) {
      console(
        'Error al obtener el historial de relaciones laborales del empleado: $e',
      );
      return [];
    }
  }

  //eliminar empleado cargo
  @override
  Future<void> eliminarEmpleadoCargo(
    int codEmpleado,
    int codCargoSucursal,
    DateTime fechaIni,
    int codCargoSucPlanilla,
  ) async {
    final fecha = _soloFecha(fechaIni);
    try {
      await dio.delete(
        '${AppConstants.rrhhEliminarEmpleadoCargo}/$codEmpleado/$codCargoSucursal/$fecha/$codCargoSucPlanilla',
      );
    } on DioException catch (e) {
      throw Exception(
        _mensajeBackend(e, 'No se pudo eliminar el cargo del empleado.'),
      );
    }
  }

  // OBTENER ÚLTIMA RELACIÓN LABORAL REGISTRADA
  @override
  Future<RelacionLaboralEntity> obtenerUltimaRelacionLaboral(
    int codEmpleado,
  ) async {
    try {
      console(
        '🔍 Obteniendo última relación laboral para codEmpleado: $codEmpleado',
      );

      final response = await _dio.post(
        AppConstants.rrhhObtenerUltimaRelacionLaboral,
        data: {'codEmpleado': codEmpleado},
      );

      console('📥 Respuesta: ${response.data}');

      if (response.statusCode == 200 && response.data != null) {
        final relModel = RelacionLaboralModel.fromJson(response.data);
        final relEntity = relModel.toEntity();

        if (relEntity.codRelEmplEmpr > 0) {
          console(
            '✅ Relación obtenida: codRelEmplEmpr=${relEntity.codRelEmplEmpr}',
          );
          return relEntity;
        } else {
          throw Exception('No se encontró relación laboral registrada');
        }
      } else {
        throw Exception(
          'Error al obtener relación laboral: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      console('❌ DioException: ${e.message}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('❌ Error: $e');
      throw Exception('Error al obtener relación laboral: $e');
    }
  }

  // OBTENER LICENCIAS DE CONDUCIR SEGUN CODPERSONA (LicenciaConducirEntity)
  @override
  Future<List<LicenciaConducirEntity>> obtenerLicenciasConducir(
    int codPersona,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.licenciasConducir,
        data: {'codPersona': codPersona},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => LicenciaConducirModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener licencias de conducir: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener las licencias de conducir: $e');
      return [];
    }
  }

  // REGISTRAR LICENCIA DE CONDUCIR
  // Las reglas las valida p_abm_Licencia. Antes se esperaba {ok: 'ok'} y todo
  // error se envolvía en "Error de conexión: ..."; ahora sube el @errormsg.
  @override
  Future<int> registrarLicenciaConducir(LicenciaConducirEntity licencia) async {
    final json = LicenciaConducirModel.fromEntity(licencia).toJson();
    final id = await postAndReturnId(
      endpoint: AppConstants.registrarLicencia,
      data: {
        'codLicencia': json['codLicencia'],
        'codPersona': json['codPersona'],
        'categoria': json['categoria'],
        'fechaCaducidad': json['fechaCaducidad'], // yyyy-MM-dd
      },
      errorMessage: 'No se pudo guardar la licencia de conducir.',
    );
    return id.toInt();
  }

  // ELIMINAR LICENCIA DE CONDUCIR PASANDO EL CODIGO EN EL DATA
  // Antes devolvía false ante cualquier error (y el backend respondía 201, así
  // que tampoco el éxito daba true). Ahora sube el mensaje del SP.
  @override
  Future<void> eliminarLicenciaConducir(int codLicencia) async {
    await postAndReturnId(
      endpoint: AppConstants.eliminarLicencia,
      data: {'codLicencia': codLicencia},
      errorMessage: 'No se pudo eliminar la licencia de conducir.',
    );
  }

  //OBTENER TIPO DE LICENCIA DE CONDUCIR
  @override
  Future<List<TipoLicenciaEntity>> obtenerTipoLicenciaConducir() async {
    try {
      final response = await _dio.post(AppConstants.tiposLicencia);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TipoLicenciaModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener tipo de licencia de conducir: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el tipo de licencia de conducir: $e');
      return [];
    }
  }

  // ELIMINAR FOTO DE PERFIL O DOCUMENTOS
  @override
  Future<bool> eliminarFoto(
    int codEmpleado,
    String tipoDocumento,
    String nombreArchivo,
  ) async {
    try {
      console('========== ELIMINAR FOTO ==========');
      console('📤 codEmpleado: $codEmpleado');
      console('📤 tipoDocumento: $tipoDocumento');
      console('📤 nombreArchivo: $nombreArchivo');

      final response = await _dio.delete(
        '${AppConstants.baseUrl}${AppConstants.eliminarFoto}',
        queryParameters: {
          'codEmpleado': codEmpleado,
          'tipoDocumento': tipoDocumento,
          'nombreArchivo': nombreArchivo,
        },
      );

      console('📥 Respuesta: ${response.data}');

      if (response.statusCode == 200) {
        console('✅ Foto eliminada correctamente');
        return true;
      } else if (response.statusCode == 404) {
        console('⚠️ Archivo no encontrado (404)');
        return false;
      } else {
        console('❌ Error: ${response.statusCode} - ${response.data?['msg']}');
        return false;
      }
    } on DioException catch (e) {
      console('❌ DioException: ${e.message}');
      console('   Response: ${e.response?.data}');
      return false;
    } catch (e) {
      console('❌ Error inesperado: $e');
      return false;
    }
  }

  //OBTENDRA LISTA DE CARGOS X EMPRESA
  @override
  Future<List<EmpleadoEntity>> getCargosXEmpresa(
    String? search,
    int? codEmpresa,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.cargoXempresa,
        data: {'search': search, 'codEmpresa': codEmpresa},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => EmpleadoModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } catch (e) {
      console('Error en cargo por empresa: $e');
      return [];
    }
  }

  //OBTENER LISTA DE SEGUROS
  @override
  Future<List<SeguroEntity>> obtenerSeguros() async {
    try {
      final response = await _dio.post(AppConstants.obtenerSeguro);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => SeguroModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error Dio al obtener lista de seguros: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener los seguros: $e');
      return [];
    }
  }

  //OBTENER AFILIACION SEGURO DE UN EMPLEADO
  @override
  Future<AfiliacionSeguroEntity?> obtenerAfiliacionSeguro(
    int codEmpleado,
  ) async {
    try {
      final response = await _dio.post(
        AppConstants.obtenerAfiliacionSeguro,
        data: {'codEmpleado': codEmpleado},
      );

      if (response.statusCode == 200 && response.data != null) {
        final empleadoModel = AfiliacionSeguroModel.fromJson(response.data);
        return empleadoModel.toEntity();
      }
      return null;
    } on DioException catch (e) {
      console('Error Dio al obtener afiliacion de seguro: ${e.message}');
      return null;
    } catch (e) {
      console('Error al obtener afiliacion de seguro: $e');
      return null;
    }
  }

  //REGISTRARA UNA NUEVA AFILIACION DE SEGURO PARA UN EMPLEADO
  @override
  Future<AfiliacionSeguroEntity> registrarAfiliacionSeguro(
    AfiliacionSeguroEntity afiliacion,
  ) async {
    final model = AfiliacionSeguroModel.fromEntity(afiliacion);
    try {
      console('Enviando afiliacion: $afiliacion');

      final response = await _dio.post(
        AppConstants.registrarAfiliacionSeguro,
        data: model.toJson(),
      );

      console('Respuesta del servidor: ${response.data}');

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          response.data != null) {
        if (response.data['ok'] == 'ok') {
          return afiliacion; // Retornar la licencia que ya tenemos
        } else {
          throw Exception('${response.data['msg'] ?? 'Error desconocido'}');
        }
      } else {
        throw Exception(
          'Error al registrar afiliacion al seguro: ${response.statusCode} - ${response.data}',
        );
      }
    } on DioException catch (e) {
      console('DioException: ${e.response?.data}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('Error inesperado: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  //ELIMINAR AFILIACION DE SEGURO
  @override
  Future<bool> eliminarAfiliacionSeguro(int codAfiliacion) async {
    try {
      final response = await _dio.post(
        AppConstants.eliminarAfiliacionSeguro,
        data: {'codAfiliacion': codAfiliacion},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  //REGISTRARA UNA NUEVA ASEGURADORA
  @override
  Future<SeguroEntity> registrarAseguradora(SeguroEntity seguro) async {
    final model = SeguroModel.fromEntity(seguro);
    try {
      console('Enviando seguro: $seguro');

      final response = await _dio.post(
        AppConstants.registrarAseguradora,
        data: model.toJson(),
      );

      console('Respuesta del servidor: ${response.data}');

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          response.data != null) {
        if (response.data['ok'] == 'ok') {
          return seguro; // Retornar la licencia que ya tenemos
        } else {
          throw Exception('${response.data['msg'] ?? 'Error desconocido'}');
        }
      } else {
        throw Exception(
          'Error al registrar aseguradora: ${response.statusCode} - ${response.data}',
        );
      }
    } on DioException catch (e) {
      console('DioException: ${e.response?.data}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('Error inesperado: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  //ELIMINAR AFILIACION DE SEGURO
  @override
  Future<bool> eliminarAseguradora(int codSeguro) async {
    try {
      final response = await _dio.post(
        AppConstants.eliminarAseguradora,
        data: {'codSeguro': codSeguro},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  //OBTENDRA LOS TIPOS DE SEGURO
  @override
  Future<List<TipoSeguroEntity>> obtenerTipoSeguro() async {
    try {
      final response = await _dio.post(AppConstants.obtenerTipoSeguro);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data ?? [];
        final items =
            (data as List<dynamic>)
                .map((json) => TipoSeguroModel.fromJson(json))
                .toList();
        return items.map((model) => model.toEntity()).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      console('Error al obtener Tipo educacion: ${e.message}');
      return [];
    } catch (e) {
      console('Error al obtener el Tipo educacion: $e');
      return [];
    }
  }

  //OBTENER HABER BASICO DEL EMPLEADO
  @override
  Future<EmpleadoEntity> obtenerHaberBasico(int codEmpleado) async {
    try {
      final response = await _dio.post(
        AppConstants.obtenerHaberBasico,
        data: {'codEmpleado': codEmpleado},
      );

      if (response.statusCode == 200 && response.data != null) {
        final empleadoModel = EmpleadoModel.fromJson(response.data);
        return empleadoModel.toEntity();
      } else {
        throw Exception(
          'Error al obtener haber basico: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error al obtener haber basico empleado: $e');
    }
  }
}
