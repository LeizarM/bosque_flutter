import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/domain/entities/Ciudad_entity.dart';
import 'package:bosque_flutter/domain/entities/zona_entity.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_ciudad.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_pais.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/formulario_zona.dart';
import 'package:bosque_flutter/presentation/widgets/dependientes/shared/ficha_dialog_wrapper.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nacionalidad → ciudad → zona en cascada, cada uno con su botón "+" para
/// dar de alta un valor nuevo (p_abm_Pais / p_abm_Ciudad / p_abm_Zona validan
/// nombre y duplicados). El estado vive en el formulario padre.
class PaisCiudadZonaFields extends ConsumerWidget {
  const PaisCiudadZonaFields({
    super.key,
    required this.codPais,
    required this.codCiudad,
    required this.codZona,
    required this.codPersona,
    required this.onPaisChanged,
    required this.onCiudadChanged,
    required this.onZonaChanged,
  });

  final int? codPais;
  final int? codCiudad;
  final int? codZona;
  final int codPersona;

  /// Al cambiar el país el padre debe limpiar ciudad y zona; al cambiar la
  /// ciudad, la zona.
  final ValueChanged<int?> onPaisChanged;
  final ValueChanged<int?> onCiudadChanged;
  final ValueChanged<int?> onZonaChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paises = ref.watch(paisProvider).valueOrNull ?? const [];
    // Las del país elegido más las del país sede: lo resuelve SQL
    // (p_list_Ciudad 'F', parámetro codPaisSede).
    final ciudades =
        codPais == null
            ? <CiudadEntity>[]
            : ref.watch(ciudadFichaProvider(codPais!)).valueOrNull ??
                const <CiudadEntity>[];
    // La ciudad elegida puede no estar en la lista del país actual.
    final ciudadValida =
        ciudades.any((c) => c.codCiudad == codCiudad) ? codCiudad : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _conBoton(
          tooltip: 'Agregar País',
          onAgregar: () => _agregarPais(context, ref),
          campo: DropdownButtonFormField<int>(
            value: paises.any((p) => p.codPais == codPais) ? codPais : null,
            isExpanded: true,
            decoration: fichaInputDecoration('NACIONALIDAD'),
            items: [
              for (final p in paises)
                DropdownMenuItem(value: p.codPais, child: Text(p.pais)),
            ],
            onChanged: onPaisChanged,
            validator: (v) => v == null ? 'Seleccione la nacionalidad' : null,
          ),
        ),
        if (codPais != null) ...[
          const SizedBox(height: 12),
          _conBoton(
            tooltip: 'Agregar Ciudad',
            onAgregar: () => _agregarCiudad(context, ref),
            campo: DropdownButtonFormField<int>(
              value: ciudadValida,
              isExpanded: true,
              decoration: fichaInputDecoration('CIUDAD'),
              items: [
                for (final c in ciudades)
                  DropdownMenuItem(value: c.codCiudad, child: Text(c.ciudad)),
              ],
              onChanged: onCiudadChanged,
              validator: (v) => v == null ? 'Seleccione la ciudad' : null,
            ),
          ),
        ],
        if (ciudadValida != null) ...[
          const SizedBox(height: 12),
          _conBoton(
            tooltip: 'Agregar Zona',
            onAgregar: () => _agregarZona(context, ref, ciudadValida),
            campo: _zona(ref, ciudadValida),
          ),
        ],
      ],
    );
  }

  Widget _zona(WidgetRef ref, int codCiudad) {
    final zonas = ref.watch(zonaProvider(codCiudad)).valueOrNull ?? const [];
    final i = zonas.indexWhere((z) => z.codZona == codZona);
    final seleccionada = i < 0 ? null : zonas[i];
    return DropdownSearch<ZonaEntity>(
      selectedItem: seleccionada,
      items: zonas,
      itemAsString: (z) => z.zona,
      onChanged: (z) => onZonaChanged(z?.codZona),
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: fichaInputDecoration('ZONA'),
      ),
      validator: (z) => z == null ? 'Seleccione la zona' : null,
      popupProps: const PopupProps.menu(
        showSearchBox: true,
        searchFieldProps: TextFieldProps(
          decoration: InputDecoration(
            labelText: 'Buscar por nombre',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  Widget _conBoton({
    required Widget campo,
    required String tooltip,
    required VoidCallback onAgregar,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: campo),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: tooltip,
          onPressed: onAgregar,
        ),
      ],
    );
  }

  // Si el SP rechaza, cada formulario muestra el mensaje y no se cierra.
  Future<void> _agregarPais(BuildContext context, WidgetRef ref) {
    return showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            content: FormularioPais(
              title: 'Agregar País',
              isEditing: false,
              onSave: (pais) async {
                await ref.read(fichaTrabajadorRepositoryProvider).registrarPais(pais);
                ref.invalidate(paisProvider);
              },
              onCancel: () => Navigator.of(ctx).pop(),
            ),
          ),
    );
  }

  Future<void> _agregarCiudad(BuildContext context, WidgetRef ref) {
    return showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            content: FormularioCiudad(
              title: 'Agregar Ciudad',
              codPais: codPais!,
              isEditing: false,
              onSave: (ciudad) async {
                await ref
                    .read(fichaTrabajadorRepositoryProvider)
                    .registrarCiudad(ciudad);
                // Una ciudad nueva del país sede aparece también en las
                // listas de los demás países: se invalidan todas.
                ref.invalidate(ciudadProvider(ciudad.codPais));
                ref.invalidate(ciudadFichaProvider);
              },
              onCancel: () => Navigator.of(ctx).pop(),
            ),
          ),
    );
  }

  Future<void> _agregarZona(
    BuildContext context,
    WidgetRef ref,
    int codCiudad,
  ) {
    return showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            content: FormularioZona(
              title: 'Agregar Zona',
              codCiudad: codCiudad,
              codPersona: codPersona,
              isEditing: false,
              onSave: (zona) async {
                await ref.read(fichaTrabajadorRepositoryProvider).registrarZona(zona);
                ref.invalidate(zonaProvider(zona.codCiudad));
              },
              onCancel: () => Navigator.of(ctx).pop(),
            ),
          ),
    );
  }
}
