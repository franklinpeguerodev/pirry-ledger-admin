import '../../features/notifications/notification_providers.dart';
import '../../features/notifications/presentation/notifications_screen.dart';

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'admin_theme.dart';
import 'admin_more_menu.dart';

class AdminShell extends ConsumerWidget {
  const AdminShell({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  static const destinations = [
    (
      path: '/home',
      label: 'Inicio',
      icon: Icons.space_dashboard_outlined,
      selected: Icons.space_dashboard_rounded,
      detail: Icons.lunch_dining_rounded,
    ),
    (
      path: '/users',
      label: 'Usuarios',
      icon: Icons.badge_outlined,
      selected: Icons.badge_rounded,
      detail: Icons.group_rounded,
    ),
    (
      path: '/products',
      label: 'Productos',
      icon: Icons.lunch_dining_outlined,
      selected: Icons.lunch_dining_rounded,
      detail: Icons.restaurant_menu_rounded,
    ),
    (
      path: '/branches',
      label: 'Sucursales',
      icon: Icons.store_mall_directory_outlined,
      selected: Icons.store_mall_directory_rounded,
      detail: Icons.place_rounded,
    ),
    (
      path: '/invoices',
      label: 'Facturas',
      icon: Icons.description_outlined,
      selected: Icons.description_rounded,
      detail: Icons.payments_rounded,
    ),
    (
      path: '/debts',
      label: 'Deudas',
      icon: Icons.account_balance_wallet_outlined,
      selected: Icons.account_balance_wallet_rounded,
      detail: Icons.payments_rounded,
    ),
    (
      path: '/business-days',
      label: 'Jornadas',
      icon: Icons.event_outlined,
      selected: Icons.event_rounded,
      detail: Icons.lock_clock_rounded,
    ),
    (
      path: '/reports',
      label: 'Reportes',
      icon: Icons.bar_chart_outlined,
      selected: Icons.bar_chart_rounded,
      detail: Icons.insights_rounded,
    ),
    (
      path: '/permissions',
      label: 'Permisos',
      icon: Icons.lock_outline_rounded,
      selected: Icons.lock_rounded,
      detail: Icons.key_rounded,
    ),
    (
      path: '/audit',
      label: 'Auditoría',
      icon: Icons.history_outlined,
      selected: Icons.history_rounded,
      detail: Icons.manage_search_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref
            .watch(notificationInboxProvider)
            .valueOrNull
            ?.where((item) => !item.isRead)
            .length ??
        0;
    final colors = Theme.of(context).colorScheme;
    final usesDesignNavigation =
        path == '/home' || path == '/invoices' || path.startsWith('/invoices/');
    final designActionStyle = usesDesignNavigation
        ? IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.onSurface,
            minimumSize: const Size.square(AppSize.touchTarget),
          )
        : null;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final selected = destinations.indexWhere(
      (item) => path == item.path || path.startsWith('${item.path}/'),
    );
    final mobileDestinations = destinations
        .where(
          (item) => const [
            '/home',
            '/invoices',
            '/debts',
            '/reports',
          ].contains(item.path),
        )
        .toList();
    final mobileIndex = mobileDestinations.indexWhere(
      (item) => path == item.path || path.startsWith('${item.path}/'),
    );
    final activeMobileIndex = mobileIndex < 0
        ? mobileDestinations.length
        : mobileIndex;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final secondaryDestination =
        selected >= 0 &&
        !mobileDestinations.any(
          (item) => item.path == destinations[selected].path,
        );
    final canPop = context.canPop();
    final returnToHome = secondaryDestination && !canPop;
    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    }

    void navigate(int index) => context.go(destinations[index].path);

    Future<void> selectMobileDestination(int index) async {
      if (index < mobileDestinations.length) {
        context.go(mobileDestinations[index].path);
        return;
      }
      final selected = await showAdminMoreMenu(
        context,
        currentPath: path,
        items: [
          for (final item in destinations.where(
            (item) =>
                !mobileDestinations.any((primary) => primary.path == item.path),
          ))
            AdminMoreMenuItem(
              path: item.path,
              title: item.label,
              icon: item.selected,
              detailIcon: item.detail,
            ),
        ],
      );
      if (selected != null && context.mounted) context.go(selected);
    }

    return PopScope(
      canPop: !returnToHome,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && returnToHome) context.go('/home');
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: secondaryDestination
              ? IconButton(
                  key: const Key('backToMainMenu'),
                  tooltip: canPop ? 'Volver' : 'Volver al inicio',
                  onPressed: goBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              : null,
          elevation: usesDesignNavigation ? 0 : 1,
          scrolledUnderElevation: usesDesignNavigation ? 0 : 1,
          shadowColor: Theme.of(context).colorScheme.shadow
              .withValues(alpha: .14),
          surfaceTintColor: Colors.transparent,
          backgroundColor: colors.surface,
          foregroundColor: colors.onSurface,
          title: const AdminBrand(),
          actions: [
            IconButton(
              style: designActionStyle,
              tooltip: 'Notificaciones, $unread sin leer',
              onPressed: () async {
                ref.invalidate(notificationInboxProvider);
                await showNotificationsModal(context);
                if (context.mounted) ref.invalidate(notificationInboxProvider);
              },
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text(unread > 99 ? '99+' : '$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
            IconButton(
              style: designActionStyle,
              tooltip: 'Mi cuenta',
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () async {
                final action = await showDialog<_AccountAction>(
                  context: context,
                  barrierColor: Theme.of(context).colorScheme.scrim
                      .withValues(alpha: .30),
                  builder: (context) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 0.8, sigmaY: 0.8),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      const _AccountDialog(),
                    ],
                  ),
                );
                if (!context.mounted) return;
                switch (action) {
                  case _AccountAction.password:
                    context.push('/change-password');
                  case _AccountAction.logout:
                    ref.read(authControllerProvider.notifier).logout();
                  case null:
                    break;
                }
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Row(
          children: [
            if (wide) ...[
              NavigationRail(
                extended: true,
                selectedIndex: selected < 0 ? null : selected,
                onDestinationSelected: navigate,
                destinations: [
                  for (final item in destinations)
                    NavigationRailDestination(
                      icon: AdminMenuIcon(icon: item.icon, detail: item.detail),
                      selectedIcon: AdminMenuIcon(
                        icon: item.selected,
                        detail: item.detail,
                        selected: true,
                      ),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: child,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : usesDesignNavigation
            ? _DesignNavigationBar(
                items: [
                  for (final item in mobileDestinations)
                    (icon: item.icon, label: item.label),
                  (icon: Icons.grid_view_rounded, label: 'Más'),
                ],
                onSelected: selectMobileDestination,
                selectedIndex: activeMobileIndex,
              )
            : NavigationBar(
                backgroundColor: colors.surface,
                surfaceTintColor: Colors.transparent,
                indicatorColor: colors.primaryContainer,
                labelTextStyle: WidgetStatePropertyAll(
                  TextStyle(color: colors.onSurface, fontSize: 12),
                ),
                selectedIndex: activeMobileIndex,
                onDestinationSelected: selectMobileDestination,
                animationDuration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                labelBehavior:
                    NavigationDestinationLabelBehavior.onlyShowSelected,
                destinations: [
                  for (final item in mobileDestinations)
                    NavigationDestination(
                      icon: AdminMenuIcon(
                        icon: item.icon,
                        detail: item.detail,
                        foregroundColor: colors.onSurface,
                      ),
                      selectedIcon: AdminMenuIcon(
                        icon: item.selected,
                        detail: item.detail,
                        selected: true,
                        foregroundColor: colors.onSurface,
                      ),
                      label: item.label,
                    ),
                  const NavigationDestination(
                    icon: Icon(Icons.apps_outlined),
                    selectedIcon: Icon(Icons.apps_rounded),
                    label: 'Más',
                  ),
                ],
              ),
      ),
    );
  }
}

class _DesignNavigationBar extends StatelessWidget {
  const _DesignNavigationBar({
    required this.items,
    required this.onSelected,
    required this.selectedIndex,
  });

  final List<({IconData icon, String label})> items;
  final ValueChanged<int> onSelected;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(
      AppSpace.screen,
      0,
      AppSpace.screen,
      AppSpace.xs,
    ),
    child: Material(
      color: AppColors.surface,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxs),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showLabel =
                constraints.maxWidth >=
                    AppSize.touchTarget * (items.length + 1) &&
                MediaQuery.textScalerOf(context).scale(AppType.bodySize) <
                    AppType.bodySize * 1.5;
            return Row(
              children: [
                for (final (index, item) in items.indexed)
                  Expanded(
                    flex: index == selectedIndex && showLabel ? 2 : 1,
                    child: Semantics(
                      selected: index == selectedIndex,
                      button: true,
                      child: Tooltip(
                        message: item.label,
                        child: Ink(
                          decoration: ShapeDecoration(
                            color: index == selectedIndex
                                ? AppColors.brandPanel
                                : AppColors.clear,
                            shape: const StadiumBorder(),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => onSelected(index),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppSize.touchTarget,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: AppSize.icon,
                                    color: index == selectedIndex
                                        ? AppColors.onSurface
                                        : AppColors.onSurfaceVariant,
                                  ),
                                  if (index == selectedIndex && showLabel) ...[
                                    const SizedBox(width: AppSpace.xs),
                                    Flexible(
                                      child: ExcludeSemantics(
                                        child: Text(
                                          item.label,
                                          style: pirryDesignTheme
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

enum _AccountAction { password, logout }

class _AccountDialog extends ConsumerWidget {
  const _AccountDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: colors.shadow.withValues(alpha: .30),
      title: const Text('Mi cuenta'),
      scrollable: true,
      content: _ProfileDetails(profile: profile),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _AccountAction.password),
          child: const Text('Cambiar contraseña'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _AccountAction.logout),
          child: const Text('Cerrar sesión'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

@Preview(name: 'Datos de perfil', size: Size(320, 320))
Widget profileDetailsPreview() => Theme(
  data: adminTheme(),
  child: const Material(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: _ProfileDetails(
        profile: AuthState(
          name: 'María Rodríguez',
          email: 'maria.rodriguez@example.com',
          role: 'Administrator',
        ),
      ),
    ),
  ),
);

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile});

  final AuthState profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final role = switch (profile.role) {
      'Administrator' => 'Administrador',
      'Standard' => 'Estándar',
      final role => role,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in [
          ('Nombre', profile.name),
          ('Correo electrónico', profile.email),
          ('Rol', role),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    SelectableText(
                      value == null || value.trim().isEmpty
                          ? 'Sin información'
                          : value,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

CustomTransitionPage<void> adminPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 230),
    reverseTransitionDuration: const Duration(milliseconds: 170),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curve = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: curve,
        child: SlideTransition(
          position: curve.drive(
            Tween(begin: const Offset(0, .025), end: Offset.zero),
          ),
          child: child,
        ),
      );
    },
  );
}

/// El símbolo principal identifica la sección y el detalle refuerza su función.
class AdminMenuIcon extends StatelessWidget {
  const AdminMenuIcon({
    required this.icon,
    required this.detail,
    this.selected = false,
    this.foregroundColor,
    super.key,
  });

  final IconData icon;
  final IconData detail;
  final bool selected;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 30,
      height: 26,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(selected),
              tween: Tween(begin: selected ? .92 : 1, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(icon, size: 24, color: foregroundColor),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? colors.primary : colors.surfaceContainerHigh,
                border: Border.all(
                  color: selected ? colors.primary : colors.surface,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  detail,
                  size: 9,
                  color: selected ? colors.onPrimary : colors.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
