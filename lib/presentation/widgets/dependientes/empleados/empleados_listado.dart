import 'dart:math';

import 'package:bosque_flutter/core/constants/app_constants.dart';
import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/utils/responsive_utils_bosque.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_revision_rrhh.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_imagen_ampliada.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Listado de empleados: tabla paginada en web/tablet y tarjetas en móvil.
/// Las celdas, el avatar y las acciones son los mismos en ambos.
class EmpleadosListado extends StatelessWidget {
  const EmpleadosListado({
    super.key,
    required this.empleados,
    required this.codEmpleadoUsuario,
    required this.onVerDetalles,
    required this.onVerReferencias,
    required this.onRefrescar,
    this.resumenRrhh = const {},
  });

  final List<EmpleadoEntity> empleados;

  /// Seguimiento de RRHH por codEmpleado (vacío sin btnFichaVerTodos): pinta
  /// el estado de cada ficha y, en la tabla, la columna "RRHH".
  final Map<int, FichaResumenRrhhEntity> resumenRrhh;

  bool get _conRrhh => resumenRrhh.isNotEmpty;

  /// Estado de RRHH del empleado; nada si no está en el resumen (inactivos).
  Widget _estadoRrhh(EmpleadoEntity e) {
    final r = resumenRrhh[e.codEmpleado];
    return r == null
        ? const SizedBox.shrink()
        : EstadoRrhhChip(estado: r.estadoRrhh);
  }

