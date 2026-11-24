import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:bosque_flutter/core/state/empleados_dependientes_provider.dart';
import 'package:bosque_flutter/core/state/sidebar_state_provider.dart';
import 'package:bosque_flutter/core/state/theme_mode_provider.dart';
import 'package:bosque_flutter/core/state/user_provider.dart';
import 'package:bosque_flutter/presentation/widgets/shared/auth_gate.dart';
import 'package:bosque_flutter/presentation/widgets/shared/selector_color_tema.dart';
import 'package:bosque_flutter/presentation/widgets/shared/sidebar.dart';

class DashboardScreen extends ConsumerWidget {
  /// El contenido hijo que se mostrará en el área principal
  final Widget child;

  const DashboardScreen({required this.child, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = ResponsiveBreakpoints.of(context).smallerThan(TABLET);
    final sidebarVisible = ref.watch(sidebarVisibilityProvider);
    final themeMode = ref.watch(themeNotifierProvider);

    // Bloqueo por ficha incompleta: lo decide el servidor (antes, un contador
    // de 5 advertencias en memoria). Consultar la completitud propia además
    // hace que el servidor reevalúe el estado (p_abm_UsuarioBloqueado 'E1').
    final codEmpleadoPropio = ref.watch(userProvider)?.codEmpleado ?? 0;
    final currentRoute = GoRouterState.of(context).uri.toString();
    final isBlocked =
        ref
            .watch(fichaCompletitudProvider(codEmpleadoPropio))
            .valueOrNull
            ?.estado
            .bloqueado ??
        false;
    final isOnRegister =
        currentRoute == '/dashboard/ted_EmpleadoDependiente/register';

    return AuthGate(
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0.5,
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: SvgPicture.asset(
                  'assets/icon/bosque_logo.svg',
                  fit: BoxFit.contain,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Bosque',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: -0.3,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          leading:
              !isSmallScreen
                  ? IconButton(
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        sidebarVisible
                            ? Icons.menu_open_rounded
                            : Icons.menu_rounded,
                        key: ValueKey(sidebarVisible),
                      ),
                    ),
                    tooltip: sidebarVisible ? 'Ocultar menú' : 'Mostrar menú',
                    onPressed: () {
                      ref
                          .read(sidebarVisibilityProvider.notifier)
                          .toggleSidebar();
                    },
                  )
                  : null,
          actions: [
            const BotonColorTema(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: Icon(
                  themeMode.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  size: 20,
                ),
                tooltip: themeMode.isDarkMode ? 'Modo claro' : 'Modo oscuro',
                onPressed: () {
                  final currentRoute = GoRouterState.of(context).uri.toString();
                  ref.read(themeNotifierProvider.notifier).toggleDarkMode();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final newRoute = GoRouterState.of(context).uri.toString();
                    if (newRoute != currentRoute &&
                        currentRoute.startsWith('/dashboard')) {
                      context.go(currentRoute);
                    }
                  });
                },
              ),
            ),
            Container(
              margin: const EdgeInsets.only(left: 2, right: 12),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: Theme.of(context).colorScheme.error,
                ),
                tooltip: 'Cerrar sesión',
                onPressed: () async {
                  await ref.read(userProvider.notifier).clearUser();
                  context.go('/login');
                },
              ),
            ),
          ],
        ),
        drawer: isSmallScreen ? const AppSidebar() : null,
        body:
            isBlocked && !isOnRegister
                ? Center(
                  child: Card(
                    margin: const EdgeInsets.all(32),
                    color: Colors.red[50],
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.warning,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            '¡Debes actualizar tus datos personales!',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.edit),
                            label: const Text('Actualizar ahora'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                            ),
                            onPressed: () {
                              context.go(
                                '/dashboard/ted_EmpleadoDependiente/register',
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                : Row(
                  children: [
                    if (!isSmallScreen)
                      _SidebarAnimado(visible: sidebarVisible),
                    Expanded(child: child),
                  ],
                ),
      ),
    );
  }
}

/// El sidebar de escritorio entra y sale deslizándose: el ancho va de 0 al
/// suyo y el contenido se corre con él. Oculto, deja de pintarse y de recibir
/// foco, pero conserva su estado (ramas abiertas, búsqueda).
class _SidebarAnimado extends StatefulWidget {
  const _SidebarAnimado({required this.visible});

  final bool visible;

  @override
  State<_SidebarAnimado> createState() => _SidebarAnimadoState();
}

class _SidebarAnimadoState extends State<_SidebarAnimado> {
  late bool _pintado = widget.visible;

  @override
  void didUpdateWidget(covariant _SidebarAnimado old) {
    super.didUpdateWidget(old);
    if (widget.visible) _pintado = true;
  }

  @override
  Widget build(BuildContext context) {
    final quieto = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedContainer(
      duration: quieto ? Duration.zero : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: widget.visible ? anchoSidebar : 0,
      onEnd: () {
        if (!widget.visible && mounted) setState(() => _pintado = false);
      },
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerRight,
          minWidth: anchoSidebar,
          maxWidth: anchoSidebar,
          child: Offstage(
            offstage: !_pintado,
            child: ExcludeFocus(
              excluding: !widget.visible,
              child: const AppSidebar(),
            ),
          ),
        ),
      ),
    );
  }
}
