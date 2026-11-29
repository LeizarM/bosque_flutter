/// Filas y columnas de la bancarización (`p_list_BANCARIZACION`).
///
/// Los tres reportes tienen columnas distintas (16, 22 y 24), así que en vez de
/// tres entidades con un campo por columna hay un catálogo de columnas por
/// reporte y una fila genérica. Tabla, edición y Excel recorren el
/// mismo catálogo: agregar una columna es una línea aquí (y en el SP).
library;

/// Cómo se lee, se muestra, se edita y se exporta una columna.
enum BanTipoDato { texto, entero, decimal, fecha }

/// Una columna del SP. [titulo] es el encabezado del formato SIAT (el del
/// Excel). [editable] y [enExcel] son falsos solo para Nro y las columnas de
/// referencia a SAP y Control, que son internas.
class BanColumna {
  const BanColumna(
    this.campo,
    this.titulo,
    this.tipo, {
    this.editable = true,
    this.enExcel = true,
    this.ancho = 160,
  });

  /// Nombre del campo en el JSON del backend (camelCase del modelo Java).
  final String campo;
  final String titulo;
  final BanTipoDato tipo;
  final bool editable;
  final bool enExcel;
  final double ancho;
}

/// Los tres tipos de reporte del SP (`@Reporte`), cada uno con su hoja del
/// Excel y sus columnas en el orden del SP.
enum BanReporte {
  transacciones(1, 'Transacciones', 'Registro de transacciones'),
  ventas(2, 'Ventas', 'Bancarización ventas'),
  compras(3, 'Compras', 'Bancarización compras');

  const BanReporte(this.codigo, this.titulo, this.descripcion);

  /// `@Reporte` del SP.
  final int codigo;

  /// Nombre de la pestaña y de la hoja del Excel.
  final String titulo;
  final String descripcion;

  List<BanColumna> get columnas => switch (this) {
    BanReporte.transacciones => _transacciones,
    BanReporte.ventas => _ventas,
    BanReporte.compras => _compras,
  };

  List<BanColumna> get columnasExcel => [
    for (final c in columnas)
      if (c.enExcel) c,
  ];
}

const _nro = BanColumna(
  'nro',
  'N°',
  BanTipoDato.entero,
  editable: false,
  ancho: 80,
);

/// Registro de transacciones: 13 columnas SIAT y 3 de referencia.
const List<BanColumna> _transacciones = [
  _nro,
  BanColumna('tipoContrato', 'Tipo de contrato o acuerdo', BanTipoDato.texto),
  BanColumna('tipoTransaccion', 'Tipo transacción', BanTipoDato.texto),
  BanColumna(
    'objetoContrato',
    'Objeto contrato o acuerdo',
    BanTipoDato.texto,
    ancho: 260,
  ),
  BanColumna('nitProveedor', 'NIT/CI proveedor', BanTipoDato.texto),
  BanColumna('numContrato', 'Número contrato o acuerdo', BanTipoDato.texto),
  BanColumna(
    'fechaContrato',
    'Fecha de contrato o acuerdo',
    BanTipoDato.fecha,
    ancho: 130,
  ),
  BanColumna(
    'importeTotal',
    'Importe total del contrato o acuerdo',
    BanTipoDato.decimal,
  ),
  BanColumna('valorPermuta', 'Valor de la permuta', BanTipoDato.decimal),
  BanColumna(
    'cantidadCuotas',
    'Cantidad de cuotas',
    BanTipoDato.entero,
    ancho: 110,
  ),
  BanColumna(
    'importeAdelantado',
    'Importe adelantado o importe retenido',
    BanTipoDato.decimal,
  ),
  BanColumna('objetoPermuta', 'Objeto permuta', BanTipoDato.texto, ancho: 220),
  BanColumna('montoAcumulado', 'Monto acumulado', BanTipoDato.decimal),
  BanColumna(
    'refTipo',
    'Ref. tipo',
    BanTipoDato.texto,
    editable: false,
    enExcel: false,
    ancho: 100,
  ),
  BanColumna(
    'refDocNum',
    'Ref. documento SAP',
    BanTipoDato.entero,
    editable: false,
    enExcel: false,
    ancho: 130,
  ),
  BanColumna(
    'refSocio',
    'Ref. socio',
    BanTipoDato.texto,
    editable: false,
    enExcel: false,
    ancho: 240,
  ),
];

