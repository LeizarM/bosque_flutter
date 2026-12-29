import 'package:bosque_flutter/core/state/venta_pedido_provider.dart';
import 'package:bosque_flutter/core/ui/aviso.dart';
import 'package:bosque_flutter/core/ui/visor_pdf.dart';
import 'package:bosque_flutter/domain/entities/venta_articulo_entity.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Colores de empresa: los mismos del catálogo (IPX azul, ESP violeta, PRODUCTIVA verde).
Color colorEmpresa(int codEmpresa) => switch (codEmpresa) {
  1 => const Color(0xFF1565C0),
  codEmpresaManual => const Color(0xFF00796B),
  _ => const Color(0xFF7B1FA2),
};

/// El Alto se trata como La Paz, igual que en el backend.
int ciudadVenta(int codCiudad) => codCiudad == 3 ? 1 : codCiudad;

/// Desde este ancho la pantalla se arma en dos columnas (escritorio y web).
const double anchoEscritorio = 900;

/// Empresa del catálogo (`db`) → código de empresa del backend, y al revés.
/// Solo IPX y ESP tienen stock y pedidos.
const Map<String, int> codEmpresaPorDb = {'IPX': 1, 'ESP': 5};

/// "L3" si es una lista exacta; "L3.4" si el precio cae entre la 3 y la 4.
String etiquetaLista(double lista) {
  if (lista == 0) return 'Manual';
  if (lista == lista.roundToDouble()) return 'L${lista.toInt()}';
  final t = lista.toStringAsFixed(2);
  return 'L${t.endsWith('0') ? t.substring(0, t.length - 1) : t}';
}

String nombreEmpresa(int codEmpresa) => switch (codEmpresa) {
  1 => 'IPX',
  5 => 'ESP',
  codEmpresaManual => 'PRODPAP',
  _ => 'Empresa $codEmpresa',
};

String nombreTipoDoc(String tipoDoc) =>
    tipoDoc == 'OF' ? 'Oferta de venta' : 'Orden de venta';

String nombreEstado(String estado) => switch (estado) {
  'BOR' => 'Borrador',
  'PEN' => 'Sin enviar',
  'ENV' => 'Enviado a SAP',
  'ERR' => 'Con error',
  _ => estado,
};

/// Baja el PDF de la oferta y lo muestra (imprimir o compartir al cliente).
Future<void> verPdfOferta(
  BuildContext context,
  WidgetRef ref,
  BigInt idPedido,
  int? docNumSap,
) async {
  try {
    final bytes = await ref
        .read(ventaPedidoRepositoryProvider)
        .pdfOferta(idPedido);
    if (!context.mounted) return;
    await mostrarPdf(
      context,
      bytes: bytes,
      titulo: 'Oferta de venta ${docNumSap ?? ''}'.trim(),
      nombreArchivo: 'oferta-${docNumSap ?? idPedido}.pdf',
    );
  } catch (e) {
    if (context.mounted) {
      mostrarAviso(context, textoParaUsuario(e), tono: TonoAviso.error);
    }
  }
}
