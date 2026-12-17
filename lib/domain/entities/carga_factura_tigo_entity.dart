// Carga del Excel de Tigo: resultado de la subida y, cuando el formato no se
// reconoce solo, las hojas y columnas del archivo para elegirlas a mano.

/// Dato que se puede asignar a una columna del Excel. `clave` es el nombre
/// que espera el backend (enum `LectorFacturaTigo.Campo`).
class CampoFacturaTigo {
  final String clave;
  final String etiqueta;
  final bool requerido;

  /// Cómo se ve el dato en el archivo, para reconocer la columna.
  final String ayuda;

  const CampoFacturaTigo(
    this.clave,
    this.etiqueta, {
    this.requerido = false,
    this.ayuda = '',
  });

  static const contrato = CampoFacturaTigo(
    'CONTRATO',
    'N° de contrato',
    requerido: true,
    ayuda: 'El mismo número en todas las filas, ej. 9268908',
  );
  static const cuenta = CampoFacturaTigo(
    'CUENTA',
    'N° de línea',
    requerido: true,
    ayuda: 'El número de celular, ej. 78888231',
  );
  static const periodo = CampoFacturaTigo(
    'PERIODO',
    'Mes cobrado',
    requerido: true,
    ayuda: 'El mes de la factura, ej. 2026-10',
  );
  static const monto = CampoFacturaTigo(
    'MONTO',
    'Monto cobrado (Bs)',
    requerido: true,
    ayuda: 'Lo que se cobra por cada línea, ej. 80.00',
  );
  static const factura = CampoFacturaTigo(
    'FACTURA',
    'N° de factura',
    ayuda: 'Ej. FCM - IA - 2768374',
  );
  static const tipoServicio = CampoFacturaTigo(
    'TIPO_SERVICIO',
    'Tipo de servicio',
    ayuda: 'Ej. Móvil',
  );
  static const plan = CampoFacturaTigo(
    'PLAN',
    'Plan',
    ayuda: 'El nombre del plan contratado',
  );

  static const todos = [
    contrato,
    cuenta,
    periodo,
    monto,
    factura,
    tipoServicio,
    plan,
  ];
}

class ColumnaExcelTigoEntity {
  final int indice;
  final String encabezado;
  final List<String> muestras;

  const ColumnaExcelTigoEntity({
    required this.indice,
    required this.encabezado,
    required this.muestras,
  });
}

class HojaExcelTigoEntity {
  final String nombre;
  final bool oculta;

  /// Fila del encabezado, 0-based (la que usó el backend).
  final int filaEncabezado;
  final List<ColumnaExcelTigoEntity> columnas;

  /// Lo que el backend alcanzó a reconocer: clave de campo → índice de columna.
  final Map<String, int> propuesta;

  const HojaExcelTigoEntity({
    required this.nombre,
    required this.oculta,
    required this.filaEncabezado,
    required this.columnas,
    required this.propuesta,
  });
}

/// Columnas elegidas por el usuario.
class MapeoExcelTigoEntity {
  final String hoja;
  final int filaEncabezado;
  final Map<String, int> columnas;

  const MapeoExcelTigoEntity({
    required this.hoja,
    required this.filaEncabezado,
    required this.columnas,
  });
}

class ResultadoCargaFacturaTigoEntity {
  final bool ok;

  /// Mensaje del backend/SP, para mostrar tal cual.
  final String mensaje;

  /// `FORMATO_NO_RECONOCIDO` cuando hay que elegir las columnas a mano.
  final String codigo;

  /// Hojas del archivo (vacío si no se pudo abrir o no hay nada que mapear).
  final List<HojaExcelTigoEntity> analisis;

  const ResultadoCargaFacturaTigoEntity({
    required this.ok,
    required this.mensaje,
    this.codigo = '',
    this.analisis = const [],
  });

  bool get formatoNoReconocido => codigo == 'FORMATO_NO_RECONOCIDO';
}
