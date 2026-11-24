import 'dart:typed_data';

import 'package:bosque_flutter/domain/repositories/ficha_trabajador_repository.dart';
import 'package:bosque_flutter/core/state/button_permissions_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/utils/console_log.dart';
import 'package:bosque_flutter/core/utils/permisos_edicion.dart';
import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/data/repositories/ficha_trabajador_impl.dart';
import 'package:bosque_flutter/domain/entities/Ciudad_entity.dart';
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
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/domain/entities/relacion_laboral_entity.dart';
import 'package:bosque_flutter/domain/entities/sexo_entity.dart';
import 'package:bosque_flutter/domain/entities/telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_activo_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_duracion_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_garante_referencia_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/domain/entities/zona_entity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final empleadosDependientesProvider =
    FutureProvider.family<List<EmpleadoEntity>, int>((ref, codEmpleado) async {
      final repo = FichaTrabajadorImpl();
      final empleados = await repo.obtenerListaEmpleadoyDependientes(
        codEmpleado,
      );
      return empleados;
    });
final empleadoProvider = FutureProvider.family<EmpleadoEntity, int>((
  ref,
  codEmpleado,
) async {
  final empleados = await ref.watch(
    empleadosDependientesProvider(codEmpleado).future,
  );
  return empleados.firstWhere(
    (emp) => emp.codEmpleado == codEmpleado,
    orElse: () => throw Exception('Empleado no encontrado'),
  );
});

final dependientesProvider =
    FutureProvider.family<List<DependienteEntity>, int>((
      ref,
      codEmpleado,
    ) async {
      final repo = FichaTrabajadorImpl();
      final dependientes = await repo.getDependientes(codEmpleado);
      return dependientes;
    });

final perObtenerLstPersonas = FutureProvider<List<PersonaEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final personas = await repo.getListaPersonas();
  return personas;
});
final parentescosProvider = FutureProvider<List<ParentescoEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final parentescos = await repo.obtenerParentesco();
  return parentescos;
});

final tipoActivoProvider = FutureProvider<List<TipoActivoEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final tipoActivo = await repo.obtenerTipoActivo();
  return tipoActivo;
});

final ciExpedidoProvider = FutureProvider<List<CiExpedidoEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final ciExpedidos = await repo.obtenerCiExp();
  return ciExpedidos;
});

final estadoCivilProvider = FutureProvider<List<EstadoCivilEntity>>((
  ref,
) async {
  final repo = FichaTrabajadorImpl();
  final estadoCivil = await repo.obtenerEstadoCivil();
  return estadoCivil;
});

final paisProvider = FutureProvider<List<PaisEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final paises = await repo.obtenerPais();
  return paises;
});

final zonaProvider = FutureProvider.family<List<ZonaEntity>, int>((
  ref,
  codCiudad,
) async {
  final repo = FichaTrabajadorImpl();
  final zonas = await repo.obtenerZona(codCiudad);
  return zonas;
});

final sexoProvider = FutureProvider<List<SexoEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final sexos = await repo.obtenerGenero();
  return sexos;
});

/// Repositorio de la ficha. Las mutaciones se llaman directo sobre él (no con
/// FutureProvider.family: esos cachean el error y un reintento con los mismos
/// datos nunca volvía a llamar al backend) y después se hace ref.invalidate.
final fichaTrabajadorRepositoryProvider = Provider<FichaTrabajadorRepository>(
  (ref) => FichaTrabajadorImpl(),
);
final ciudadProvider = FutureProvider.family<List<CiudadEntity>, int>((
  ref,
  codPais,
) async {
  final repo = FichaTrabajadorImpl();
  final ciudades = await repo.obtenerCiudad(codPais);
  return ciudades;
});

