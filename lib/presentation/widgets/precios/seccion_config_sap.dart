/// Tarjeta "Cambio de tipo en SAP" de Parametros de precios: en que SAP escribe
/// "Aplicar cambios de tipo" (PRUEBA o PRODUCCION) y que campo del Service
/// Layer lleva el tipo (tpr_configSap).
///
/// El ambiente se ve siempre, en grande: PRODUCCION es el SAP real y se marca
/// como tal. Solo los administradores editan (selector de ambiente con
/// confirmacion explicita, sobre todo al pasar a PRODUCCION, y el campo con su
/// boton Guardar); los demas lo ven en solo lectura. El error del servidor (403
/// o 400) se queda escrito, no es un aviso que se va.
///
/// Escritorio: controles en fila. Telefono: apilados.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/config_sap_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/confirmacion.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/config_sap_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

class SeccionConfigSap extends ConsumerStatefulWidget {
  const SeccionConfigSap({super.key, required this.aire});

  final Aire aire;

  @override
  ConsumerState<SeccionConfigSap> createState() => _SeccionConfigSapState();
}

class _SeccionConfigSapState extends ConsumerState<SeccionConfigSap> {
  final _campo = TextEditingController();

  /// Lo ultimo que dijo el servidor para el campo: cuando cambia, el cuadro de
  /// texto se pone al dia.
  String? _campoServidor;

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  Future<void> _cambiarAmbiente(String nuevo) async {
    final aProduccion = nuevo == ConfigSapEntity.ambienteProduccion;
    final ok = await confirmar(
      context,
      titulo: aProduccion ? '¿Pasar a PRODUCCION?' : '¿Pasar a PRUEBA?',
      detalle:
          aProduccion
              ? 'A partir de ahora Aplicar escribirá en el SAP real de '
                  '${AmbienteSap.empresas}.'
              : 'A partir de ahora Aplicar escribirá en el SAP de PRUEBA y no '
                  'en el real.',
      textoConfirmar: aProduccion ? 'Pasar a PRODUCCION' : 'Pasar a PRUEBA',
      destructiva: aProduccion,
    );
    if (!ok || !mounted) return;
    final hecho = await ref
        .read(configSapAccionesProvider.notifier)
        .guardar(clave: ConfigSapEntity.claveAmbiente, valor: nuevo);
    if (hecho && mounted) avisar(context, 'Ambiente de SAP: $nuevo.');
  }

  Future<void> _guardarCampo() async {
    final hecho = await ref
        .read(configSapAccionesProvider.notifier)
        .guardar(clave: ConfigSapEntity.claveCampo, valor: _campo.text.trim());
    if (hecho && mounted) avisar(context, 'Campo del tipo guardado.');
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configSapProvider);
    final ambiente = ref.watch(ambienteSapProvider);
    final acciones = ref.watch(configSapAccionesProvider);
    final esAdmin = ref.watch(esAdministradorProvider);
    final aire = widget.aire;

    final valorCampo =
        (config.valueOrNull ?? const <ConfigSapEntity>[])
            .where((c) => c.clave == ConfigSapEntity.claveCampo)
            .map((c) => c.valor)
            .firstOrNull;
    if (valorCampo != null && valorCampo != _campoServidor) {
      _campoServidor = valorCampo;
      _campo.text = valorCampo;
    }
    final guardando = acciones.guardando != null;
    final campoCambiado =
        _campo.text.trim().isNotEmpty && _campo.text.trim() != _campoServidor;

