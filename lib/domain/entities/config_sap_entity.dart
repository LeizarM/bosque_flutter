/// Un valor de la configuracion del cambio de tipo en SAP (tabla tpr_configSap,
/// clave y valor). Hoy hay dos: el ambiente de SAP donde se escribe
/// ([claveAmbiente]) y el campo del Service Layer que lleva el tipo
/// ([claveCampo]).
class ConfigSapEntity {
  /// Ambiente de SAP: PRUEBA o PRODUCCION.
  static const String claveAmbiente = 'tipoSapAmbiente';

  /// Campo del articulo en el Service Layer que lleva el tipo (p. ej. ShipType).
  static const String claveCampo = 'tipoSapCampo';

  static const String ambientePrueba = 'PRUEBA';
  static const String ambienteProduccion = 'PRODUCCION';

  final String clave;
  final String valor;
  final String descripcion;
  final BigInt audUsuario;
  final DateTime? audFecha;

  const ConfigSapEntity({
    required this.clave,
    required this.valor,
    required this.descripcion,
    required this.audUsuario,
    this.audFecha,
  });
}
