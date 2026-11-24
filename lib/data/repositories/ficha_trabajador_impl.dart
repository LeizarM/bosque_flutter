import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/network/base_api_repository.dart';
import 'package:bosque_flutter/core/network/dio_client.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/data/models/ciExpedido_model.dart';
import 'package:bosque_flutter/data/models/ciudad_model.dart';
import 'package:bosque_flutter/data/models/cumple_hoy_model.dart';
import 'package:bosque_flutter/domain/entities/cumple_hoy_entity.dart';
import 'package:bosque_flutter/data/models/dependiente_model.dart';
import 'package:bosque_flutter/data/models/email_model.dart';
import 'package:bosque_flutter/data/models/empleado_model.dart';
import 'package:bosque_flutter/data/models/estado_civil_model.dart';
import 'package:bosque_flutter/data/models/experiencia_laboral_model.dart';
import 'package:bosque_flutter/data/models/ficha_completitud_model.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/data/models/formacion_model.dart';
import 'package:bosque_flutter/data/models/garante_referencia_model.dart';
import 'package:bosque_flutter/data/models/pais_model.dart';
import 'package:bosque_flutter/data/models/parentesco_model.dart';
import 'package:bosque_flutter/data/models/relacion_laboral_model.dart';
import 'package:bosque_flutter/data/models/sexo_model.dart';
import 'package:bosque_flutter/data/models/telefono_model.dart';
import 'package:bosque_flutter/data/models/tipo_activo_model.dart';
import 'package:bosque_flutter/data/models/tipo_duracion_formacion_model.dart';
import 'package:bosque_flutter/data/models/tipo_formacion_model.dart';
import 'package:bosque_flutter/data/models/tipo_garante_referencia_model.dart';
import 'package:bosque_flutter/data/models/tipo_telefono_model.dart';
import 'package:bosque_flutter/data/models/zona_model.dart';
import 'package:bosque_flutter/domain/entities/Ciudad_entity.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/domain/entities/ciExpedido_entity.dart';
import 'package:bosque_flutter/domain/entities/dependiente_entity.dart';
import 'package:bosque_flutter/domain/entities/email_entity.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/estado_civil_entity.dart';
import 'package:bosque_flutter/domain/entities/experiencia_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/garante_referencia.dart';
import 'package:bosque_flutter/domain/entities/pais_entity.dart';
import 'package:bosque_flutter/domain/entities/parentesco_entity.dart';
import 'package:bosque_flutter/domain/entities/relacion_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/sexo_entity.dart';
import 'package:bosque_flutter/domain/entities/telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_activo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_duracion_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_garante_referencia_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/zona_entity.dart';
import 'package:bosque_flutter/domain/repositories/ficha_trabajador_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:printing/printing.dart';