    return BloqueEscenario(
      icono: Icons.cloud_sync_outlined,
      titulo: 'Cambio de tipo en SAP',
      descripcion:
          'En qué SAP escribe «Aplicar cambios de tipo» y qué campo del '
          'artículo lleva el tipo.',
      aire: aire,
      accion: IconButton(
        tooltip: 'Actualizar',
        onPressed: () => ref.invalidate(configSapProvider),
        icon: const Icon(Icons.refresh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (config.isLoading && !config.hasValue)
            const SizedBox(height: 120, child: EsqueletoLista(filas: 2))
          else ...[
            if (config.hasError) ...[
              MensajeError(
                compacto: true,
                error: config.error,
                onReintentar: () => ref.invalidate(configSapProvider),
              ),
              const SizedBox(height: Esp.s),
            ],
            _InsigniaAmbiente(ambiente: ambiente),
            const SizedBox(height: Esp.m),
            Wrap(
              spacing: Esp.s,
              runSpacing: Esp.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Campo del Service Layer que lleva el tipo:',
                  style: context.apagado(),
                ),
                Text(
                  valorCampo == null || valorCampo.isEmpty
                      ? 'sin dato'
                      : valorCampo,
                  style: context.numero(fuerte: true),
                ),
              ],
            ),
          ],
          if (acciones.error != null) ...[
            const SizedBox(height: Esp.s),
            NotaDelDato(
              tono: TonoNota.error,
              texto: acciones.error!,
              accion: IconButton(
                tooltip: 'Descartar el aviso',
                visualDensity: VisualDensity.compact,
                onPressed:
                    () =>
                        ref
                            .read(configSapAccionesProvider.notifier)
                            .descartarError(),
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
          ],
          const SizedBox(height: Esp.m),
          if (!esAdmin)
            const NotaDelDato(
              tono: TonoNota.info,
              texto:
                  'Solo un administrador puede cambiar esta configuración. '
                  'Usted la ve en solo lectura.',
            )
          else ...[
            Text('Ambiente de SAP', style: context.tituloSeccion()),
            const SizedBox(height: Esp.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ConfigSapEntity.ambientePrueba,
                    label: Text('Prueba'),
                    icon: Icon(Icons.science_outlined),
                  ),
                  ButtonSegment(
                    value: ConfigSapEntity.ambienteProduccion,
                    label: Text('Producción'),
                    icon: Icon(Icons.public),
                  ),
                ],
                selected: {ambiente.nombre},
                onSelectionChanged:
                    guardando
                        ? null
                        : (s) {
                          if (s.first != ambiente.nombre) {
                            _cambiarAmbiente(s.first);
                          }
                        },
              ),
            ),
            const SizedBox(height: Esp.m),
            Text(
              'Campo del tipo en el artículo',
              style: context.tituloSeccion(),
            ),
            const SizedBox(height: Esp.xs),
            LayoutBuilder(
              builder: (context, caja) {
                final campo = TextField(
                  controller: _campo,
                  enabled: !guardando,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Campo (por ejemplo ShipType)',
                    border: OutlineInputBorder(),
                  ),
                );
                final guardar = FilledButton.icon(
                  onPressed: campoCambiado && !guardando ? _guardarCampo : null,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    acciones.guardando == ConfigSapEntity.claveCampo
                        ? 'Guardando…'
                        : 'Guardar',
                  ),
                );
                return caja.maxWidth >= 560
                    ? Row(
                      children: [
                        Expanded(child: campo),
                        const SizedBox(width: Esp.m),
                        guardar,
                      ],
                    )
                    : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [campo, const SizedBox(height: Esp.s), guardar],
                    );
              },
            ),
            if (guardando)
              const Padding(
                padding: EdgeInsets.only(top: Esp.s),
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        ],
      ),
    );
  }
}

/// El ambiente en grande: PRUEBA tranquilo, PRODUCCION como lo que es, el SAP
/// real. Sin dato asume PRODUCCION y lo dice.
class _InsigniaAmbiente extends StatelessWidget {
  const _InsigniaAmbiente({required this.ambiente});

  final AmbienteSap ambiente;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final produccion = ambiente.esProduccion;
    final fondo = produccion ? cs.errorContainer : cs.primaryContainer;
    final letra = produccion ? cs.onErrorContainer : cs.onPrimaryContainer;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(Esp.m),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(Esquina.media),
      ),
      child: Row(
        children: [
          Icon(
            produccion ? Icons.public : Icons.science_outlined,
            size: 32,
            color: letra,
          ),
          const SizedBox(width: Esp.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ambiente.nombre,
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: Peso.dato,
                    color: letra,
                  ),
                ),
                Text(
                  produccion
                      ? 'SAP real: Aplicar escribe en ${AmbienteSap.empresas}.'
                      : 'SAP de prueba: Aplicar no toca el SAP real.',
                  style: tt.bodyMedium?.copyWith(color: letra),
                ),
                if (!ambiente.confirmado)
                  Text(
                    'No se pudo leer el ambiente: se asume PRODUCCION (SAP '
                    'real) por precaución.',
                    style: tt.bodySmall?.copyWith(
                      color: letra,
                      fontWeight: Peso.titulo,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