/// Bancarización de ventas: 19 columnas SIAT y 3 internas.
const List<BanColumna> _ventas = [
  _nro,
  BanColumna(
    'tipoTransaccion',
    'Tipo de transacción',
    BanTipoDato.entero,
    ancho: 120,
  ),
  BanColumna('formaPago', 'Forma de pago', BanTipoDato.entero, ancho: 110),
  BanColumna('nitCliente', 'NIT / CI cliente', BanTipoDato.texto),
  BanColumna('complemento', 'Complemento', BanTipoDato.texto, ancho: 110),
  BanColumna(
    'razonSocial',
    'Nombre o razón social',
    BanTipoDato.texto,
    ancho: 260,
  ),
  BanColumna(
    'codAutorizacion',
    'Código de autorización',
    BanTipoDato.texto,
    ancho: 220,
  ),
  BanColumna('numFactura', 'Número de la factura', BanTipoDato.texto),
  BanColumna(
    'tipoDocRespaldo',
    'Tipo de documento de respaldo',
    BanTipoDato.entero,
  ),
  BanColumna(
    'numDocRespaldo',
    'Número de documento de respaldo',
    BanTipoDato.texto,
  ),
  BanColumna(
    'fechaFactura',
    'Fecha de la factura o documento de respaldo',
    BanTipoDato.fecha,
    ancho: 130,
  ),
  BanColumna(
    'montoFacturado',
    'Monto facturado venta (Bs)',
    BanTipoDato.decimal,
  ),
  BanColumna('numContrato', 'Número de contrato o acuerdo', BanTipoDato.texto),
  BanColumna('tipoDocPago', 'Tipo de documento de pago', BanTipoDato.entero),
  BanColumna(
    'fechaDocPago',
    'Fecha del documento de pago',
    BanTipoDato.fecha,
    ancho: 130,
  ),
  BanColumna(
    'cuentaAbono',
    'Número de cuenta del proveedor/vendedor (abono)',
    BanTipoDato.texto,
    ancho: 200,
  ),
  BanColumna(
    'nitEntidadAbono',
    'NIT de la entidad financiera de abono',
    BanTipoDato.texto,
  ),
  BanColumna(
    'numTransaccion',
    'Número de transacción o número de operación del pago abonado',
    BanTipoDato.texto,
    ancho: 200,
  ),
  BanColumna('montoPercibido', 'Monto percibido', BanTipoDato.decimal),
  BanColumna(
    'refCobroSAP',
    'Ref. cobro SAP',
    BanTipoDato.entero,
    editable: false,
    enExcel: false,
    ancho: 120,
  ),
  BanColumna(
    'refFacturaSAP',
    'Ref. factura SAP',
    BanTipoDato.entero,
    editable: false,
    enExcel: false,
    ancho: 120,
  ),
  BanColumna(
    'control',
    'Control',
    BanTipoDato.texto,
    editable: false,
    enExcel: false,
    ancho: 260,
  ),
];

