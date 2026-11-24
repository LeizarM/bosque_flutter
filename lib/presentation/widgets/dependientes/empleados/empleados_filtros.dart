import 'dart:async';

import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_revision_rrhh.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:bosque_flutter/presentation/widgets/shared/permission_widget.dart';
import 'package:flutter/material.dart';

/// Qué empleados se listan según su relación laboral.
enum FiltroEmpleados { todos, activos, inactivos }

/// Seguimiento de RRHH (estadoRrhh de p_list_FichaCompletitud 'R').
enum FiltroRrhh {
  todos('Todos'),
  pendiente('Pendiente rev.'),
  conAlertas('Con alertas'),
  bloqueados('Bloqueados'),
  revisados('Revisados');

  const FiltroRrhh(this.etiqueta);

  final String etiqueta;

  /// Estado que da color e ícono al chip ("Con alertas" usa el de alertas
  /// aunque agrupe también a los observados). null = "Todos".
  EstadoRrhh? get estado => switch (this) {
    FiltroRrhh.todos => null,
    FiltroRrhh.pendiente => EstadoRrhh.pendienteRev,
    FiltroRrhh.conAlertas => EstadoRrhh.conAlertas,
    FiltroRrhh.bloqueados => EstadoRrhh.bloqueado,
    FiltroRrhh.revisados => EstadoRrhh.revisado,
  };

  /// Si un empleado con [estado] entra en este filtro. "Con alertas" agrupa
  /// también a los observados por RRHH.
  bool admite(EstadoRrhh estado) => switch (this) {
    FiltroRrhh.todos => true,
    FiltroRrhh.pendiente => estado == EstadoRrhh.pendienteRev,
    FiltroRrhh.conAlertas =>
      estado == EstadoRrhh.conAlertas || estado == EstadoRrhh.observado,
    FiltroRrhh.bloqueados => estado == EstadoRrhh.bloqueado,
    FiltroRrhh.revisados => estado == EstadoRrhh.revisado,
  };
}

/// Barra de búsqueda (con espera de 300 ms al escribir) y filtro
/// Todos / Activos / Inactivos de la lista de empleados.
///
/// "Todos" e "Inactivos" dependen de los botones btnVerTodosEmpleados y
/// btnVerEmpleadosInactivos, igual en web y móvil. La segunda fila de
/// seguimiento de RRHH solo se ve con btnFichaVerTodos y si se pasa
/// [onFiltroRrhh].
class EmpleadosFiltros extends StatefulWidget {
  const EmpleadosFiltros({
    super.key,
    required this.filtro,
    required this.onFiltro,
    required this.onBuscar,
    this.filtroRrhh = FiltroRrhh.todos,
    this.onFiltroRrhh,
    this.conteosRrhh = const {},
    this.sucursales = const [],
    this.sucursal,
    this.onSucursal,
  });

  final FiltroEmpleados filtro;
  final ValueChanged<FiltroEmpleados> onFiltro;
  final ValueChanged<String> onBuscar;

  /// Sucursales presentes en la lista cargada (clave, etiqueta), ya
  /// ordenadas. El selector solo aparece con [onSucursal] y 2 o más.
  final List<(String, String)> sucursales;

  /// Clave de la sucursal elegida; null = todas.
  final String? sucursal;
  final ValueChanged<String?>? onSucursal;

  final FiltroRrhh filtroRrhh;
  final ValueChanged<FiltroRrhh>? onFiltroRrhh;

  /// Cantidad de empleados por filtro de RRHH (se muestra entre paréntesis).
  final Map<FiltroRrhh, int> conteosRrhh;

  @override
  State<EmpleadosFiltros> createState() => _EmpleadosFiltrosState();
}

/// Desde este ancho el buscador y el filtro de relación laboral van en una
/// sola fila.
const double _anchoFilaUnica = 700;

/// Con selector de sucursal, la fila única necesita más ancho.
const double _anchoConSucursal = 980;

