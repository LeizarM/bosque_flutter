import 'dart:async';
import 'package:flutter/material.dart';

/// Cronómetro SOLO informativo del plazo de advertencia.
///
/// Antes comparaba fechaLimite con el reloj del dispositivo y, al llegar a
/// cero, el propio cliente mandaba "bloquear". Ahora el servidor entrega los
/// [segundosRestantes] (p_list_FichaCompletitud 'E') y el texto ([mensaje]);
/// aquí solo se descuentan localmente para mostrarlos. Al llegar a cero se
/// llama a [alTerminar] para que la pantalla vuelva a consultar: quien bloquea
/// es el servidor (p_abm_UsuarioBloqueado 'E1' y el menú).
class CronometroBloqueo extends StatefulWidget {
  final int segundosRestantes;
  final bool estaBloqueado;
  final String mensaje;
  final VoidCallback? alTerminar;

  const CronometroBloqueo({
    super.key,
    required this.segundosRestantes,
    required this.estaBloqueado,
    required this.mensaje,
    this.alTerminar,
  });

  @override
  State<CronometroBloqueo> createState() => _CronometroBloqueoState();
}

class _CronometroBloqueoState extends State<CronometroBloqueo> {
  late int _restante;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  @override
  void didUpdateWidget(covariant CronometroBloqueo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segundosRestantes != widget.segundosRestantes ||
        oldWidget.estaBloqueado != widget.estaBloqueado) {
      _timer?.cancel();
      _iniciar();
    }
  }

  void _iniciar() {
    _restante = widget.segundosRestantes;
    if (widget.estaBloqueado || _restante <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _restante--);
      if (_restante <= 0) {
        _timer?.cancel();
        widget.alTerminar?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Con el plazo de 1 semana (fichaPlazoBloq = 10080 min) se muestra
  /// "6d 23h 59m"; el último día vuelve al reloj "23:59:59".
  String _formatear(int s) {
    final d = Duration(seconds: s < 0 ? 0 : s);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    if (d.inDays > 0) {
      return '${d.inDays}d ${d.inHours.remainder(24)}h ${m}m';
    }
    final h = d.inHours.toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$ss';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.estaBloqueado || _restante <= 0) {
      return Text(
        widget.mensaje,
        style: TextStyle(
          color: widget.estaBloqueado ? Colors.red : Colors.orange,
          fontWeight: FontWeight.bold,
        ),
        maxLines: 3,
      );
    }
    return Row(
      children: [
        const Icon(Icons.timer, color: Colors.blue),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${widget.mensaje} ${_formatear(_restante)}',
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 3,
          ),
        ),
      ],
    );
  }
}