/// Ciudades del formulario de persona de la ficha: las del país elegido más
/// las del país sede, ya combinadas y ordenadas por SQL (p_list_Ciudad 'F').
final ciudadFichaProvider = FutureProvider.family<List<CiudadEntity>, int>(
  (ref, codPais) =>
      ref.read(fichaTrabajadorRepositoryProvider).obtenerCiudadFicha(codPais),
);
/// Alta o edición de una persona. El error del SP se propaga tal cual (antes se
/// envolvía en "Error al registrar persona: ..." y tapaba el mensaje).
///
/// PersonaEntity no define ==, así que cada guardado es una clave nueva y un
/// error no queda cacheado para el reintento. Código nuevo: llamar directo a
/// fichaTrabajadorRepositoryProvider en lugar de usar este provider.
final registrarPersonaProvider =
    FutureProvider.family<PersonaEntity, PersonaEntity>((ref, persona) async {
      final repo = ref.read(fichaTrabajadorRepositoryProvider);
      return repo.registrarPersona(PersonaModel.fromEntity(persona));
    });
final obtenerPersonaProvider = FutureProvider.family<PersonaEntity, int>((
  ref,
  codPersona,
) async {
  final repo = FichaTrabajadorImpl();
  return await repo.obtenerPersona(codPersona);
});
// providers para manejar telefono
final telefonoProvider = FutureProvider.family<List<TelefonoEntity>, int>((
  ref,
  codPersona,
) async {
  final repo = FichaTrabajadorImpl();
  final telefonos = await repo.obtenerTelefono(codPersona);
  return telefonos;
});
final tipoTelefonoProvider = FutureProvider<List<TipoTelefonoEntity>>((
  ref,
) async {
  final repo = FichaTrabajadorImpl();
  final tiposTelefono = await repo.obtenerTipoTelefono();
  return tiposTelefono;
});
/// Alta/edición de teléfono; devuelve el codTelefono. Lo usa el asistente de
/// registro de empleado. Código nuevo: llamar directo a
/// fichaTrabajadorRepositoryProvider (las mutaciones no deben cachearse).
/// Los providers de borrado (eliminarTelefono/Email/GaranteReferencia) se
/// eliminaron: estaban indexados por id y un error quedaba cacheado, así que el
/// reintento no volvía a llamar al backend.
final registrarTelefonoProvider =
    FutureProvider.family<int, TelefonoEntity>((ref, telefono) async {
      return ref.read(fichaTrabajadorRepositoryProvider).registrarTelefono(telefono);
    });
// providers para manejar email
/// Alta/edición de correo; devuelve el codEmail. Ver registrarTelefonoProvider.
final registrarEmailProvider = FutureProvider.family<int, EmailEntity>((
  ref,
  email,
) async {
  return ref.read(fichaTrabajadorRepositoryProvider).registrarEmail(email);
});
final emailProvider = FutureProvider.family<List<EmailEntity>, int>((
  ref,
  codPersona,
) async {
  final repo = FichaTrabajadorImpl();
  final emails = await repo.obtenerEmail(codPersona);
  return emails;
});
//providers para manejar formacion
final formacionProvider = FutureProvider.family<List<FormacionEntity>, int>((
  ref,
  codEmpleado,
) async {
  final repo = FichaTrabajadorImpl();
  final formacion = await repo.obtenerFormacion(codEmpleado);
  return formacion;
});
/// Alta/edición de formación; devuelve el codFormacion. Lo usa el asistente de
/// registro de empleado. Código nuevo: llamar directo a
/// fichaTrabajadorRepositoryProvider (las mutaciones no deben cachearse).
/// eliminarFormacionProvider se eliminó: estaba indexado por id y un error
/// quedaba cacheado, así que el reintento no volvía a llamar al backend.
final registrarFormacionProvider = FutureProvider.family<int, FormacionEntity>(
  (ref, formacion) =>
      ref.read(fichaTrabajadorRepositoryProvider).registrarFormacion(formacion),
);
final obtenerTipoFormacionProvider = FutureProvider<List<TipoFormacionEntity>>((
  ref,
) async {
  final repo = FichaTrabajadorImpl();
  final tipoFormacion = await repo.obtenerTipoFormacion();
  return tipoFormacion;
});
final obtenerTipoDuracionFormacionProvider =
    FutureProvider<List<TipoDuracionFormacionEntity>>((ref) async {
      final repo = FichaTrabajadorImpl();
      final tipoDuracionFormacion = await repo.obtenerTipoDuracionFor();
      return tipoDuracionFormacion;
    });