class _EmpleadosFiltrosState extends State<EmpleadosFiltros> {
  final _texto = TextEditingController();
  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    _texto.dispose();
    super.dispose();
  }

  void _alEscribir(String texto) {
    _espera?.cancel();
    _espera = Timer(
      const Duration(milliseconds: 300),
      () => widget.onBuscar(texto.trim()),
    );
  }

  /// Limpia al instante, sin esperar el debounce.
  void _limpiar() {
    _espera?.cancel();
    _texto.clear();
    widget.onBuscar('');
  }

  Widget _chip(String texto, FiltroEmpleados valor) {
    final cs = Theme.of(context).colorScheme;
    final sel = widget.filtro == valor;
    return ChoiceChip(
      label: Text(texto),
      selected: sel,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: cs.primary,
      labelStyle: TextStyle(
        color: sel ? cs.onPrimary : cs.onSurfaceVariant,
        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(color: sel ? cs.primary : cs.outlineVariant),
      shape: const StadiumBorder(),
      onSelected: (_) => widget.onFiltro(valor),
    );
  }

  /// Chip de seguimiento con el color e ícono del estado (los mismos de la
  /// pastilla del listado) y su conteo en una burbuja.
  Widget _chipRrhh(FiltroRrhh valor) {
    final cs = Theme.of(context).colorScheme;
    final sel = widget.filtroRrhh == valor;
    final estado = valor.estado;
    final (color, icono) =
        estado == null
            ? (cs.primary, Icons.groups_outlined)
            : estiloEstadoRrhh(context, estado);
    final conteo = widget.conteosRrhh[valor] ?? 0;
    return ChoiceChip(
      avatar: Icon(icono, size: 17, color: color),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(valor.etiqueta),
          const SizedBox(width: 6),
          Container(
            constraints: const BoxConstraints(minWidth: 20),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: sel ? color : color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$conteo',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: sel ? cs.surface : color,
              ),
            ),
          ),
        ],
      ),
      selected: sel,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      backgroundColor: Colors.transparent,
      selectedColor: color.withValues(alpha: 0.16),
      labelStyle: TextStyle(
        color: sel ? color : cs.onSurfaceVariant,
        fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
      ),
      side: BorderSide(
        color: sel ? color : cs.outlineVariant,
        width: sel ? 1.6 : 1,
      ),
      shape: const StadiumBorder(),
      onSelected: (_) => widget.onFiltroRrhh?.call(valor),
    );
  }

  Widget _buscador(ColorScheme cs) {
    return TextField(
      controller: _texto,
      decoration: InputDecoration(
        hintText: 'Buscar empleado por nombre',
        prefixIcon: const Icon(Icons.search),
        // La X solo aparece con texto escrito.
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _texto,
          builder:
              (_, valor, __) =>
                  valor.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Limpiar búsqueda',
                        onPressed: _limpiar,
                      ),
        ),
        filled: true,
        fillColor: cs.surfaceContainerHigh,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: _alEscribir,
    );
  }

  /// Selector de sucursal (filtro local sobre la lista ya cargada).
  Widget _selectorSucursal(ColorScheme cs) {
    final valor =
        widget.sucursales.any((s) => s.$1 == widget.sucursal)
            ? widget.sucursal
            : null;
    return DropdownButtonFormField<String?>(
      key: ValueKey('sucursal-$valor-${widget.sucursales.length}'),
      value: valor,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.store_mall_directory_outlined, size: 20),
        filled: true,
        fillColor: cs.surfaceContainerHigh,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Todas las sucursales', overflow: TextOverflow.ellipsis),
        ),
        for (final (clave, nombre) in widget.sucursales)
          DropdownMenuItem<String?>(
            value: clave,
            child: Text(nombre, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => widget.onSucursal?.call(v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final conSucursal =
        widget.onSucursal != null && widget.sucursales.length > 1;
    final relacion = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PermissionWidget(
          buttonName: 'btnVerTodosEmpleados',
          child: _chip('Todos', FiltroEmpleados.todos),
        ),
        _chip('Activos', FiltroEmpleados.activos),
        PermissionWidget(
          buttonName: 'btnVerEmpleadosInactivos',
          child: _chip('Inactivos', FiltroEmpleados.inactivos),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        final ancho = c.maxWidth >= _anchoFilaUnica;
        // Mismo margen lateral que el listado (16 web/tablet, 12 móvil).
        final margen = ancho ? 16.0 : 12.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(margen, margen, margen, 0),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: FichaPaleta.fondoTarjeta(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ancho && (!conSucursal || c.maxWidth >= _anchoConSucursal))
                  Row(
                    children: [
                      Expanded(child: _buscador(cs)),
                      if (conSucursal) ...[
                        const SizedBox(width: 12),
                        SizedBox(width: 240, child: _selectorSucursal(cs)),
                      ],
                      const SizedBox(width: 16),
                      relacion,
                    ],
                  )
                else if (ancho) ...[
                  // Tablet: buscador y sucursal juntos; relación debajo.
                  Row(
                    children: [
                      Expanded(flex: 3, child: _buscador(cs)),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: _selectorSucursal(cs)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  relacion,
                ] else ...[
                  _buscador(cs),
                  if (conSucursal) ...[
                    const SizedBox(height: 10),
                    _selectorSucursal(cs),
                  ],
                  const SizedBox(height: 10),
                  relacion,
                ],
                if (widget.onFiltroRrhh != null)
                  PermissionWidget(
                    buttonName: 'btnFichaVerTodos',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Divider(
                          height: 20,
                          color: cs.outlineVariant.withValues(alpha: 0.6),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.fact_check_outlined,
                                  size: 18,
                                  color: cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Revisión RRHH',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            for (final f in FiltroRrhh.values) _chipRrhh(f),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
