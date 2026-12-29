import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/domain/entities/ciudad_venta_entity.dart';
import 'package:bosque_flutter/domain/entities/login_entity.dart';
import 'package:bosque_flutter/domain/entities/venta_vinculo_entity.dart';
import 'package:bosque_flutter/domain/repositories/venta_pedido_repository.dart';
import 'package:bosque_flutter/presentation/screens/ventas/ejecutivo_comercial_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Falso implements VentaPedidoRepository {
  final List<VentaVinculoEntity> tabla;
  final guardados = <Map<String, int?>>[];
  final borrados = <int>[];
  _Falso(this.tabla);

  @override
  Future<List<VentaVinculoEntity>> vinculos() async => List.of(tabla);

  @override
  Future<List<VentaVinculoEntity>> vendedores() async => const [
    VentaVinculoEntity(
      idVendedor: 7,
      nomVenSAP: 'Perez Juan',
      codVenIMPEXPAP: 7,
    ),
  ];

  @override
  Future<void> guardarVinculo({
    int? idVU,
    int? codUsuario,
    required int idVendedor,
    required int codCiudad,
  }) async => guardados.add({
    'idVU': idVU,
    'codUsuario': codUsuario,
    'idVendedor': idVendedor,
    'codCiudad': codCiudad,
  });

  @override
  Future<void> eliminarVinculo(int idVU) async => borrados.add(idVU);

  @override
  noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

LoginEntity _usuario() => LoginEntity(
  token: '',
  bearer: '',
  nombreCompleto: 'ANEIVA, NICOLAS',
  cargo: '',
  tipoUsuario: 'user',
  codUsuario: 42,
  codEmpleado: 1,
  codEmpresa: 1,
  codCiudad: 1,
  login: 'nianeiva',
  versionApp: '',
  codSucursal: 1,
  esAutorizador: '',
  estado: '',
  audUsuarioI: 0,
  nombreSucursal: '',
  nombreCiudad: '',
  nombreEmpresa: '',
  npassword: '',
  password: '',
  password2: '',
);

Future<_Falso> _montar(WidgetTester t, List<VentaVinculoEntity> tabla) async {
  t.view.physicalSize = const Size(900, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Falso(tabla);
  await t.pumpWidget(
    ProviderScope(
      overrides: [ventaPedidoRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EjecutivoComercialPanel(
              usuario: _usuario(),
              ciudades: const [
                CiudadVentaEntity(codCiudad: 1, ciudad: 'La Paz'),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('sin vínculo ofrece hacerlo ejecutivo y guarda un alta', (
    t,
  ) async {
    final repo = await _montar(t, const []);
    expect(find.text('Permitir ofertas y órdenes de venta'), findsOneWidget);

    await t.tap(find.text('Permitir ofertas y órdenes de venta'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pump();
    expect(repo.guardados, isEmpty); // falta vendedor y ciudad
    expect(find.text('Elige el vendedor y la ciudad.'), findsOneWidget);
  });

  testWidgets('con vínculo muestra vendedor y ciudad, y quita', (t) async {
    final repo = await _montar(t, const [
      VentaVinculoEntity(
        idVU: 3,
        codUsuario: 42,
        login: 'nianeiva',
        idVendedor: 7,
        nomVenSAP: 'Perez Juan',
        codCiudad: 1,
        nomCiudad: 'La Paz',
        codVenIMPEXPAP: 7,
      ),
    ]);
    expect(find.text('Perez Juan'), findsOneWidget);
    expect(find.text('La Paz'), findsOneWidget);
    expect(find.text('IPX 7  ·  ESP sin código  ·  PRODPAP sin código'), findsOneWidget);

    await t.tap(find.text('Quitar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Quitar').last);
    await t.pumpAndSettle();
    expect(repo.borrados, [3]);
  });
}
