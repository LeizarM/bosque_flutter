import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/domain/entities/Ciudad_entity.dart';
import 'package:bosque_flutter/domain/entities/cumple_hoy_entity.dart';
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
import 'package:bosque_flutter/domain/entities/tipo_duracion_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_formacion_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_garante_referencia_entity.dart';
import 'package:bosque_flutter/domain/entities/tipo_telefono_entity.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/domain/entities/zona_entity.dart';

/// Tipos que acepta p_abm_FichaConfirmacion ("Tengo todo al día").
const String kConfirmarDomicilio = 'DOMICILIO';
const String kConfirmarReferencias = 'REFERENCIAS';

abstract class FichaTrabajadorRepository {
  Future<List<EmpleadoEntity>> obtenerListaEmpleadoyDependientes(
    int codEmpleado,
  );

  Future<List<DependienteEntity>> getDependientes(int codEmpleado);

  /// Alta (codDependiente = 0) o edición del dependiente, en una sola llamada.
  ///
  /// Si viene [persona], `p_abm_Dependiente` crea o actualiza la persona en la
  /// misma transacción. Todas las reglas las valida el SP; si rechaza, se lanza
  /// una excepción con su mensaje tal cual. Devuelve el codDependiente.
  Future<int> registrarDependiente(
    DependienteEntity dep, {
    PersonaEntity? persona,
  });
  Future<List<ParentescoEntity>> obtenerParentesco();

  /// Lanza una excepción con el mensaje del SP si no se pudo eliminar.
  Future<void> eliminarDependiente(int codDependiente);

  Future<List<EmpleadoEntity>> obtenerDatosEmp(int codEmpleado);
  Future<List<EmpleadoEntity>> obtenerCumples();

  /// Cumpleaños de hoy: SQL filtra con la fecha del servidor y arma el texto.
  Future<List<CumpleHoyEntity>> obtenerCumplesHoy();

  /// "Tengo todo al día" sobre la ficha propia: [tipo] es [kConfirmarDomicilio],
  /// [kConfirmarReferencias] o ambos. Devuelve el mensaje del SP (p_abm_FichaConfirmacion),
  /// que además levanta la advertencia si ya no quedan alertas bloqueantes.
  Future<String> confirmarFichaAlDia(String tipo);

  /// Tablero de seguimiento de RRHH (p_list_FichaCompletitud 'R'): una fila por
  /// empleado activo. Solo con btnFichaVerTodos; 204 → lista vacía.
  Future<List<FichaResumenRrhhEntity>> obtenerResumenRrhh();

  /// Revisión de RRHH: [aprobar] marca la ficha como revisada (R1); si no, la
  /// observa con [observacion] (O1) y el trabajador recibe 1 semana de plazo.
  /// Devuelve el mensaje del SP; si rechaza, lanza su mensaje tal cual.
  Future<String> revisarFichaRrhh({
    required int codEmpleado,
    required bool aprobar,
    String? observacion,
  });

  Future<PersonaEntity> obtenerPersona(int codPersona);
  Future<PersonaEntity> editarPersona(PersonaEntity per);
  /// Alta (codPersona = 0) o edición de la persona. Las reglas las valida
  /// `p_abm_Persona`; si rechaza, se lanza una excepción con su mensaje.
  /// Devuelve la persona con el codPersona generado.
  Future<PersonaEntity> registrarPersona(PersonaModel persona);

  Future<List<PersonaEntity>> obtenerListaPersonas();

  Future<List<SexoEntity>> obtenerGenero();
  Future<List<EstadoCivilEntity>> obtenerEstadoCivil();
  Future<List<CiExpedidoEntity>> obtenerCiExp();
  Future<List<PaisEntity>> obtenerPais();
  Future<List<CiudadEntity>> obtenerCiudad(int codPais);

  /// Ciudades para el formulario de persona: las de [codPais] y, si es otro
  /// país, también las del país sede. La regla la decide SQL (codPaisSede).
  Future<List<CiudadEntity>> obtenerCiudadFicha(int codPais);
  Future<List<ZonaEntity>> obtenerZona(int codCiudad);

  //para tipos formacion
  Future<List<TipoFormacionEntity>> obtenerTipoFormacion();
  Future<List<TipoDuracionFormacionEntity>> obtenerTipoDuracionFor();
  //para tipos gar ref
  Future<List<TipoGaranteReferenciaEntity>> obtenerTipoGaranteRef();
  Future<List<GaranteReferenciaEntity>> obtenerListaGarRef();
  /// Lanza una excepción con el mensaje del SP si no se pudo eliminar.
  Future<void> eliminarGarRef(int codgarante);

