/// Cabecera del escenario de tipos: el selector de escenario (elegir, crear,
/// borrar) y el estado de la foto de costos de SAP con su boton de actualizar.
///
/// Escritorio: todo en una fila. Telefono: el selector con sus botones
/// compactos y la franja de costos apilada, con el boton a todo el ancho.
/// Aqui no se escribe nada: las acciones salen por callbacks.
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/core/utils/orden_natural.dart';
import 'package:bosque_flutter/domain/entities/costo_articulo_entity.dart';
import 'package:bosque_flutter/domain/entities/escenario_tipo_entity.dart';
import 'package:bosque_flutter/presentation/widgets/precios/escenario_piezas.dart';

/// Texto del escenario vacio: lo real, sin ningun cambio.
const String textoSinCambios = 'Sin cambios (real)';

/// El nombre de un escenario nuevo se pide aqui.
Future<String?> pedirNombreEscenario(
  BuildContext context, {
  required Set<String> existentes,
}) => showDialog<String>(
  context: context,
  builder: (_) => _DialogoNuevoEscenario(existentes: existentes),
);

class _DialogoNuevoEscenario extends StatefulWidget {
  const _DialogoNuevoEscenario({required this.existentes});

  final Set<String> existentes;

  @override
  State<_DialogoNuevoEscenario> createState() => _DialogoNuevoEscenarioState();
}

class _DialogoNuevoEscenarioState extends State<_DialogoNuevoEscenario> {
  final _nombre = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    final n = _nombre.text.trim();
    if (n.isEmpty) {
      setState(() => _error = 'Escriba un nombre para el escenario.');
    } else if (widget.existentes.any(
      (e) => e.toLowerCase() == n.toLowerCase(),
    )) {
      setState(() => _error = 'Ya tiene un escenario con ese nombre.');
    } else {
      Navigator.pop(context, n);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nuevo escenario'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: TextField(
        controller: _nombre,
        autofocus: true,
        maxLength: 100,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _aceptar(),
        decoration: InputDecoration(
          labelText: 'Nombre del escenario',
          hintText: 'Por ejemplo: Couche 115 g a Mediano A',
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _aceptar, child: const Text('Crear')),
    ],
  );
}

class EscenarioCabecera extends StatelessWidget {
  const EscenarioCabecera({
    super.key,
    required this.aire,
    required this.escenarios,
    required this.nuevos,
    required this.nombre,
    required this.corte,
    required this.ocupado,
    required this.actualizandoCostos,
    required this.onElegir,
    required this.onNuevo,
    required this.onBorrar,
    required this.onActualizarCostos,
    required this.onReintentarCorte,
  });

  final Aire aire;

  /// Los que ya tienen cambios guardados; null mientras cargan o si fallaron.
  final List<EscenarioResumenEntity>? escenarios;

  /// Los creados en pantalla que aun no tienen ningun cambio.
  final List<String> nuevos;

  /// El que se mira; vacio es [textoSinCambios].
  final String nombre;
  final AsyncSnapshotCorte corte;
  final bool ocupado;
  final bool actualizandoCostos;
  final ValueChanged<String> onElegir;
  final VoidCallback onNuevo;
  final VoidCallback onBorrar;
  final VoidCallback onActualizarCostos;
  final VoidCallback onReintentarCorte;

  @override
  Widget build(BuildContext context) {
    final selector = _Selector(
      escenarios: escenarios ?? const [],
      nuevos: nuevos,
      nombre: nombre,
      habilitado: !ocupado,
      onElegir: onElegir,
    );
    final acciones = _Acciones(
      compacto: aire.esChico,
      puedeBorrar: nombre.isNotEmpty && !ocupado,
      habilitado: !ocupado,
      onNuevo: onNuevo,
      onBorrar: onBorrar,
    );
    final franja = _FranjaCorte(
      aire: aire,
      corte: corte,
      actualizando: actualizandoCostos,
      onActualizar: onActualizarCostos,
      onReintentar: onReintentarCorte,
    );

    if (aire.esChico) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: selector),
              const SizedBox(width: Esp.xs),
              acciones,
            ],
          ),
          const SizedBox(height: Esp.m),
          franja,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              flex: 3,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: selector,
              ),
            ),
            const SizedBox(width: Esp.m),
            acciones,
          ],
        ),
        const SizedBox(height: Esp.m),
        franja,
      ],
    );
  }
}

/// Lo que dice la lectura del corte, ya resuelto por la pantalla.
typedef AsyncSnapshotCorte =
    ({bool cargando, Object? error, CorteCostosEntity? corte});

class _Selector extends StatelessWidget {
  const _Selector({
    required this.escenarios,
    required this.nuevos,
    required this.nombre,
    required this.habilitado,
    required this.onElegir,
  });

  final List<EscenarioResumenEntity> escenarios;
  final List<String> nuevos;
  final String nombre;
  final bool habilitado;
  final ValueChanged<String> onElegir;

