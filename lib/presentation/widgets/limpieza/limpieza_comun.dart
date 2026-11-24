import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bosque_flutter/core/state/empresas_sucursales_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/cerrar_ruta.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/entities/revision_mensual_entity.dart';

const mesesLimpieza = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// `yyyy-MM-dd` (o con hora) a `dd/MM/yyyy`, sin pasar por `DateTime`: la
/// fecha del servidor es de reloj, no se convierte de zona.
String fechaCorta(String? iso) {
  if (iso == null || iso.length < 10) return iso ?? '';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

String fechaIso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Corre una escritura y avisa. Devuelve true si salió bien; el texto de un
/// rechazo es el del servidor, pasado por [textoParaUsuario].
Future<bool> ejecutarEscritura(
  BuildContext context,
  Future<void> Function() accion, {
  String? exito,
}) async {
  try {
    await accion();
    if (exito != null && context.mounted) mostrarAviso(context, exito);
    return true;
  } catch (e) {
    if (context.mounted) {
      mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
    }
    return false;
  }
}

/// Escala de texto del sistema, acotada: sirve para ensanchar las columnas
/// de números cuando la letra crece y no partir las cifras.
double escalaTexto(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8);

// ── Estado de la revisión: el único lugar donde el módulo usa color ────────

String textoRevision(int estado) => switch (estado) {
  RevisionMensualEntity.aprobado => 'Aprobado',
  RevisionMensualEntity.observado => 'Observado',
  _ => 'Pendiente',
};

IconData iconoRevision(int estado) => switch (estado) {
  RevisionMensualEntity.aprobado => Icons.check_circle_outline,
  RevisionMensualEntity.observado => Icons.error_outline,
  _ => Icons.hourglass_empty,
};

/// Familia + par `on*` del tema: legible con las nueve semillas y sin texto
/// sobre transparencias. Además lleva icono y palabra: el color no va solo.
ColorDeEstado colorRevision(ColorScheme cs, int estado) => switch (estado) {
  RevisionMensualEntity.aprobado => ColorDeEstado(
    cs.primaryContainer,
    cs.onPrimaryContainer,
  ),
  RevisionMensualEntity.observado => ColorDeEstado(
    cs.tertiaryContainer,
    cs.onTertiaryContainer,
  ),
  _ => ColorDeEstado(cs.surfaceContainerHighest, cs.onSurfaceVariant),
};

class InsigniaRevision extends StatelessWidget {
  const InsigniaRevision({super.key, required this.estado});

  final int estado;

  @override
  Widget build(BuildContext context) {
    final c = colorRevision(context.cs, estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Esp.s, vertical: Esp.xs),
      decoration: BoxDecoration(
        color: c.fondo,
        borderRadius: BorderRadius.circular(Esquina.pastilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconoRevision(estado), size: 14, color: c.texto),
          const SizedBox(width: Esp.xs),
          Flexible(
            child: Text(
              textoRevision(estado),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: Peso.dato,
                color: c.texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encabezado de pantalla: título, subtítulo y las acciones a la derecha.
class EncabezadoLimpieza extends StatelessWidget {
  const EncabezadoLimpieza({
    super.key,
    required this.icono,
    required this.titulo,
    this.acciones = const [],
    this.compacto = false,
    this.filtros,
  });

  final IconData icono;
  final String titulo;
  final List<Widget> acciones;
  final bool compacto;
  final Widget? filtros;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      color: cs.surface,
      padding: EdgeInsets.fromLTRB(
        compacto ? Esp.l : Esp.xl,
        Esp.l,
        Esp.l,
        Esp.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Las dos pantallas de tarea se abren con push desde «Mis
              // tareas»: sin menú, esta flecha es la única salida visible.
              if (Navigator.maybeOf(context)?.canPop() ?? false)
                IconButton(
                  tooltip: 'Volver',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => cerrarRuta(context),
                ),
              Icon(icono, color: cs.primary, size: 22),
              const SizedBox(width: Esp.s),
              Expanded(
                child: Text(
                  titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: Peso.titulo,
                    color: cs.onSurface,
                  ),
                ),
              ),
              ...acciones,
            ],
          ),
          if (filtros != null) ...[const SizedBox(height: Esp.s), filtros!],
        ],
      ),
    );
  }
}

/// Un estado sin datos con icono y texto.
class VacioLimpieza extends StatelessWidget {
  const VacioLimpieza({super.key, required this.texto, this.icono});

  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Esp.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono ?? Icons.cleaning_services_outlined,
              size: 48,
              color: context.cs.onSurfaceVariant,
            ),
            const SizedBox(height: Esp.m),
            Text(texto, textAlign: TextAlign.center, style: context.apagado()),
          ],
        ),
      ),
    );
  }
}

