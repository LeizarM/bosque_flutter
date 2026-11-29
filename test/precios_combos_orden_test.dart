import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bosque_flutter/core/state/precios_provider.dart';
import 'package:bosque_flutter/data/models/grupo_familia_sap_model.dart';
import 'package:bosque_flutter/data/models/proveedor_ext_sap_model.dart';
import 'package:bosque_flutter/data/models/rango_gramaje_model.dart';
import 'package:bosque_flutter/data/models/tipo_producto_model.dart';
import 'package:bosque_flutter/presentation/widgets/precios/filtros_familias.dart';

/// Los combos del filtro de la pantalla Familias listan sus opciones en orden
/// alfabetico (natural) aunque la base las entregue en otro, con "Todos" primero.

ProveedorExtSapModel _prov(int id, String nombre) =>
    ProveedorExtSapModel.fromJson({
      'idProveedorSap': id,
      'codProvExtSap': '$id',
      'proveedorExtSap': nombre,
      'audUsuario': 1,
    });

GrupoFamiliaSapModel _grupo(int id, String nombre) =>
    GrupoFamiliaSapModel.fromJson({
      'idGrpFamiliaSap': id,
      'grpFam': nombre,
      'alias': nombre.toUpperCase(),
      'codGrpFamSap': '$id',
      'codGrpFamSapEpp': '$id',
      'codGrpFamSapProdPap': '$id',
    });

Future<List<String>> _opcionesDe(WidgetTester tester, String etiqueta) async {
  final combo = tester.widget<DropdownMenu<BigInt?>>(
    find.byWidgetPredicate(
      (w) =>
          w is DropdownMenu<BigInt?> &&
          w.label is Text &&
          (w.label! as Text).data == etiqueta,
    ),
  );
  return [for (final e in combo.dropdownMenuEntries) e.label];
}

void main() {
  testWidgets(
    'Familias: proveedor, grupo, tipo y rango salen en orden alfabetico',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            proveedoresSapComboProvider.overrideWith(
              (ref) async =>
                  [
                    _prov(1, 'suzano'),
                    _prov(2, 'Zhejiang'),
                    _prov(3, 'Ásia Pulp'),
                    _prov(4, 'Henkel'),
                  ].map((m) => m.toEntity()).toList(),
            ),
            gruposFamiliaSapProvider.overrideWith(
              (ref) async =>
                  [
                    _grupo(1, 'Papel Bond Blanco'),
                    _grupo(2, 'Couche'),
                    _grupo(3, 'Adhesivos'),
                  ].map((m) => m.toEntity()).toList(),
            ),
            tiposProductoProvider.overrideWith(
              (ref) async => [
                for (final (i, t)
                    in [
                      'PESADO',
                      'MEDIANO B',
                      'LIVIANO',
                      'MEDIANO',
                      'MEDIANO A',
                    ].indexed)
                  TipoProductoModel.fromJson({
                    'idTipo': i + 1,
                    'tipo': t,
                    'estado': 1,
                  }).toEntity(),
              ],
            ),
            rangosGramajeComboProvider.overrideWith(
              (ref) async => [
                for (final (i, r)
                    in [(100.0, 120.0), (50.0, 57.0), (57.0, 90.0)].indexed)
                  RangoGramajeModel.fromJson({
                    'idRangoGram': i + 1,
                    'min': r.$1,
                    'max': r.$2,
                  }).toEntity(),
              ],
            ),
            presentacionesProvider.overrideWith((ref) async => []),
            coloresProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FiltrosFamilias(
                  filtro: filtroFamiliasInicial,
                  onFiltro: (_) {},
                  busqueda: '',
                  onBusqueda: (_) {},
                  compacto: false,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(await _opcionesDe(tester, 'Proveedor SAP'), [
        'Todos',
        'Ásia Pulp',
        'Henkel',
        'suzano',
        'Zhejiang',
      ]);
      expect(await _opcionesDe(tester, 'Grupo de familia SAP'), [
        'Todos',
        'Adhesivos',
        'Couche',
        'Papel Bond Blanco',
      ]);
      expect(await _opcionesDe(tester, 'Tipo'), [
        'Todos',
        'LIVIANO',
        'MEDIANO',
        'MEDIANO A',
        'MEDIANO B',
        'PESADO',
      ]);
      // Natural: 50 antes que 57 y que 100 (y no "100" antes que "50").
      expect(
        (await _opcionesDe(
          tester,
          'Rango de gramaje',
        )).map((s) => s.split(' ').first),
        ['Todos', '50', '57', '100'],
      );
    },
  );
}