/// Bancarización de compras: 21 columnas SIAT y 3 internas.
const List<BanColumna> _compras = [
  _nro,
  BanColumna(
    'tipoTransaccion',
    'Tipo de transacción',
    BanTipoDato.entero,
    ancho: 120,
  ),
  BanColumna('formaPago', 'Forma de pago', BanTipoDato.entero, ancho: 110),
  BanColumna('nitProveedor', 'NIT/CI proveedor', BanTipoDato.texto),
  BanColumna('complemento', 'Complemento', BanTipoDato.texto, ancho: 110),
  BanColumna(
    'razonSocial',
    'Razón social proveedor',
    BanTipoDato.texto,
    ancho: 260,
  ),
  BanColumna(
    'codAutorizacion',
    'Código de autorización',
    BanTipoDato.texto,
    ancho: 220,
  ),
  BanColumna('numFactura', 'Número factura', BanTipoDato.texto),
  BanColumna(
    'tipoDocRespaldo',
    'Tipo de documento de respaldo',
    BanTipoDato.entero,
  ),
  BanColumna(
    'numDocRespaldo',
    'Número de documento de respaldo',
    BanTipoDato.texto,
  ),
  BanColumna(
    'fechaFactura',
    'Fecha de la factura o documento de respaldo',
    BanTipoDato.fecha,
    ancho: 130,
  ),
  BanColumna(
    'montoFacturado',
    'Monto facturado compra (Bs)',
    BanTipoDato.decimal,
  ),
  BanColumna('numContrato', 'Número de contrato o acuerdo', BanTipoDato.texto),
  BanColumna('tipoDocPago', 'Tipo de documento de pago', BanTipoDato.entero),
  BanColumna(
    'fechaDocPago',
    'Fecha del documento de la transacción financiera',
    BanTipoDato.fecha,
    ancho: 130,
  ),
  BanColumna(
    'cuentaDebito',
    'Número de cuenta del comprador (débito)',
    BanTipoDato.texto,
    ancho: 200,
  ),
  BanColumna(
    'cuentaAbono',
    'Número de cuenta del proveedor/vendedor (abono)',
    BanTipoDato.texto,
    ancho: 200,
  ),
  BanColumna(
    'nitEntidadDebito',
    'NIT de la entidad financiera de débito',
    BanTipoDato.texto,
  ),
  BanColumna(
    'nitEntidadAbono',
    'NIT de la entidad financiera de abono',
    BanTipoDato.texto,
  ),
  BanColumna(
    'numTransaccion',
    'Número de transacción o número de operación del pago abonado',
    BanTipoDato.texto,
    ancho: 200,
  ),
  BanColumna('montoPagado', 'Monto pagado', BanTipoDato.decimal),
  BanColumna(
    'refPagoSAP',
    'Ref. pago SAP',
    BanTipoDato.entero,
    editable: false,
    enExcel: false,
    ancho: 120,
  ),
  BanColumna(
    'refFacturaSAP',
    'Ref. factura SAP',
    BanTipoDato.entero,
    editable: false,
    enExcel: false,
    ancho: 120,
  ),
  BanColumna(
    'control',
    'Control',
    BanTipoDato.texto,
    editable: false,
    enExcel: false,
    ancho: 260,
  ),
];

/// Una fila de un reporte: los valores actuales (con lo que se corrigió en
/// pantalla) y los que llegaron del SP. Los valores ya vienen tipados según
/// [BanColumna.tipo]: `String`, `int`, `double` o `DateTime` (solo el día).
class BanFilaEntity {
  const BanFilaEntity({
    required this.indice,
    required this.valores,
    required this.originales,
  });

  /// Posición de la fila en la respuesta del SP: su identidad mientras dure la
  /// consulta, aunque la tabla esté filtrada u ordenada.
  final int indice;
  final Map<String, Object?> valores;
  final Map<String, Object?> originales;

  Object? valor(String campo) => valores[campo];

  /// Si el usuario cambió [campo] respecto de lo que trajo el SP.
  bool editado(String campo) => valores[campo] != originales[campo];

  bool get tieneEdiciones => valores.keys.any(editado);

  /// La fila con [campo] en [valor]; las demás columnas quedan igual.
  BanFilaEntity conValor(String campo, Object? valor) => BanFilaEntity(
    indice: indice,
    valores: {...valores, campo: valor},
    originales: originales,
  );

  /// La fila como llegó del SP.
  BanFilaEntity restaurada() => BanFilaEntity(
    indice: indice,
    valores: {...originales},
    originales: originales,
  );
}