  Future<List<FormacionEntity>> obtenerFormacion(int codEmpleado);
  /// Alta (codFormacion = 0) o edición. Reglas (obligatorios, catálogos, tope
  /// de duración en tb_parametro, fecha, permisos) en p_abm_Formacion; si
  /// rechaza, lanza su mensaje. Devuelve el codFormacion.
  Future<int> registrarFormacion(FormacionEntity fr);
  /// Lanza una excepción con el mensaje del SP si no se pudo eliminar.
  Future<void> eliminarFormacion(int codFormacion);

  Future<List<TelefonoEntity>> obtenerTelefono(int codPersona);
  /// Alta (codTelefono = 0) o edición. Reglas en p_abm_Telefono; si rechaza,
  /// lanza su mensaje. Devuelve el codTelefono.
  Future<int> registrarTelefono(TelefonoEntity tel);
  Future<void> eliminarTelefono(int codTelefono);
  Future<List<TipoTelefonoEntity>> obtenerTipoTelefono();

  Future<List<ExperienciaLaboralEntity>> obtenerExperienciaLaboral(
    int codEmpleado,
  );
  /// Alta (codExperienciaLaboral = 0) o edición. Reglas (obligatorios, orden y
  /// rango de fechas, nro. de referencia, permisos) en p_abm_ExperienciaLaboral;
  /// si rechaza, lanza su mensaje. Devuelve el codExperienciaLaboral.
  Future<int> registrarExpLaboral(ExperienciaLaboralEntity expl);
  /// Lanza una excepción con el mensaje del SP si no se pudo eliminar.
  Future<void> eliminarExpLab(int codExperienciaLaboral);

  Future<List<EmailEntity>> obtenerEmail(int codPersona);
  /// Alta (codEmail = 0) o edición. Reglas en p_abm_Email; si rechaza, lanza
  /// su mensaje. Devuelve el codEmail.
  Future<int> registrarEmail(EmailEntity email);
  Future<void> eliminarEmail(int codEmail);

  Future<List<GaranteReferenciaEntity>> obtenerGaranteReferencia(
    int codEmpleado,
  );
  /// Alta (codGarante = 0) o edición. Reglas (máximo 4 por empleado,
  /// duplicado, permisos…) en p_abm_GaranteReferencia; si rechaza, lanza su
  /// mensaje. Devuelve el codGarante.
  Future<int> registrarGaranteReferencia(GaranteReferenciaEntity garRef);

  Future<List<RelacionLaboralEntity>> registrarRelEmp(
    RelacionLaboralEntity ree,
  );
  Future<List<RelacionLaboralEntity>> obtenerRelEmp(int codEmpleado);

  Future<bool> uploadImg(int codEmpleado, dynamic imagen);
  /// Alta o edición de zona, ciudad y país (código 0 = alta). Nombre,
  /// normalización y duplicados los validan p_abm_Zona, p_abm_Ciudad y
  /// p_abm_Pais; si rechazan, se lanza su mensaje. Devuelven el código.
  Future<int> registrarZona(ZonaEntity zona);
  Future<int> registrarCiudad(CiudadEntity ciudad);
  Future<int> registrarPais(PaisEntity pais);
  Future<Map<String, List<String>>> obtenerTodosLosDocumentos(int codPersona);
  Future<List<Map<String, dynamic>>> obtenerDocumentosPendientes();
  Future<void> rechazarDocumentoPendiente(Map<String, dynamic> doc);
  Future<void> aprobarDocumentoPendiente(Map<String, dynamic> doc);
  /// Desbloqueo manual (admin o btnFichaVerTodos). Lanza el mensaje del SP.
  Future<void> desbloquearUsuario({required int codUsuario});

  /// Alertas de la ficha y estado de advertencia/bloqueo, calculados por SQL.
  /// Si quien consulta es el dueño, el servidor además reevalúa su bloqueo.
  Future<FichaCompletitudEntity> obtenerCompletitud(int codEmpleado);
  Future<List<PersonaEntity>> getListaPersonas();
  Future<PersonaEntity> obtenerPersonaXCarnet(String ciNumero);
  Future<PersonaEntity> obtenerDatosEmpleado(int codEmpleado);

  /// Búsqueda de un teléfono por número. Ya NO se usa para validar duplicados en
  /// la ficha (lo hace p_abm_Telefono). Queda solo para el asistente de
  /// registro de empleado, que guarda los teléfonos recién en el último paso.
  Future<TelefonoEntity> obtenerCorporativoEmpleado(
    int codTipoTel,
    String telefono,
  );
  Future<EmpleadoEntity> verDatosXJerarquia(
    int codEmpleado,
    int codEmpleadoConsultado,
  );
}
