/// Precio por tonelada en USD de una fila de la lista de precios.
///
/// En Bs: `precio × UTM ÷ TC`. UTM son las unidades por tonelada, así que
/// `precio × UTM` es el precio de la tonelada en Bs. Si la fila ya viene en USD
/// no hay TC que aplicar: `precio × UTM`.
///
/// Devuelve `null` cuando falta un dato (UTM o precio sin valor, TC ausente en
/// una fila en Bs, moneda desconocida): es mejor no mostrar cifra que una falsa.
double? precioToneladaUsd({
  required double precio,
  required double utm,
  required String? moneda,
  double? tipoCambio,
}) {
  if (precio <= 0 || utm <= 0) return null;
  return switch ((moneda ?? 'BS').trim().toUpperCase()) {
    'BS' || 'BOB' =>
      tipoCambio == null || tipoCambio <= 0 ? null : precio * utm / tipoCambio,
    'USD' || r'$US' || r'$' => precio * utm,
    _ => null,
  };
}