//providers para manejar experiencia laboral
final experienciaLaboralProvider = FutureProvider.family<
  List<ExperienciaLaboralEntity>,
  int
>((ref, codEmpleado) async {
  final repo = FichaTrabajadorImpl();
  final experienciaLaboral = await repo.obtenerExperienciaLaboral(codEmpleado);
  return experienciaLaboral;
});
/// Alta/edición de experiencia laboral; devuelve el código. Ver
/// registrarFormacionProvider (el provider de borrado también se eliminó).
final registrarExperienciaLaboralProvider =
    FutureProvider.family<int, ExperienciaLaboralEntity>(
      (ref, experienciaLaboral) => ref
          .read(fichaTrabajadorRepositoryProvider)
          .registrarExpLaboral(experienciaLaboral),
    );
//providers para manejar garante y referencias
final obtenerTipoGaranteReferenciaProvider =
    FutureProvider<List<TipoGaranteReferenciaEntity>>((ref) async {
      final repo = FichaTrabajadorImpl();
      final tipoGaranteReferencia = await repo.obtenerTipoGaranteRef();
      return tipoGaranteReferencia;
    });
final obtenerGaranteReferenciaProvider = FutureProvider.family<
  List<GaranteReferenciaEntity>,
  int
>((ref, codEmpleado) async {
  final repo = FichaTrabajadorImpl();
  final garanteReferencia = await repo.obtenerGaranteReferencia(codEmpleado);
  return garanteReferencia;
});
//provider para manejar relacion laboral
final relacionLaboralProvider =
    FutureProvider.family<List<RelacionLaboralEntity>, int>((
      ref,
      codEmpleado,
    ) async {
      final repo = FichaTrabajadorImpl();
      final relacionLaboral = await repo.obtenerRelEmp(codEmpleado);
      return relacionLaboral;
    });
//providers para manejar datos del empleado
final empObtenerDatosEmpleado = FutureProvider.family<EmpleadoEntity, int>((
  ref,
  codEmpleado,
) async {
  final repo = FichaTrabajadorImpl();
  final empleado = await repo.obtenerDatosEmp(codEmpleado);
  return empleado.first;
});
//providers para manejar datos del empleado
final empObtenerDatosEmpleados = FutureProvider.family<int, int>((
  ref,
  codEmpleado,
) async {
  console(
    '⭐ Provider empObtenerDatosEmpleados - Iniciando con codEmpleado: $codEmpleado',
  );
  final repo = FichaTrabajadorImpl();
  final empleado = await repo.obtenerDatosEmp(codEmpleado);

  console(
    '⭐ Provider empObtenerDatosEmpleados - Respuesta del repo: $empleado',
  );

  if (empleado.isEmpty) {
    console('❌ Provider empObtenerDatosEmpleados - Lista vacía');
    throw Exception('No se encontró el empleado');
  }

  final codPersona = empleado.first.codPersona;
  console(
    '⭐ Provider empObtenerDatosEmpleados - codPersona obtenido: $codPersona',
  );

  return codPersona;
});
//provider para manejar foto del empleado
final subirFotoProvider = FutureProvider.family<bool, (int, Uint8List)>((
  ref,
  params,
) async {
  final repository = FichaTrabajadorImpl();
  return await repository.uploadImg(params.$1, params.$2);
});
final subirFotoDocProvider =
    FutureProvider.family<bool, (int, String, Uint8List, String)>((
      ref,
      params,
    ) async {
      final repository = FichaTrabajadorImpl();
      return await repository.subirFotoDocs(
        codEmpleado: params.$1,
        tipoDocumento: params.$2,
        archivo: params.$3,
        lado: params.$4,
      );
    });