  @override
  Widget build(BuildContext context) {
    final cambios = {for (final e in escenarios) e.nombre: e.cambios};
    // Los nuevos que el servidor ya conoce no se repiten.
    final nombres = ordenadosPor({...cambios.keys, ...nuevos}, (n) => n);
    final valor = nombre.isEmpty || nombres.contains(nombre) ? nombre : '';

    String etiqueta(String n) {
      final c = cambios[n];
      if (c == null) return '$n · nuevo, sin cambios';
      return '$n · $c ${c == 1 ? 'cambio' : 'cambios'}';
    }

    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Escenario',
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: Esp.m, vertical: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: valor,
          onChanged: habilitado ? (v) => onElegir(v ?? '') : null,
          items: [
            const DropdownMenuItem(value: '', child: Text(textoSinCambios)),
            for (final n in nombres)
              DropdownMenuItem(
                value: n,
                child: Text(etiqueta(n), overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.compacto,
    required this.puedeBorrar,
    required this.habilitado,
    required this.onNuevo,
    required this.onBorrar,
  });

  final bool compacto;
  final bool puedeBorrar;
  final bool habilitado;
  final VoidCallback onNuevo;
  final VoidCallback onBorrar;

  @override
  Widget build(BuildContext context) {
    if (compacto) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            tooltip: 'Nuevo escenario',
            onPressed: habilitado ? onNuevo : null,
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Borrar este escenario',
            onPressed: puedeBorrar ? onBorrar : null,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton.tonalIcon(
          onPressed: habilitado ? onNuevo : null,
          icon: const Icon(Icons.add),
          label: const Text('Nuevo escenario'),
        ),
        const SizedBox(width: Esp.s),
        OutlinedButton.icon(
          onPressed: puedeBorrar ? onBorrar : null,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Borrar escenario'),
        ),
      ],
    );
  }
}

/// «Costos de SAP al 28/11/2026 14:30 · 1,123 artículos», bien visible, con un
/// aviso de color si la foto tiene mas de 7 dias o nunca se cargo.
class _FranjaCorte extends StatelessWidget {
  const _FranjaCorte({
    required this.aire,
    required this.corte,
    required this.actualizando,
    required this.onActualizar,
    required this.onReintentar,
  });

  final Aire aire;
  final AsyncSnapshotCorte corte;
  final bool actualizando;
  final VoidCallback onActualizar;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = Theme.of(context).textTheme;
    final c = corte.corte;

    final String titulo;
    final String? detalle;
    final TonoNota tono;
    if (corte.cargando) {
      titulo = 'Leyendo el estado de los costos de SAP…';
      detalle = null;
      tono = TonoNota.info;
    } else if (corte.error != null) {
      titulo = 'No se pudo leer el estado de los costos de SAP.';
      detalle = 'Los costos del escenario pueden estar incompletos.';
      tono = TonoNota.error;
    } else if (c == null || c.nuncaCargado) {
      titulo = 'Los costos de SAP nunca se cargaron';
      detalle =
          'Sin ellos no hay costo promedio. Pulse «Actualizar costos de SAP».';
      tono = TonoNota.aviso;
    } else {
      final dias = c.diasDesde(DateTime.now()) ?? 0;
      final vieja = c.estaVieja(DateTime.now());
      titulo =
          'Costos de SAP al ${fmtFechaHoraEsc(c.fechaCorte!)} · '
          '${textoArticulos(c.articulos)}';
      detalle =
          vieja
              ? 'La foto tiene $dias días: los costos pueden estar '
                  'desactualizados.'
              : null;
      tono = vieja ? TonoNota.aviso : TonoNota.info;
    }

    final (fondo, letra, icono) = switch (tono) {
      TonoNota.aviso => (
        cs.tertiaryContainer,
        cs.onTertiaryContainer,
        Icons.warning_amber_rounded,
      ),
      TonoNota.error => (
        cs.errorContainer,
        cs.onErrorContainer,
        Icons.report_problem_outlined,
      ),
      _ => (
        cs.surfaceContainerHighest,
        cs.onSurface,
        Icons.cloud_done_outlined,
      ),
    };

    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: tt.titleSmall?.copyWith(color: letra, fontWeight: Peso.titulo),
        ),
        if (actualizando)
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs),
            child: Text(
              'Leyendo SAP de las tres empresas. Puede tardar varios minutos: '
              'puede seguir usando la pantalla.',
              style: tt.bodySmall?.copyWith(color: letra),
            ),
          )
        else if (detalle != null)
          Padding(
            padding: const EdgeInsets.only(top: Esp.xs),
            child: Text(detalle, style: tt.bodySmall?.copyWith(color: letra)),
          ),
      ],
    );

    final boton =
        corte.error != null
            ? OutlinedButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
            )
            : FilledButton.icon(
              onPressed: actualizando ? null : onActualizar,
              icon:
                  actualizando
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.sync, size: 18),
              label: Text(
                actualizando ? 'Actualizando…' : 'Actualizar costos de SAP',
              ),
            );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(Esquina.media),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(aire.esChico ? Esp.m : Esp.l),
            child:
                aire.esChico
                    ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icono, size: 20, color: letra),
                            const SizedBox(width: Esp.s),
                            Expanded(child: textos),
                          ],
                        ),
                        const SizedBox(height: Esp.m),
                        boton,
                      ],
                    )
                    : Row(
                      children: [
                        Icon(icono, size: 22, color: letra),
                        const SizedBox(width: Esp.m),
                        Expanded(child: textos),
                        const SizedBox(width: Esp.m),
                        boton,
                      ],
                    ),
          ),
          if (actualizando) const LinearProgressIndicator(minHeight: 3),
        ],
      ),
    );
  }
}