  /// Para resaltar la fila del usuario que mira.
  final int? codEmpleadoUsuario;
  final ValueChanged<int> onVerDetalles;
  final ValueChanged<int> onVerReferencias;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    if (!ResponsiveUtilsBosque.isMobile(context)) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _Tabla(listado: this),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: empleados.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _tarjeta(context, empleados[i]),
      ),
    );
  }

  /// Tarjeta de un empleado (móvil): quién es arriba, dónde trabaja en el
  /// medio y las dos acciones abajo. Tocar la tarjeta abre su ficha.
  Widget _tarjeta(BuildContext context, EmpleadoEntity e) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final esUsuario = e.codEmpleado == codEmpleadoUsuario;
    final empresa = e.empresa.nombre.trim();
    final sucursal = e.sucursal.nombre.trim().toUpperCase();

    return Material(
      color: FichaPaleta.fondoTarjeta(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: esUsuario ? cs.primary : cs.outlineVariant,
          width: esUsuario ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onVerDetalles(e.codEmpleado),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EmpleadoAvatar(
                    codEmpleado: e.codEmpleado,
                    lado: 52,
                    conBorde: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.persona.datoPersona ?? '',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (e.cargo.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            e.cargo,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            FichaEstadoActivo(activo: e.activo),
                            if (resumenRrhh.containsKey(e.codEmpleado))
                              _estadoRrhh(e),
                            if (esUsuario)
                              FichaChip(
                                texto: 'Mi ficha',
                                icono: Icons.person,
                                color: cs.primary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (empresa.isNotEmpty || sucursal.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (empresa.isNotEmpty)
                      FichaChip(
                        texto: empresa,
                        icono: Icons.business_outlined,
                      ),
                    if (sucursal.isNotEmpty)
                      FichaChip(
                        texto: sucursal,
                        icono: Icons.location_on_outlined,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _acciones(context, e, expandir: true),
            ],
          ),
        ),
      ),
    );
  }

  /// "Referencias" (con su cantidad) y "Ver ficha". En tarjeta se reparten
  /// el ancho.
  Widget _acciones(
    BuildContext context,
    EmpleadoEntity e, {
    bool expandir = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final estilo = FilledButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      minimumSize: const Size(0, 40),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
    final referencias = e.dependiente?.codEmpleado ?? 0;
    final botones = [
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          minimumSize: const Size(0, 40),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          side: BorderSide(color: cs.outlineVariant),
        ),
        onPressed: () => onVerReferencias(e.codEmpleado),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline, size: 17),
            const SizedBox(width: 6),
            const Flexible(
              child: Text('Referencias', overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 6),
            // Cantidad de referencias registradas.
            Container(
              constraints: const BoxConstraints(minWidth: 20),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color:
                    referencias > 0
                        ? cs.primaryContainer
                        : cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$referencias',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color:
                      referencias > 0
                          ? cs.onPrimaryContainer
                          : cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
      FilledButton.tonalIcon(
        style: estilo,
        icon: const Icon(Icons.badge_outlined, size: 17),
        label: const Text('Ver ficha'),
        onPressed: () => onVerDetalles(e.codEmpleado),
      ),
    ];
    return Row(
      mainAxisSize: expandir ? MainAxisSize.max : MainAxisSize.min,
      children: [
        expandir ? Expanded(child: botones[0]) : botones[0],
        const SizedBox(width: 8),
        expandir ? Expanded(child: botones[1]) : botones[1],
      ],
    );
  }
}

extension on EmpleadoEntity {
  String get cargo => empleadoCargo.cargoSucursal?.cargo?.descripcion ?? '';
  bool get activo => relEmpEmpr.esActivo == 1;
}

/// Tabla paginada de empleados (web/tablet).
class _Tabla extends StatefulWidget {
  const _Tabla({required this.listado});

  final EmpleadosListado listado;

  @override
  State<_Tabla> createState() => _TablaState();
}

class _TablaState extends State<_Tabla> {
  static const _porPagina = 10;
  int _pagina = 0;

  List<EmpleadoEntity> get _todos => widget.listado.empleados;
  int get _paginas => max(1, (_todos.length / _porPagina).ceil());

  @override
  void didUpdateWidget(covariant _Tabla oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Cambió la búsqueda o el filtro: la página actual puede no existir.
    if (oldWidget.listado.empleados.length != _todos.length) _pagina = 0;
  }

  /// Páginas a mostrar como botón; null = "…".
  List<int?> get _visibles {
    final ini = max(0, _pagina - 2);
    final fin = min(_paginas - 1, _pagina + 2);
    return [
      if (ini > 0) 0,
      if (ini > 1) null,
      for (var i = ini; i <= fin; i++) i,
      if (fin < _paginas - 2) null,
      if (fin < _paginas - 1) _paginas - 1,
    ];
  }

  void _ir(int pagina) => setState(() => _pagina = pagina);

  @override
  Widget build(BuildContext context) {
    final l = widget.listado;
    final cs = Theme.of(context).colorScheme;
    final desde = _pagina * _porPagina;
    final hasta = min(desde + _porPagina, _todos.length);
    final negrita = TextStyle(
      fontWeight: FontWeight.w700,
      color: cs.onSurfaceVariant,
    );

    return FichaTarjeta(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder:
                (context, c) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: c.maxWidth),
                    child: DataTable(
                      columnSpacing: 24,
                      horizontalMargin: 16,
                      headingRowHeight: 48,
                      dataRowMinHeight: 60,
                      dataRowMaxHeight: 60,
                      dividerThickness: 0.6,
                      headingRowColor: WidgetStateProperty.all(
                        cs.surfaceContainerHigh,
                      ),
                      columns: [
                        DataColumn(label: Text('#', style: negrita)),
                        DataColumn(label: Text('Foto', style: negrita)),
                        DataColumn(label: Text('Nombre', style: negrita)),
                        DataColumn(label: Text('Cargo', style: negrita)),
                        DataColumn(label: Text('Empresa', style: negrita)),
                        DataColumn(label: Text('Sucursal', style: negrita)),
                        DataColumn(label: Text('Estado', style: negrita)),
                        if (l._conRrhh)
                          DataColumn(label: Text('RRHH', style: negrita)),
                        DataColumn(label: Text('Acciones', style: negrita)),
                      ],
                      rows: [
                        for (var i = desde; i < hasta; i++)
                          _fila(context, i + 1, _todos[i], l, cs),
                      ],
                    ),
                  ),
                ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Text(
                  'Mostrando ${desde + 1} - $hasta de ${_todos.length}',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'Anterior',
                      onPressed: _pagina > 0 ? () => _ir(_pagina - 1) : null,
                    ),
                    for (final p in _visibles)
                      if (p == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Text('…'),
                        )
                      else if (p == _pagina)
                        FilledButton(
                          onPressed: null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                            disabledBackgroundColor: cs.primary,
                            disabledForegroundColor: cs.onPrimary,
                          ),
                          child: Text('${p + 1}'),
                        )
                      else
                        TextButton(
                          onPressed: () => _ir(p),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text('${p + 1}'),
                        ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'Siguiente',
                      onPressed:
                          _pagina < _paginas - 1
                              ? () => _ir(_pagina + 1)
                              : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  DataRow _fila(
    BuildContext context,
    int numero,
    EmpleadoEntity e,
    EmpleadosListado l,
    ColorScheme cs,
  ) {
    return DataRow(
      // Resalta la fila del usuario que mira.
      color:
          e.codEmpleado == l.codEmpleadoUsuario
              ? WidgetStateProperty.all(cs.primary.withValues(alpha: 0.08))
              : null,
      cells: [
        DataCell(
          Text(
            '$numero',
            style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary),
          ),
        ),
        DataCell(EmpleadoAvatar(codEmpleado: e.codEmpleado, conBorde: true)),
        DataCell(
          Text(
            e.persona.datoPersona ?? 'N/A',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(Text(e.cargo)),
        DataCell(Text(e.empresa.nombre)),
        DataCell(Text(e.sucursal.nombre.toUpperCase())),
        DataCell(FichaEstadoActivo(activo: e.activo)),
        if (l._conRrhh) DataCell(l._estadoRrhh(e)),
        DataCell(l._acciones(context, e)),
      ],
    );
  }
}

/// Foto de perfil circular de un empleado; un toque la amplía.
class EmpleadoAvatar extends ConsumerWidget {
  const EmpleadoAvatar({
    super.key,
    required this.codEmpleado,
    this.lado = 40,
    this.conBorde = false,
    this.conHero = true,
  });

  final int codEmpleado;

  /// Diámetro de la foto (el aro de [conBorde] se suma por fuera).
  final double lado;

  /// Aro fino alrededor de la foto, para que no se funda con el fondo.
  final bool conBorde;

  /// false cuando en la misma pantalla ya hay otra foto del mismo empleado
  /// con animación Hero (dos Hero con la misma etiqueta no pueden convivir).
  final bool conHero;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final url =
        '${AppConstants.baseUrl}${AppConstants.getImageUrl}/$codEmpleado.jpg'
        '?v=${ref.watch(imageVersionProvider)}';
    final tag = 'empleado-imagen-$codEmpleado';
    Widget sinFoto(IconData icono) => Container(
      width: lado,
      height: lado,
      color: cs.surfaceContainerHigh,
      child: Icon(icono, color: cs.onSurfaceVariant, size: lado * 0.6),
    );

    Widget foto = ClipOval(
      child: Image.network(
        url,
        width: lado,
        height: lado,
        fit: BoxFit.cover,
        loadingBuilder:
            (_, child, progreso) =>
                progreso == null ? child : sinFoto(Icons.person),
        errorBuilder: (_, __, ___) => sinFoto(Icons.person_off),
      ),
    );
    if (conHero) foto = Hero(tag: tag, child: foto);
    if (conBorde) {
      foto = Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: FichaPaleta.fondoTarjeta(context),
          border: Border.all(color: cs.outlineVariant, width: 1.2),
        ),
        child: foto,
      );
    }

    return GestureDetector(
      onTap:
          () => mostrarImagenAmpliada(
            context,
            heroTag: conHero ? tag : null,
            imagen: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder:
                  (_, __, ___) => const Text(
                    'Error al cargar la imagen',
                    style: TextStyle(color: Colors.white),
                  ),
            ),
          ),
      child: foto,
    );
  }
}