/// Abre un formulario como hoja inferior (angosto) o diálogo centrado (ancho).
Future<T?> mostrarFormularioLimpieza<T>(
  BuildContext context, {
  required bool compacto,
  required WidgetBuilder builder,
}) {
  if (compacto) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: builder(ctx),
          ),
    );
  }
  return showDialog<T>(
    context: context,
    builder:
        (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Esquina.media),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: builder(ctx),
          ),
        ),
  );
}

/// Cuerpo común de un formulario: título, campos con scroll y los botones.
class MarcoFormulario extends StatelessWidget {
  const MarcoFormulario({
    super.key,
    required this.titulo,
    required this.children,
    required this.onGuardar,
    this.ocupado = false,
    this.textoGuardar = 'Guardar',
  });

  final String titulo;
  final List<Widget> children;
  final VoidCallback? onGuardar;
  final bool ocupado;
  final String textoGuardar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Esp.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Esp.l),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          const SizedBox(height: Esp.l),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Esp.s,
            runSpacing: Esp.s,
            children: [
              TextButton(
                onPressed: ocupado ? null : () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: ocupado ? null : onGuardar,
                child: Text(ocupado ? 'Guardando...' : textoGuardar),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Combo de sucursales (reutiliza el catálogo de empresas y sucursales).
/// Con [todas] ofrece «Todas las sucursales» como valor nulo.
/// Elige primero la empresa y después una de sus sucursales: los nombres de
/// sucursal se repiten entre empresas («Central») y solos no se distinguen.
class SelectorEmpresaSucursal extends ConsumerStatefulWidget {
  const SelectorEmpresaSucursal({
    super.key,
    required this.valor,
    required this.onChanged,
  });

  final int? valor;
  final ValueChanged<int?> onChanged;

  @override
  ConsumerState<SelectorEmpresaSucursal> createState() =>
      _SelectorEmpresaSucursalState();
}

class _SelectorEmpresaSucursalState
    extends ConsumerState<SelectorEmpresaSucursal> {
  int? _empresa;
  bool _inicializada = false;

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(listaSucursalesProvider);
    final lista = asincrono.valueOrNull ?? const [];
    // La empresa inicial sale de la sucursal ya elegida (al editar un predio).
    if (!_inicializada && lista.isNotEmpty) {
      _inicializada = true;
      for (final s in lista) {
        if (s.codSucursal == widget.valor) _empresa = s.codEmpresa;
      }
    }
    final activas =
        lista
            .where((s) => s.estado == 1 || s.codSucursal == widget.valor)
            .toList();
    final empresas = <int, String>{
      for (final s in activas) s.codEmpresa: s.nombreEmpresa,
    };
    final codigos =
        empresas.keys.toList()
          ..sort((a, b) => empresas[a]!.compareTo(empresas[b]!));
    final sucursales =
        activas.where((s) => s.codEmpresa == _empresa).toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));
    final sucursalValida = sucursales.any((s) => s.codSucursal == widget.valor);

    return Column(
      children: [
        DropdownButtonFormField<int?>(
          isExpanded: true,
          value: empresas.containsKey(_empresa) ? _empresa : null,
          decoration: InputDecoration(
            labelText: 'Empresa',
            border: const OutlineInputBorder(),
            helperText:
                asincrono.hasError ? 'No se pudo cargar la lista' : null,
          ),
          items: [
            for (final c in codigos)
              DropdownMenuItem<int?>(
                value: c,
                child: Text(empresas[c]!, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            setState(() => _empresa = v);
            widget.onChanged(null);
          },
        ),
        const SizedBox(height: Esp.m),
        DropdownButtonFormField<int?>(
          isExpanded: true,
          value: sucursalValida ? widget.valor : null,
          decoration: const InputDecoration(
            labelText: 'Sucursal',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final s in sucursales)
              DropdownMenuItem<int?>(
                value: s.codSucursal,
                child: Text(s.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _empresa == null ? null : widget.onChanged,
        ),
      ],
    );
  }
}

class SelectorSucursal extends ConsumerWidget {
  const SelectorSucursal({
    super.key,
    required this.valor,
    required this.onChanged,
    this.todas = false,
    this.etiqueta = 'Sucursal',
  });

  final int? valor;
  final ValueChanged<int?> onChanged;
  final bool todas;
  final String etiqueta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asincrono = ref.watch(listaSucursalesProvider);
    final lista = asincrono.valueOrNull ?? const [];
    // Una sucursal dada de baja se conserva solo si ya estaba elegida.
    final visibles =
        lista.where((s) => s.estado == 1 || s.codSucursal == valor).toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));
    final existe = visibles.any((s) => s.codSucursal == valor);
    return DropdownButtonFormField<int?>(
      isExpanded: true,
      value: existe ? valor : null,
      decoration: InputDecoration(
        labelText: etiqueta,
        border: const OutlineInputBorder(),
        helperText: asincrono.hasError ? 'No se pudo cargar la lista' : null,
      ),
      items: [
        if (todas)
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('Todas las sucursales'),
          ),
        for (final s in visibles)
          DropdownMenuItem<int?>(
            value: s.codSucursal,
            child: Text(s.nombre, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