class FichaTrabajadorImpl extends BaseApiRepository
    implements FichaTrabajadorRepository {
  /// Los campos de persona que espera el backend (`p_abm_Persona`). Solo lo
  /// mínimo: sin los objetos anidados de zona/país/ciudad ni el usuario de
  /// auditoría, que el backend toma del token.
  static Map<String, dynamic> personaJson(PersonaEntity p) => {
    'codPersona': p.codPersona,
    'codZona': p.codZona,
    'nombres': p.nombres,
    'apPaterno': p.apPaterno,
    'apMaterno': p.apMaterno,
    'ciExpedido': p.ciExpedido,
    'ciFechaVencimiento': p.ciFechaVencimiento?.toIso8601String(),
    'ciNumero': p.ciNumero,
    'direccion': p.direccion,
    'estadoCivil': p.estadoCivil,
    'fechaNacimiento': p.fechaNacimiento?.toIso8601String(),
    'lugarNacimiento': p.lugarNacimiento,
    'nacionalidad': p.nacionalidad,
    'sexo': p.sexo,
    'lat': p.lat,
    'lng': p.lng,
  };

  // ===== Lecturas ============================================================
  // Antes había ~29 bloques idénticos de _dio.post + try/catch. Ahora las
  // listas pasan por [_lista] o [_catalogo] y los objetos por [_objeto], sobre
  // postAndReturnList / postAndReturnObject de BaseApiRepository.

  /// Datos de una sección de la ficha (dependientes, teléfonos, correos,
  /// formación, experiencia, garantes, relación laboral, empleados).
  /// 204 → []; cualquier fallo real (red, sesión, 400/500) SE PROPAGA, para
  /// que la pantalla muestre su estado de error con "Reintentar" y no un
  /// falso "sin registros".
  Future<List<T>> _lista<T>(
    String endpoint,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, dynamic> data = const {},
  }) =>
      postAndReturnList<T>(endpoint: endpoint, data: data, fromJson: fromJson);

  /// Catálogos y listas de apoyo (combos, cumpleaños, personas): si fallan se
  /// registra y se devuelve [] para no romper el formulario que los usa.
  Future<List<T>> _catalogo<T>(
    String endpoint,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, dynamic> data = const {},
  }) async {
    try {
      return await _lista<T>(endpoint, fromJson, data: data);
    } catch (e) {
      console('Error al obtener $endpoint: $e');
      return [];
    }
  }

  /// POST de una operación cuyo resultado útil es el mensaje del SP
  /// (@errormsg con error = 0). Se mantiene aquí para no alterar BaseApiRepository.
  Future<String> _postAndReturnMessage({
    required String endpoint,
    required Map<String, dynamic> data,
    String errorMessage = 'Error en la operación',
  }) async {
    try {
      final response = await dio.post(endpoint, data: data);
      final status = response.statusCode ?? 0;
      if (status == 200 || status == 201 || status == 204) {
        final body = response.data;
        return body is Map ? '${body['message'] ?? ''}' : '';
      }
      throw Exception(errorMessage);
    } on DioException catch (e) {
      if (e.response?.statusCode == 400 && e.response?.data is Map) {
        throw Exception(e.response!.data['message'] ?? errorMessage);
      }
      throw Exception(DioClient.handleDioError(e, errorMessage));
    }
  }

  /// POST que devuelve el objeto ubicado en la raíz del JSON (en lugar de
  /// `{ data: ... }`). Se mantiene aquí para no alterar BaseApiRepository.
  Future<T?> _postAndReturnObjectEnRaiz<T>({
    required String endpoint,
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) fromJson,
    String errorMessage = 'Error al obtener el registro',
  }) async {
    try {
      final response = await dio.post(endpoint, data: data);
      final status = response.statusCode ?? 0;
      if (status == 204 || response.data == null) return null;
      if (status == 200 || status == 201) {
        final raiz = response.data;
        return raiz is Map ? fromJson(Map<String, dynamic>.from(raiz)) : null;
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 400 && e.response?.data is Map) {
        throw Exception(e.response!.data['message'] ?? errorMessage);
      }
      throw Exception(DioClient.handleDioError(e, errorMessage));
    }
  }

  /// Objeto ubicado en la raíz del JSON. Si no hay contenido lanza [errorMessage].
  Future<T> _objeto<T>(
    String endpoint,
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>) fromJson,
    String errorMessage,
  ) async {
    final obj = await _postAndReturnObjectEnRaiz<T>(
      endpoint: endpoint,
      data: data,
      fromJson: fromJson,
      errorMessage: errorMessage,
    );
    if (obj == null) throw Exception(errorMessage);
    return obj;
  }

  static PersonaEntity _persona(Map<String, dynamic> j) =>
      PersonaModel.fromJson(j).toEntity();
  static EmpleadoEntity _empleado(Map<String, dynamic> j) =>
      EmpleadoModel.fromJson(j).toEntity();

  @override
  Future<List<EmpleadoEntity>> obtenerListaEmpleadoyDependientes(
    int codEmpleado,
  ) => _lista(
    AppConstants.empListarEmpleadosDependientes,
    _empleado,
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<DependienteEntity>> getDependientes(int codEmpleado) => _lista(
    AppConstants.empLstDependientes,
    (j) => DependienteModel.fromJson(j).toEntity(),
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<CiExpedidoEntity>> obtenerCiExp() => _catalogo(
    AppConstants.perLstCiExpedido,
    (j) => CiExpedidoModel.fromJson(j).toEntity(),
  );

  Future<List<TipoActivoEntity>> obtenerTipoActivo() => _catalogo(
    AppConstants.depLstActivo,
    (j) => TipoActivoModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<EstadoCivilEntity>> obtenerEstadoCivil() => _catalogo(
    AppConstants.perLstEstadoCivil,
    (j) => EstadoCivilModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<PaisEntity>> obtenerPais() => _catalogo(
    AppConstants.perLstPais,
    (j) => PaisModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<ZonaEntity>> obtenerZona(int codCiudad) => _catalogo(
    AppConstants.perLstZona,
    (j) => ZonaModel.fromJson(j).toEntity(),
    data: {'codCiudad': codCiudad},
  );

  @override
  Future<List<SexoEntity>> obtenerGenero() => _catalogo(
    AppConstants.perLstGenero,
    (j) => SexoModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<TelefonoEntity>> obtenerTelefono(int codPersona) => _lista(
    AppConstants.perLstTelefono,
    (j) => TelefonoModel.fromJson(j).toEntity(),
    data: {'codPersona': codPersona},
  );

  @override
  Future<PersonaEntity> obtenerPersona(int codPersona) => _objeto(
    AppConstants.perObtenerPersona,
    {'codPersona': codPersona},
    _persona,
    'No se pudo obtener la persona.',
  );

  @override
  Future<List<CiudadEntity>> obtenerCiudad(int codPais) => _catalogo(
    AppConstants.perLstCiudad,
    (j) => CiudadModel.fromJson(j).toEntity(),
    data: {'codPais': codPais},
  );

  @override
  Future<List<ParentescoEntity>> obtenerParentesco() => _catalogo(
    AppConstants.depLstParentesco,
    (j) => ParentescoModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<TipoTelefonoEntity>> obtenerTipoTelefono() => _catalogo(
    AppConstants.perObtenerTipoTelefono,
    (j) => TipoTelefonoModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<EmpleadoEntity>> obtenerDatosEmp(int codEmpleado) => _catalogo(
    AppConstants.empObtenerDatosEmpleado,
    _empleado,
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<EmpleadoEntity>> obtenerCumples() =>
      _catalogo(AppConstants.empObtenerCumpleanios, _empleado);

  @override
  Future<List<CumpleHoyEntity>> obtenerCumplesHoy() => _catalogo(
    AppConstants.empObtenerCumpleaniosHoy,
    CumpleHoyModel.fromJson,
  );

  @override
  Future<String> confirmarFichaAlDia(String tipo) => _postAndReturnMessage(
    endpoint: AppConstants.fichaConfirmarAlDia,
    data: {'tipo': tipo},
    errorMessage: 'No se pudo registrar la confirmación.',
  );

  /// GET: el único endpoint de lectura de la ficha que no es POST (así lo
  /// define el backend). 204 → [].
  @override
  Future<List<FichaResumenRrhhEntity>> obtenerResumenRrhh() async {
    try {
      final response = await dio.get(AppConstants.fichaRrhhResumen);
      final body = response.data;
      if (response.statusCode == 204 || body == null) return const [];
      final raw = body is Map ? body['data'] : body;
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map(
            (j) => FichaCompletitudModel.resumenRrhhFromJson(
              Map<String, dynamic>.from(j),
            ),
          )
          .toList();
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        throw Exception(data['message']);
      }
      throw Exception(
        DioClient.handleDioError(
          e,
          'No se pudo obtener el seguimiento de fichas.',
        ),
      );
    }
  }

  @override
  Future<String> revisarFichaRrhh({
    required int codEmpleado,
    required bool aprobar,
    String? observacion,
  }) => _postAndReturnMessage(
    endpoint: AppConstants.fichaRrhhRevisar,
    data: {
      'codEmpleado': codEmpleado,
      'accion': aprobar ? 'R1' : 'O1',
      if (!aprobar) 'observacion': observacion ?? '',
    },
    errorMessage: 'No se pudo registrar la revisión de la ficha.',
  );

  @override
  Future<List<CiudadEntity>> obtenerCiudadFicha(int codPais) => _catalogo(
    AppConstants.perLstCiudadFicha,
    (j) => CiudadModel.fromJson(j).toEntity(),
    data: {'codPais': codPais},
  );

  @override
  Future<List<EmailEntity>> obtenerEmail(int codPersona) => _lista(
    AppConstants.perObtenerEmmail,
    (j) => EmailModel.fromJson(j).toEntity(),
    data: {'codPersona': codPersona},
  );

  @override
  Future<List<ExperienciaLaboralEntity>> obtenerExperienciaLaboral(
    int codEmpleado,
  ) => _lista(
    AppConstants.perObtenerExperienciaLaboral,
    (j) => ExperienciaLaboralModel.fromJson(j).toEntity(),
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<FormacionEntity>> obtenerFormacion(int codEmpleado) => _lista(
    AppConstants.perObtenerFormacion,
    (j) => FormacionModel.fromJson(j).toEntity(),
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<GaranteReferenciaEntity>> obtenerGaranteReferencia(
    int codEmpleado,
  ) => _lista(
    AppConstants.empObtenerGaranteReferencia,
    (j) => GaranteReferenciaModel.fromJson(j).toEntity(),
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<GaranteReferenciaEntity>> obtenerListaGarRef() {
    // TODO: implement obtenerListaGarRef
    throw UnimplementedError();
  }

  @override
  Future<List<PersonaEntity>> obtenerListaPersonas() =>
      _catalogo(AppConstants.perObtenerLstPersonas, _persona);

  /// Mismo endpoint que [obtenerListaPersonas]; se conserva por la interfaz.
  @override
  Future<List<PersonaEntity>> getListaPersonas() => obtenerListaPersonas();

  @override
  Future<List<RelacionLaboralEntity>> obtenerRelEmp(int codEmpleado) => _lista(
    AppConstants.perObtenerRelacionLaboral,
    (j) => RelacionLaboralModel.fromJson(j).toEntity(),
    data: {'codEmpleado': codEmpleado},
  );

  @override
  Future<List<TipoDuracionFormacionEntity>> obtenerTipoDuracionFor() =>
      _catalogo(
        AppConstants.perObtenerTipoDuracionFormacion,
        (j) => TipoDuracionFormacionModel.fromJson(j).toEntity(),
      );

  @override
  Future<List<TipoFormacionEntity>> obtenerTipoFormacion() => _catalogo(
    AppConstants.perObtenerTipoFormacion,
    (j) => TipoFormacionModel.fromJson(j).toEntity(),
  );

  @override
  Future<List<TipoGaranteReferenciaEntity>> obtenerTipoGaranteRef() =>
      _catalogo(
        AppConstants.empObtenerTipoGaranteReferencia,
        (j) => TipoGaranteReferenciaModel.fromJson(j).toEntity(),
      );

  /// Búsqueda por C.I. Sin coincidencia (204) devuelve [PersonaEntity.vacio]
  /// (codPersona 0), que es lo que comprueban todos sus callers.
  @override
  Future<PersonaEntity> obtenerPersonaXCarnet(String ciNumero) async {
    final persona = await _postAndReturnObjectEnRaiz(
      endpoint: AppConstants.perObtenerPersonaXCarnet,
      data: {'ciNumero': ciNumero},
      fromJson: _persona,
      errorMessage: 'No se pudo buscar la persona por C.I.',
    );
    return persona ?? PersonaEntity.vacio();
  }

  @override
  Future<PersonaEntity> obtenerDatosEmpleado(int codEmpleado) => _objeto(
    AppConstants.obtenerDatosEmpleado,
    {'codEmpleado': codEmpleado},
    _persona,
    'No se pudo obtener los datos del empleado.',
  );

  @override
  Future<TelefonoEntity> obtenerCorporativoEmpleado(
    int codTipoTel,
    String telefono,
  ) => _objeto(
    AppConstants.perObtenerCoprorativoEmpleado,
    {'codTipoTel': codTipoTel, 'telefono': telefono},
    (j) => TelefonoModel.fromJson(j).toEntity(),
    'No se pudo obtener el teléfono.',
  );

  @override
  Future<EmpleadoEntity> verDatosXJerarquia(
    int codEmpleado,
    int codEmpleadoConsultado,
  ) => _objeto(
    AppConstants.verInfoEmpXJerarquia,
    {
      'codEmpleado': codEmpleado,
      'codEmpleadoConsultado': codEmpleadoConsultado,
    },
    _empleado,
    'No se pudo obtener los datos del empleado.',
  );

  // ===== Altas, ediciones y bajas ============================================

  @override
  Future<void> eliminarDependiente(int codDependiente) => _eliminar(
    '${AppConstants.depEliminarDependiente}/$codDependiente',
    'No se pudo eliminar el dependiente.',
  );

  @override
  Future<int> registrarDependiente(
    DependienteEntity dep, {
    PersonaEntity? persona,
  }) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.depEditarDependiente,
      data: {
        'codDependiente': dep.codDependiente,
        'codEmpleado': dep.codEmpleado,
        'codPersona': dep.codPersona,
        'parentesco': dep.parentesco,
        'esActivo': dep.esActivo,
        if (persona != null) 'persona': personaJson(persona),
      },
      errorMessage: 'No se pudo guardar el dependiente.',
    );
    return id.toInt();
  }

  @override
  Future<PersonaEntity> registrarPersona(PersonaModel persona) async {
    // Las reglas (CI duplicado, nombres, fechas, catálogos) las valida
    // p_abm_Persona: si rechaza, postAndReturnId lanza su mensaje tal cual.
    final entidad = persona.toEntity();
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarPersona,
      data: personaJson(entidad),
      errorMessage: 'No se pudo guardar los datos personales.',
    );
    return entidad.copyWith(codPersona: id.toInt());
  }

  /// DELETE con el mensaje del backend tal cual si falla (400 del SP o 403).
  Future<void> _eliminar(String endpoint, String errorMessage) async {
    try {
      await dio.delete(endpoint);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        throw Exception(data['message']);
      }
      throw Exception(DioClient.handleDioError(e, errorMessage));
    }
  }

  @override
  Future<int> registrarTelefono(TelefonoEntity tel) async {
    // Tipo, formato, normalización, duplicado y permisos: p_abm_Telefono.
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarTelefono,
      data: {
        'codTelefono': tel.codTelefono,
        'codPersona': tel.codPersona,
        'codTipoTel': tel.codTipoTel,
        'telefono': tel.telefono,
      },
      errorMessage: 'No se pudo guardar el teléfono.',
    );
    return id.toInt();
  }

  @override
  Future<void> eliminarTelefono(int codTelefono) => _eliminar(
    '${AppConstants.perEliminarTelefono}/$codTelefono',
    'No se pudo eliminar el teléfono.',
  );

  @override
  Future<void> eliminarEmail(int codEmail) => _eliminar(
    '${AppConstants.perEliminarEmail}/$codEmail',
    'No se pudo eliminar el correo.',
  );

  @override
  Future<void> eliminarExpLab(int codExperienciaLaboral) => _eliminar(
    '${AppConstants.perEliminarExperienciaLaboral}/$codExperienciaLaboral',
    'No se pudo eliminar la experiencia laboral.',
  );

  @override
  Future<void> eliminarFormacion(int codFormacion) => _eliminar(
    '${AppConstants.perEliminarFormacion}/$codFormacion',
    'No se pudo eliminar la formación.',
  );

  /// Fecha sin hora (yyyy-MM-dd): el backend la toma como día de La Paz.
  static String? _soloFecha(DateTime? f) =>
      f == null
          ? null
          : '${f.year.toString().padLeft(4, '0')}-'
              '${f.month.toString().padLeft(2, '0')}-'
              '${f.day.toString().padLeft(2, '0')}';

  @override
  Future<void> eliminarGarRef(int codGarante) => _eliminar(
    '${AppConstants.empEliminarGaranteReferencia}/$codGarante',
    'No se pudo eliminar el garante o referencia.',
  );

  @override
  Future<int> registrarEmail(EmailEntity email) async {
    // Formato, normalización, duplicado y permisos: p_abm_Email.
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarEmail,
      data: {
        'codEmail': email.codEmail,
        'codPersona': email.codPersona,
        'email': email.email,
      },
      errorMessage: 'No se pudo guardar el correo.',
    );
    return id.toInt();
  }

  @override
  Future<int> registrarExpLaboral(ExperienciaLaboralEntity expl) async {
    // Obligatorios, fechas, nro. de referencia y permisos:
    // p_abm_ExperienciaLaboral. El usuario de auditoría sale del token.
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarExperienciaLaboral,
      data: {
        'codExperienciaLaboral': expl.codExperienciaLaboral,
        'codEmpleado': expl.codEmpleado,
        'nombreEmpresa': expl.nombreEmpresa,
        'cargo': expl.cargo,
        'descripcion': expl.descripcion,
        'fechaInicio': _soloFecha(expl.fechaInicio),
        'fechaFin': _soloFecha(expl.fechaFin),
        'nroReferencia': expl.nroReferencia,
      },
      errorMessage: 'No se pudo guardar la experiencia laboral.',
    );
    return id.toInt();
  }

  @override
  Future<int> registrarFormacion(FormacionEntity fr) async {
    // Obligatorios, catálogos, tope de duración (tb_parametro 'formDur'),
    // fecha y permisos: p_abm_Formacion.
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarFormacion,
      data: {
        'codFormacion': fr.codFormacion,
        'codEmpleado': fr.codEmpleado,
        'descripcion': fr.descripcion,
        'institucion': fr.institucion,
        'duracion': fr.duracion,
        'tipoDuracion': fr.tipoDuracion,
        'tipoFormacion': fr.tipoFormacion,
        'fechaFormacion': _soloFecha(fr.fechaFormacion),
      },
      errorMessage: 'No se pudo guardar la formación.',
    );
    return id.toInt();
  }

  @override
  Future<int> registrarGaranteReferencia(GaranteReferenciaEntity garRef) async {
    // Máximo 4 por empleado, duplicado, "no a sí mismo ni a un dependiente",
    // mayoría de edad y permisos: p_abm_GaranteReferencia.
    final id = await postAndReturnId(
      endpoint: AppConstants.empRegistrarGaranteReferencia,
      data: {
        'codGarante': garRef.codGarante,
        'codPersona': garRef.codPersona,
        'codEmpleado': garRef.codEmpleado,
        'direccionTrabajo': garRef.direccionTrabajo,
        'empresaTrabajo': garRef.empresaTrabajo,
        'tipo': garRef.tipo,
        'observacion': garRef.observacion,
      },
      errorMessage: 'No se pudo guardar el garante o referencia.',
    );
    return id.toInt();
  }

  @override
  Future<List<RelacionLaboralEntity>> registrarRelEmp(
    RelacionLaboralEntity ree,
  ) {
    // TODO: implement registrarRelEmp
    throw UnimplementedError();
  }

  @override
  Future<bool> uploadImg(int codEmpleado, dynamic imagen) async {
    try {
      final fileName = "$codEmpleado.jpg";
      MultipartFile multipartFile;

      if (imagen is Uint8List) {
        multipartFile = MultipartFile.fromBytes(
          imagen,
          filename: fileName,
          contentType: MediaType('image', 'jpeg'),
        );
      } else if (imagen is File) {
        multipartFile = await MultipartFile.fromFile(
          imagen.path,
          filename: fileName,
          contentType: MediaType('image', 'jpeg'),
        );
      } else {
        throw Exception('Formato de imagen no soportado');
      }

      final formData = FormData.fromMap({
        'codEmpleado': codEmpleado,
        'file': multipartFile,
      });

      final response = await dio.post(
        AppConstants.empSubirImagen,
        data: formData,
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          // Mantenemos la validación para capturar errores 4xx (como 400, 404)
          validateStatus: (status) => status! < 500,
        ),
      );

      // Manejo específico para el código 409 (Conflicto/Validación)
      if (response.statusCode == 409) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error:
              response.data['message'] ?? 'Error de validación en el servidor',
        );
      }

      // 200 (OK), 201 (Created) o 202 (Accepted - Pendiente de Aprobación)
      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 202) {
        throw Exception('Error al subir imagen: ${response.statusCode}');
      }
      return true;
    } on DioException catch (e) {
      console('Error DioException al subir imagen: ${e.message}');
      throw Exception('Error de conexión o configuración: ${e.message}');
    } catch (e) {
      console('Error al subir imagen: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  // País, ciudad y zona: nombre, normalización y duplicados los validan
  // p_abm_Pais / p_abm_Ciudad / p_abm_Zona.
  @override
  Future<int> registrarZona(ZonaEntity zona) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarZona,
      data: {
        'codZona': zona.codZona,
        'codCiudad': zona.codCiudad,
        'zona': zona.zona,
      },
      errorMessage: 'No se pudo guardar la zona.',
    );
    return id.toInt();
  }

  @override
  Future<int> registrarCiudad(CiudadEntity ciudad) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarCiudad,
      data: {
        'codCiudad': ciudad.codCiudad,
        'codPais': ciudad.codPais,
        'ciudad': ciudad.ciudad,
      },
      errorMessage: 'No se pudo guardar la ciudad.',
    );
    return id.toInt();
  }

  @override
  Future<int> registrarPais(PaisEntity pais) async {
    final id = await postAndReturnId(
      endpoint: AppConstants.perRegistrarPais,
      data: {'codPais': pais.codPais, 'pais': pais.pais},
      errorMessage: 'No se pudo guardar el país.',
    );
    return id.toInt();
  }

  Future<bool> subirFotoDocs({
    required int codEmpleado,
    required String tipoDocumento,
    required dynamic archivo,
    required String lado,
  }) async {
    try {
      // Nombre genérico (el backend lo renombra)
      final fileName = "$codEmpleado-${tipoDocumento.toLowerCase()}.jpg";
      MultipartFile multipartFile;

      if (archivo is Uint8List) {
        multipartFile = MultipartFile.fromBytes(
          archivo,
          filename: fileName,
          contentType: MediaType('image', 'jpeg'),
        );
      } else if (archivo is File) {
        multipartFile = await MultipartFile.fromFile(
          archivo.path,
          filename: fileName,
          contentType: MediaType('image', 'jpeg'),
        );
      } else {
        throw Exception('Formato de archivo no soportado');
      }

      final formData = FormData.fromMap({
        'codEmpleado': codEmpleado,
        'tipoDocumento': tipoDocumento,
        'lado': lado,
        'file': multipartFile,
      });

      final response = await dio.post(
        AppConstants.empSubirDocs,
        data: formData,
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          validateStatus: (status) => status! < 500,
        ),
      );
      console('Respuesta del servidor: ${response.data}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error al subir documento: ${response.statusCode}');
      }
      return true;
    } on DioException catch (e) {
      console('Error DioException al subir documento: ${e.message}');
      throw Exception('Error de conexión: ${e.message}');
    } catch (e) {
      console('Error al subir documento: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  @override
  Future<Map<String, List<String>>> obtenerTodosLosDocumentos(
    int codPersona,
  ) async {
    try {
      final response = await dio.get(
        '${AppConstants.baseUrl + AppConstants.getDocImageUrl}$codPersona/all',
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => status! < 500,
        ),
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = Map<String, dynamic>.from(response.data);
        return data.map((k, v) => MapEntry(k, List<String>.from(v)));
      }
      return {};
    } catch (e) {
      console('Error al obtener todos los documentos: $e');
      return {};
    }
  }

  @override
  Future<List<Map<String, dynamic>>> obtenerDocumentosPendientes() async {
    try {
      final response = await dio.get(
        AppConstants.admLstDocs,
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => status! < 500,
        ),
      );
      if (response.statusCode == 200 && response.data != null) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      console('Error al obtener documentos pendientes: $e');
      return [];
    }
  }

  @override
  Future<void> aprobarDocumentoPendiente(Map<String, dynamic> doc) =>
      _accionDocumento(AppConstants.admAprobarDcos, doc, 'aprobar');

  @override
  Future<void> rechazarDocumentoPendiente(Map<String, dynamic> doc) =>
      _accionDocumento(AppConstants.admRechazarDocs, doc, 'rechazar');

  Future<void> _accionDocumento(
    String endpoint,
    Map<String, dynamic> doc,
    String accion,
  ) async {
    final response = await dio.post(
      endpoint,
      data: {
        'codEmpleado': doc['codEmpleado'],
        'tipoDocumento': doc['tipoDocumento'],
        'nombreArchivo': doc['nombreArchivo'],
      },
      options: Options(
        headers: {'Content-Type': 'application/json'},
        validateStatus: (status) => status! < 500,
      ),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al $accion documento');
    }
  }

  Future<Uint8List> descargarReporteJasper(int codEmpleado) async {
    final response = await dio.post(
      AppConstants.empExportarPdf,
      data: jsonEncode({'codEmpleado': codEmpleado}),
      options: Options(
        headers: {'Content-Type': 'application/json'},
        responseType: ResponseType.bytes,
      ),
    );
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('No se pudo descargar el PDF');
    }
  }

  //reportes
  Future<void> descargarYMostrarReporteJasper({
    required BuildContext context,
    required int codEmpleado,
    required FichaTrabajadorImpl repo,
  }) async {
    try {
      final pdfBytes = await repo.descargarReporteJasper(codEmpleado);
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'FichaTrabajador_$codEmpleado.pdf',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al descargar el PDF: $e')));
    }
  }

  // ===== Completitud de ficha y bloqueo (P10) =================================
  // El cliente ya no crea advertencias ni bloquea. Lo decide el servidor
  // (p_abm_UsuarioBloqueado 'E1') al consultar la ficha propia o guardar la
  // persona; aquí solo se lee el resultado.

  /// Alertas de la ficha y estado de advertencia/bloqueo calculados por SQL.
  @override
  Future<FichaCompletitudEntity> obtenerCompletitud(int codEmpleado) async {
    final c = await postAndReturnObject(
      endpoint: AppConstants.fichaCompletitud,
      data: {'codEmpleado': codEmpleado},
      fromJson: FichaCompletitudModel.fromJson,
      errorMessage: 'No se pudo revisar la ficha.',
    );
    return c ?? FichaCompletitudEntity.vacia;
  }

  /// Desbloqueo manual (admin o btnFichaVerTodos, lo exige el SP). Lanza el
  /// mensaje del servidor si no se pudo.
  @override
  Future<void> desbloquearUsuario({required int codUsuario}) => _eliminar(
    '${AppConstants.ubDesbloquearUsuario}/$codUsuario',
    'No se pudo desbloquear el usuario.',
  );

  //reportes
  Future<Uint8List> descargarRptDependientesXEdad() =>
      DioClient.descargarReportePdf(
        endpoint: AppConstants.depExportarPdfDependientes,
      );

  //REPORTE DEPENDIENTES SOLO HIJOS
  Future<Uint8List> descargarRptDependientesHijos() =>
      DioClient.descargarReportePdf(
        endpoint: AppConstants.depExportarPdfDependientesHijos,
      );

  @override
  Future<PersonaEntity> editarPersona(PersonaEntity per) {
    // TODO: implement editarPersona
    throw UnimplementedError();
  }
}
