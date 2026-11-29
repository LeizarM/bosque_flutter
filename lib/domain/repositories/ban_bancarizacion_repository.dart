import 'package:bosque_flutter/domain/entities/ban_fila_entity.dart';

/// Bases de SAP Business One con bancarización. Es la misma lista cerrada que
/// valida el backend (`BanCatalogo.BASES`).
const List<String> kBanBases = ['IMPEXPAP', 'ESPPAPEL', 'AXA'];

/// Lo que se consulta: una base de SAP y un mes.
typedef BanConsulta = ({String baseDatos, int anio, int mes});

/// Bancarización del mes contra `/bancarizacion`. Solo lectura: las
/// correcciones de la pantalla no vuelven al servidor, viajan en el Excel.
abstract class BanBancarizacionRepository {
  /// Las filas de [reporte] para [consulta], en el orden del SP. Vacía si el
  /// mes no tiene movimientos (204).
  Future<List<BanFilaEntity>> listar(BanReporte reporte, BanConsulta consulta);
}