final imageVersionProvider = StateProvider<int>((ref) => 0);
// provider para manejar lista de personas
final personaLstProvider = FutureProvider<List<PersonaEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  final personas = await repo.obtenerListaPersonas();
  return personas;
});
// para manejar permisos de edición
final permissionServiceProvider = Provider<PermissionVerificationService>((
  ref,
) {
  return PermissionVerificationService(ref);
});

/// ¿El usuario puede editar la ficha de [codEmpleado]? (admin, dueño o
/// btnEditarFichaOtros). Es solo para mostrar u ocultar botones: quien decide
/// de verdad es cada SP.
final puedeEditarFichaProvider = FutureProvider.autoDispose.family<bool, int>((
  ref,
  codEmpleado,
) {
  // Se recalcula al cambiar el usuario y cuando terminan de cargar los
  // permisos de botones.
  ref.watch(userProvider);
  ref.watch(buttonPermissionsProvider);
  return ref
      .read(permissionServiceProvider)
      .verificarPermisosEdicion(codEmpleado);
});
// registrarZona/Ciudad/PaisProvider se eliminaron: formulario_persona llama
// directo a fichaTrabajadorRepositoryProvider y después invalida la lista.
final todosLosDocumentosProvider =
    FutureProvider.family<Map<String, List<String>>, int>((
      ref,
      codPersona,
    ) async {
      final repository = FichaTrabajadorImpl();
      return await repository.obtenerTodosLosDocumentos(codPersona);
    });
final documentosPendientesProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    final repo = FichaTrabajadorImpl();
    return await repo.obtenerDocumentosPendientes();
  },
);

/// Completitud de la ficha de un empleado y estado de advertencia/bloqueo de
/// su usuario, calculados por SQL (p_list_FichaCompletitud). Reemplaza al
/// contador de advertencias (warningCounterProvider / warningLimitProvider = 5),
/// a SharedPreferences('fechaAdvertenciaDatos') y a las reglas que vivían en
/// los widgets. Tras guardar algo de la ficha basta con invalidarlo.
final fichaCompletitudProvider =
    FutureProvider.family<FichaCompletitudEntity, int>((ref, codEmpleado) {
      if (codEmpleado <= 0) return Future.value(FichaCompletitudEntity.vacia);
      return ref
          .read(fichaTrabajadorRepositoryProvider)
          .obtenerCompletitud(codEmpleado);
    });

/// Tablero de seguimiento de RRHH, por codEmpleado (p_list_FichaCompletitud
/// 'R'). Sin btnFichaVerTodos devuelve un mapa vacío sin llamar al endpoint;
/// el backend y el SP lo vuelven a exigir.
final fichaResumenRrhhProvider =
    FutureProvider<Map<int, FichaResumenRrhhEntity>>((ref) async {
      final user = ref.watch(userProvider);
      if (user == null) return const {};
      final permisos = ref.watch(buttonPermissionsProvider);
      final habilitado =
          user.tipoUsuario == 'ROLE_ADM' ||
          (permisos.hasValue &&
              ref
                  .read(buttonPermissionsProvider.notifier)
                  .tienePermiso('btnFichaVerTodos'));
      if (!habilitado) return const {};
      final filas =
          await ref.read(fichaTrabajadorRepositoryProvider).obtenerResumenRrhh();
      return {for (final f in filas) f.codEmpleado: f};
    });

/// Punto GPS que significa "sin ubicación" (Plaza Murillo, La Paz). Es solo el
/// respaldo mientras carga la completitud: el valor real lo manda el servidor
/// (tb_parametro fichaLatDef / fichaLngDef en p_list_FichaCompletitud 'E').
const ({double lat, double lng}) kPuntoGpsRespaldo = (
  lat: -16.516064598979447,
  lng: -68.13540079367057,
);

