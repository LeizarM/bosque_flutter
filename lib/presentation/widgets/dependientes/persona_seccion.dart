import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/data/models/Persona_model.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/persona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_persona.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/persona/galeria_documentos_dialog.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_al_dia.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_text_utils.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_ubicacion_mapa.dart';
import 'package:bosque_flutter/presentation/widgets/registro_empleado/registro_empleado_utils.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Datos personales del empleado, con su ubicación y el acceso a los
/// documentos adjuntos.
///
/// Las alertas (C.I. vencido, ubicación por defecto) las calcula el servidor
/// (`fichaCompletitudProvider`, sección 'persona') y las pinta la tarjeta.
class PersonaSection extends ConsumerWidget {
  const PersonaSection({
    super.key,
    required this.empleado,
    required this.codPersona,
    required this.codEmpleado,
    required this.habilitarEdicion,
  });

  /// Empleado tal como lo entrega la consulta por jerarquía: sus datos
  /// sensibles (C.I., fechas, dirección, ubicación) ya vienen filtrados según
  /// quién consulta.
  final EmpleadoEntity empleado;
  final int codPersona;
  final int codEmpleado;
  final bool habilitarEdicion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final personaAsync = ref.watch(obtenerPersonaProvider(codPersona));
    final persona = personaAsync.valueOrNull;
    // Gerencia/RRHH ven los documentos de cualquier trabajador por el botón
    // btnFichaVerTodos (tb_usuarioBtn), que se administra en la BD.
    final verDocumentos =
        habilitarEdicion || tienePermisoDeBoton(ref, 'btnFichaVerTodos');
    // C.I. vencido: lo dice el servidor, no el reloj del dispositivo. Solo
    // pinta la fecha en rojo; el aviso y "Tengo todo al día" están en
    // FichaProgresoCard.
    final ciVencido =
        ref
            .watch(fichaCompletitudProvider(codEmpleado))
            .valueOrNull
            ?.codigo('CI_VENCIDO') !=
        null;

    return FichaSeccionCard<PersonaEntity>(
      titulo: 'Datos personales',
      icono: Icons.badge_outlined,
      datos: personaAsync.whenData((p) => [p]),
      onReintentar: () => ref.invalidate(obtenerPersonaProvider(codPersona)),
      textoVacio: 'Sin datos personales',
      codEmpleadoFicha: codEmpleado,
      habilitarEdicion: habilitarEdicion,
      onEditarSeccion:
          persona == null ? null : () => _editar(context, ref, persona),
      accionesHeader: [
        if (verDocumentos)
          IconButton(
            tooltip: 'Ver documentos adjuntos',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(
              Icons.folder_shared_rounded,
              size: 22,
              color: FichaPaleta.of(context).icono,
            ),
            onPressed:
                () =>
                    mostrarGaleriaDocumentos(context, codEmpleado: codEmpleado),
          ),
      ],
      itemBuilder:
          (context, p) => _PersonaDatos(
            persona: p,
            filtrada: empleado.persona,
            ciVencido: ciVencido,
          ),
    );
  }

  /// FormularioPersona guarda con executeABM: si p_abm_Persona rechaza, muestra
  /// su mensaje tal cual y no se cierra; si sale bien, se cierra solo.
  Future<void> _editar(
    BuildContext context,
    WidgetRef ref,
    PersonaEntity persona,
  ) {
    return showFichaFormDialog(
      context: context,
      completoEnMovil: true,
      builder:
          (ctx) => FormularioPersona(
            title: 'Editar Persona',
            isEditing: true,
            codPersona: persona.codPersona,
            persona: persona,
            onCancel: () => Navigator.pop(ctx),
            onSave: (actualizada) async {
              await ref
                  .read(fichaTrabajadorRepositoryProvider)
                  .registrarPersona(PersonaModel.fromEntity(actualizada));
              ref.invalidate(obtenerPersonaProvider);
              // El servidor renueva la revisión del domicilio (también cuando
              // RRHH edita la ficha de otro) y reevalúa el bloqueo. Aquí se
              // refrescan las alertas, el tablero de RRHH y, si es la ficha
              // propia, el menú.
              ref.invalidate(fichaResumenRrhhProvider);
              await refrescarFichaYMenu(ref, codEmpleado);
            },
          ),
    );
  }
}

