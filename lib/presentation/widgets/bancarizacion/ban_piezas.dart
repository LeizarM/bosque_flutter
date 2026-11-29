/// Piezas del módulo Bancarización: encabezado de pantalla y la vista de error
/// de una carga, con el mismo criterio que Horas Extras (403 como «No tienes
/// permiso», el texto del servidor sin tocar y lo técnico con `MensajeError`).
library;

import 'package:flutter/material.dart';

import 'package:bosque_flutter/core/ui/estados_vista.dart';
import 'package:bosque_flutter/core/ui/mensajes_usuario.dart';
import 'package:bosque_flutter/core/ui/piezas_bosque.dart';
import 'package:bosque_flutter/core/ui/tokens_bosque.dart';
import 'package:bosque_flutter/domain/repositories/ban_errores.dart';

/// Bajo este ancho el encabezado y la barra de parámetros se apilan.
const double banAnchoCompacto = 760;

/// Encabezado de pantalla: ceja del módulo, título y detalle.
class EncabezadoBan extends StatelessWidget {
  const EncabezadoBan({super.key, required this.titulo, this.detalle});

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final compacto = c.maxWidth < banAnchoCompacto;
      final cs = Theme.of(context).colorScheme;
      final t = Theme.of(context).textTheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Contabilidad',
            style: t.labelLarge?.copyWith(
              color: cs.primary,
              fontWeight: Peso.titulo,
            ),
          ),
          const SizedBox(height: Esp.xs),
          Semantics(
            header: true,
            child: Text(
              titulo,
              style: (compacto ? t.titleLarge : t.headlineSmall)?.copyWith(
                fontWeight: Peso.titulo,
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (detalle != null && !compacto) ...[
            const SizedBox(height: Esp.xs),
            Text(
              detalle!,
              style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      );
    },
  );
}

/// El texto de un error para un aviso: el del servidor tal cual si es del
/// módulo, lo técnico traducido.
String textoErrorBan(Object e) => switch (e) {
  SinPermisoBan() => 'No tienes permiso para esta pantalla.',
  ErrorBan(:final mensaje) => mensaje,
  StateError(:final message) => message,
  _ => textoParaUsuario(e),
};

/// La vista de error de una carga.
Widget vistaErrorBan(Object error, {VoidCallback? reintentar}) =>
    switch (error) {
      SinPermisoBan() => const MensajeVacio(
        icono: Icons.lock_outline,
        titulo: 'No tienes permiso',
        detalle: 'Pide a tu administrador que te habilite esta pantalla.',
      ),
      ErrorBan(:final mensaje) => MensajeVacio(
        icono: Icons.rule_outlined,
        titulo: 'No se pudo cargar',
        detalle: mensaje,
      ),
      _ => MensajeError(error: error, onReintentar: reintentar),
    };