/// Punto GPS por defecto que usan los mapas de la ficha. Se lee de la
/// completitud del propio usuario, que el dashboard ya mantiene cargada, así
/// que no hace una consulta extra.
final puntoGpsPorDefectoProvider = Provider<({double lat, double lng})>((ref) {
  final yo = ref.watch(userProvider)?.codEmpleado ?? 0;
  final estado = ref.watch(fichaCompletitudProvider(yo)).valueOrNull?.estado;
  final lat = estado?.latDef;
  final lng = estado?.lngDef;
  if (lat == null || lng == null) return kPuntoGpsRespaldo;
  return (lat: lat, lng: lng);
});

//reportes
final jasperPdfProvider = FutureProvider.family<Uint8List, int>((
  ref,
  codEmpleado,
) async {
  final repo = FichaTrabajadorImpl();
  return await repo.descargarReporteJasper(codEmpleado);
});
//cumpleaños
final cumpleanosProvider = FutureProvider<List<EmpleadoEntity>>((ref) async {
  final repo = FichaTrabajadorImpl();
  return await repo.obtenerCumples();
});
final cumpleMensajesProvider = StateProvider<List<String>>((ref) => []);

/// Mensajes de cumpleaños del día. Quién cumple hoy, su edad y el texto los
/// resuelve SQL con la fecha del servidor (p_list_Empleado 'W1'); antes se
/// bajaba la lista de todos y se filtraba con el reloj del dispositivo.
final cumpleMensajesInitProvider = FutureProvider<void>((ref) async {
  final cumpleanios =
      await ref.read(fichaTrabajadorRepositoryProvider).obtenerCumplesHoy();
  ref.read(cumpleMensajesProvider.notifier).state = [
    for (final c in cumpleanios)
      if (c.mensaje.isNotEmpty) '🎉 ${c.mensaje}',
  ];
});
// registrarBloqueoUsuarioProvider, desbloquearUsuarioProvider y
// usuarioBloqueadoProvider se eliminaron (P10): el bloqueo lo decide el
// servidor y se lee con fichaCompletitudProvider. El desbloqueo manual de admin
// llama directo a fichaTrabajadorRepositoryProvider.desbloquearUsuario.
//Reporte de los dependientes
final jasperPdfDependientesXEdad = FutureProvider<Uint8List>((ref) async {
  final repo = FichaTrabajadorImpl();
  return await repo.descargarRptDependientesXEdad();
});
//REPORTE DEPENDIENTES SOLO HIJOS
final jasperPdfDependientesHijos = FutureProvider<Uint8List>((ref) async {
  final repo = FichaTrabajadorImpl();
  return await repo.descargarRptDependientesHijos();
});
//obtener persona por carnet
final obtenerPersonaXCarnet = FutureProvider.family<PersonaEntity, String>((
  ref,
  ciNumero,
) async {
  final repo = FichaTrabajadorImpl();
  return await repo.obtenerPersonaXCarnet(ciNumero);
});
final obtenerPersonaXCodPersona = FutureProvider.family<PersonaEntity, int>((
  ref,
  codEmpleado,
) async {
  console(
    '⭐ Provider obtenerPersonaXCodPersona - Iniciando con codPersona: $codEmpleado',
  );

  final repo = FichaTrabajadorImpl();

  final PersonaEntity persona = await repo.obtenerDatosEmpleado(codEmpleado);

  if (persona.codPersona == 0) {
    throw Exception('No se encontró la Persona con código: $codEmpleado');
  }

  return persona;
});
final obtenerCorporativoEmpleado =
    FutureProvider.family<TelefonoEntity, (int, String)>((ref, params) async {
      final repo = FichaTrabajadorImpl();
      final corporativoXEmpleado = await repo.obtenerCorporativoEmpleado(
        params.$1,
        params.$2,
      );
      return corporativoXEmpleado;
    });
//ver informacion del empleado X jerarquia
final empleadoXJerarquiaProvider =
    FutureProvider.family<EmpleadoEntity, (int, int)>((ref, params) async {
      final repo = FichaTrabajadorImpl();
      final empleado = await repo.verDatosXJerarquia(params.$1, params.$2);
      return empleado;
    });
