import 'package:flutter/material.dart';

typedef ECfg = ({Color bg, Color fg, IconData icon, String label});

ECfg eCfgAguinaldo(String estado, bool isDark) => switch (estado.toUpperCase()) {
  'EJECUTADO' => (
    bg: isDark ? const Color(0xFF1B3A2F) : const Color(0xFFE8F5E9),
    fg: isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
    icon: Icons.check_circle_rounded,
    label: estado,
  ),
  'NO EJECUTADO' => (
    bg: isDark ? const Color(0xFF3E2723) : const Color(0xFFFFF3E0),
    fg: isDark ? const Color(0xFFFFB74D) : const Color(0xFFE65100),
    icon: Icons.schedule_rounded,
    label: estado,
  ),
  _ => (
    bg: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
    fg: isDark ? Colors.white70 : Colors.grey.shade600,
    icon: Icons.help_outline_rounded,
    label: estado,
  ),
};

String formatTipoAguinaldo(String tipo) {
  final t = tipo.trim().toUpperCase();
  if (t == '2' || t == 'DOBLE AGUINALDO') {
    return 'DOBLE AGUINALDO';
  }
  return 'AGUINALDO';
}

class AguinaldoEstadoBadge extends StatelessWidget {
  final String estado;
  final double fontSize;
  final double iconSize;

  const AguinaldoEstadoBadge({
    super.key,
    required this.estado,
    this.fontSize = 11.0,
    this.iconSize = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cfg = eCfgAguinaldo(estado, isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cfg.bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cfg.icon, size: iconSize, color: cfg.fg),
          const SizedBox(width: 4),
          Text(
            cfg.label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: cfg.fg,
            ),
          ),
        ],
      ),
    );
  }
}