class _PersonaDatos extends StatelessWidget {
  const _PersonaDatos({
    required this.persona,
    required this.filtrada,
    required this.ciVencido,
  });

  final PersonaEntity persona;

  /// Datos sensibles ya filtrados por jerarquía (ver [PersonaSection.empleado]).
  final PersonaEntity filtrada;
  final bool ciVencido;

  static const _noAutorizado = 'NO AUTORIZADO';

  @override
  Widget build(BuildContext context) {
    final desk = ResponsiveUtilsBosque.isDesktop(context);
    String f(String texto) => formatText(texto, desk);
    String fecha(DateTime? d) =>
        d == null ? _noAutorizado : FechaUtils.formatDate(d);
    final sinCarnet = filtrada.ciExpedido == 'nn';
    // Vencimiento null puede ser dato oculto, Sin Carnet o C.I. indefinido.
    final vencimientoCi =
        filtrada.ciNumero == _noAutorizado
            ? _noAutorizado
            : sinCarnet
            ? 'Sin carnet'
            : filtrada.ciFechaVencimiento == null
            ? 'Indefinido'
            : FechaUtils.formatDate(filtrada.ciFechaVencimiento!);
    final estilo = FichaDato.estiloValor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FichaDatosGrid(
          anchoMinimo: 240,
          maxColumnas: 2,
          children: [
            FichaDato(
              icon: Icons.person,
              etiqueta: 'Nombres',
              valor: f(persona.nombres),
            ),
            FichaDato(
              icon: Icons.person_outline,
              etiqueta: 'Apellido paterno',
              valor: f(persona.apPaterno),
            ),
            FichaDato(
              icon: Icons.person_outline,
              etiqueta: 'Apellido materno',
              valor: f(persona.apMaterno),
            ),
            FichaDato(
              icon: Icons.wc,
              etiqueta: 'Género',
              child: DisplayValue(
                code: persona.sexo,
                provider: sexoProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => f(t.nombre),
                style: estilo,
              ),
            ),
            FichaDato(
              icon: Icons.pin,
              etiqueta: 'C.I. número',
              valor:
                  sinCarnet && filtrada.ciNumero.trim().isEmpty
                      ? 'Sin carnet'
                      : filtrada.ciNumero,
            ),
            FichaDato(
              icon: Icons.badge,
              etiqueta: 'C.I. expedido',
              child: DisplayValue(
                code: filtrada.ciExpedido,
                provider: ciExpedidoProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => f(t.nombre),
                style: estilo,
              ),
            ),
            FichaDato(
              icon: Icons.event,
              etiqueta: 'Fecha de vencimiento C.I.',
              valor: vencimientoCi,
              colorValor:
                  ciVencido && filtrada.ciFechaVencimiento != null
                      ? Colors.red
                      : null,
            ),
            FichaDato(
              icon: Icons.cake,
              etiqueta: 'Fecha de nacimiento',
              valor: fecha(filtrada.fechaNacimiento),
            ),
            FichaDato(
              icon: Icons.place,
              etiqueta: 'Lugar de nacimiento',
              valor: f(persona.lugarNacimiento),
              maxLines: 2,
            ),
            FichaDato(
              icon: Icons.people,
              etiqueta: 'Estado civil',
              child: DisplayValue(
                code: filtrada.estadoCivil,
                provider: estadoCivilProvider,
                getCode: (t) => t.codTipos,
                getDescription: (t) => f(t.nombre),
                style: estilo,
              ),
            ),
            FichaDato(
              icon: Icons.flag,
              etiqueta: 'Nacionalidad',
              valor: f(persona.pais?.pais ?? ''),
            ),
            FichaDato(
              icon: Icons.location_city,
              etiqueta: 'Ciudad',
              valor: f(persona.ciudad?.ciudad ?? ''),
            ),
            FichaDato(
              icon: Icons.location_on,
              etiqueta: 'Zona',
              valor: f(persona.zona?.zona ?? ''),
            ),
            FichaDato(
              icon: Icons.home,
              etiqueta: 'Dirección',
              valor: f(filtrada.direccion),
              maxLines: 3,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          f('Ubicación'),
          style: FichaDato.estiloValor(context, destacado: true),
        ),
        const SizedBox(height: 8),
        FichaUbicacionMapa(
          lat: filtrada.lat,
          lng: filtrada.lng,
          alto: desk ? 340 : 220,
        ),
      ],
    );
  }
}
