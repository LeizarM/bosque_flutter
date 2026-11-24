import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/domain/entities/empleado_entity.dart';
import 'package:bosque_flutter/domain/entities/ficha_completitud_entity.dart';
import 'package:bosque_flutter/presentation/screens/ficha-trabajador/dependiente_screen.dart';
import 'package:bosque_flutter/presentation/screens/ficha-trabajador/empleado_informacion_screen.dart';
// La campana de documentos pendientes se muestra en el Dashboard; se conserva
// comentada (UI-3).
// import 'package:bosque_flutter/presentation/widgets/dependientes/empleados/documentos_pendientes.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/empleados/empleados_filtros.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/empleados/empleados_listado.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/empleados/reportes_dependientes_menu.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_seccion_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lista de empleados de la Ficha Trabajador: búsqueda, filtro por estado,
/// acceso a la ficha y a las referencias de cada uno, y bandeja de documentos
/// pendientes de aprobación.
class EmpleadosDependientesView extends ConsumerStatefulWidget {
  const EmpleadosDependientesView({super.key});

  @override
  ConsumerState<EmpleadosDependientesView> createState() =>
      _EmpleadosDependientesViewState();
}

class _EmpleadosDependientesViewState
    extends ConsumerState<EmpleadosDependientesView> {
  String _busqueda = '';
  FiltroEmpleados _filtro = FiltroEmpleados.activos;
  FiltroRrhh _filtroRrhh = FiltroRrhh.todos;

  /// Clave de sucursal elegida (`SUCURSAL|EMPRESA`, filtro local); null = todas.
  String? _sucursal;

  @override
  void initState() {
    super.initState();
    // Al entrar se descarta la lista y las fotos que hayan quedado en caché.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _invalidar();
    });
  }

  void _invalidar() {
    ref.invalidate(empleadosDependientesProvider);
    ref.invalidate(documentosPendientesProvider);
    ref.invalidate(fichaResumenRrhhProvider);
    ref.read(imageVersionProvider.notifier).state++;
  }

  /// Recarga y espera a que llegue la lista (sin esperas fijas).
  Future<void> _refrescar() async {
    _invalidar();
    final yo = ref.read(userProvider)?.codEmpleado;
    if (yo == null) return;
    try {
      await ref.read(empleadosDependientesProvider(yo).future);
    } catch (_) {
      // El error lo muestra el cuerpo de la pantalla.
    }
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    // Al volver pudo haber cambiado la foto, el estado o las referencias.
    if (mounted) _invalidar();
  }

  /// Clave única de sucursal a partir de los nombres que devuelve
  /// p_list_Empleado 'X' (`Sucursal` y `Empresa`). Evita depender de
  /// `codSucursal`, que ese SP no selecciona.
  static String _claveSucursal(EmpleadoEntity e) {
    final suc = e.sucursal.nombre.trim().toUpperCase();
    if (suc.isEmpty) return '';
    final emp = e.empresa.nombre.trim().toUpperCase();
    return '$suc|$emp';
  }

  bool _admiteEstado(EmpleadoEntity e) {
    final activo = e.relEmpEmpr.esActivo == 1;
    if (_filtro == FiltroEmpleados.activos && !activo) return false;
    if (_filtro == FiltroEmpleados.inactivos && activo) return false;
    return true;
  }

  /// Búsqueda por nombre + sucursal sobre la lista ya filtrada por estado.
  /// El orden (el usuario que mira primero) lo pone p_list_Empleado 'X'.
  List<EmpleadoEntity> _filtrar(
    List<EmpleadoEntity> empleados,
    String? sucursalActiva,
  ) {
    final texto = _busqueda.toLowerCase();
    return empleados.where((e) {
      if (sucursalActiva != null && _claveSucursal(e) != sucursalActiva) {
        return false;
      }
      return texto.isEmpty ||
          (e.persona.datoPersona ?? '').toLowerCase().contains(texto);
    }).toList();
  }

  /// Sucursales con empleados en el estado seleccionado, sin repetir,
  /// ordenadas alfabéticamente y con el conteo (como en Agenda Telefónica).
  /// Si dos sucursales de empresas distintas se llaman igual, agrega empresa.
  static List<(String, String)> _sucursales(List<EmpleadoEntity> empleados) {
    final porClave = <String, (EmpleadoEntity, int)>{};
    for (final e in empleados) {
      final clave = _claveSucursal(e);
      if (clave.isEmpty) continue;
      final previo = porClave[clave];
      porClave[clave] = (previo?.$1 ?? e, (previo?.$2 ?? 0) + 1);
    }
    String nombre(EmpleadoEntity e) => e.sucursal.nombre.trim().toUpperCase();
    String empresa(EmpleadoEntity e) => e.empresa.nombre.trim();
    final repetidos = <String, int>{};
    for (final (e, _) in porClave.values) {
      repetidos.update(nombre(e), (n) => n + 1, ifAbsent: () => 1);
    }
    final lista = [
      for (final MapEntry(key: clave, value: (e, total)) in porClave.entries)
        (
          clave,
          '${repetidos[nombre(e)]! > 1 && empresa(e).isNotEmpty ? '${nombre(e)} · ${empresa(e)}' : nombre(e)} ($total)',
        ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return lista;
  }

  /// Filtro de seguimiento de RRHH. El resumen solo trae empleados activos:
  /// con un filtro distinto de "Todos", el que no está en él no entra.
  List<EmpleadoEntity> _filtrarRrhh(
    List<EmpleadoEntity> empleados,
    Map<int, FichaResumenRrhhEntity> resumen,
  ) {
    if (_filtroRrhh == FiltroRrhh.todos) return empleados;
    return empleados.where((e) {
      final r = resumen[e.codEmpleado];
      return r != null && _filtroRrhh.admite(r.estadoRrhh);
    }).toList();
  }

  /// Cantidad por filtro de RRHH sobre la lista ya filtrada por estado y
  /// búsqueda, para que los números coincidan con lo que se verá.
  Map<FiltroRrhh, int> _conteosRrhh(
    List<EmpleadoEntity> empleados,
    Map<int, FichaResumenRrhhEntity> resumen,
  ) {
    final conteos = {for (final f in FiltroRrhh.values) f: 0};
    conteos[FiltroRrhh.todos] = empleados.length;
    for (final e in empleados) {
      final r = resumen[e.codEmpleado];
      if (r == null) continue;
      for (final f in FiltroRrhh.values) {
        if (f != FiltroRrhh.todos && f.admite(r.estadoRrhh)) {
          conteos[f] = conteos[f]! + 1;
        }
      }
    }
    return conteos;
  }

  @override
  Widget build(BuildContext context) {
    final yo = ref.watch(userProvider)?.codEmpleado;
    final AsyncValue<List<EmpleadoEntity>> empleados =
        yo == null
            ? const AsyncValue.loading()
            : ref.watch(empleadosDependientesProvider(yo));
    // Vacío sin btnFichaVerTodos (no llama al endpoint) o si falla: la lista
    // de empleados no depende del tablero.
    final resumen =
        ref.watch(fichaResumenRrhhProvider).valueOrNull ??
        const <int, FichaResumenRrhhEntity>{};
    final cargados = empleados.valueOrNull ?? const <EmpleadoEntity>[];
    final porEstado = cargados.where(_admiteEstado).toList();
    final sucursales = _sucursales(porEstado);
    final sucursalActiva =
        sucursales.any((s) => s.$1 == _sucursal) ? _sucursal : null;
    // Sucursal, estado y búsqueda antes de RRHH: los conteos de los chips
    // reflejan la sucursal elegida.
    final base = _filtrar(porEstado, sucursalActiva);
    return Scaffold(
      backgroundColor: FichaPaleta.fondoPagina(context),
      appBar: AppBar(
        title: const Text('Lista de Empleados'),
        centerTitle: true,
        actions: [
          // Las notificaciones de documentos pendientes están en el Dashboard.
          // const DocumentosPendientesBoton(),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refrescar',
            onPressed: _refrescar,
          ),
          // Reportes globales de dependientes (btnRptDepXEDAD).
          const ReportesDependientesMenu(),
        ],
      ),
      body: Column(
        children: [
          EmpleadosFiltros(
            filtro: _filtro,
            onFiltro: (f) => setState(() => _filtro = f),
            onBuscar: (t) => setState(() => _busqueda = t),
            filtroRrhh: _filtroRrhh,
            onFiltroRrhh: (f) => setState(() => _filtroRrhh = f),
            conteosRrhh: _conteosRrhh(base, resumen),
            sucursales: sucursales,
            sucursal: sucursalActiva,
            onSucursal: (s) => setState(() => _sucursal = s),
          ),
          Expanded(
            child: empleados.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => MensajeError(error: e, onReintentar: _refrescar),
              data: (_) {
                final lista = _filtrarRrhh(base, resumen);
                if (lista.isEmpty) return const _SinEmpleados();
                return EmpleadosListado(
                  empleados: lista,
                  resumenRrhh: resumen,
                  codEmpleadoUsuario: yo,
                  onRefrescar: _refrescar,
                  onVerDetalles:
                      (cod) => _abrir(InfoEmpleadoScreen(codEmpleado: cod)),
                  onVerReferencias:
                      (cod) => _abrir(DependienteScreen(codEmpleado: cod)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SinEmpleados extends StatelessWidget {
  const _SinEmpleados();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: FichaVacio(
        texto:
            'No hay empleados para mostrar.\nPruebe con otro nombre o filtro.',
        icono: Icons.group_off_outlined,
      ),
    );
  }
}
