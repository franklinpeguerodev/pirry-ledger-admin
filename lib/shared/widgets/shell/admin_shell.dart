import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import '../../../features/notifications/notification_providers.dart';
import '../../../features/notifications/presentation/notifications_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import '../../../core/theme/app_tokens.dart';
import '../admin_theme.dart';
import 'admin_more_menu.dart';
import 'admin_mobile_navigation_bar.dart';
import 'admin_shell_header.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();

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
}

class _AdminShellState extends ConsumerState<AdminShell> {
  late final _headerController = AdminShellHeaderController(widget.path);

  @override
  void didUpdateWidget(AdminShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _headerController.updateLocation(widget.path);
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final child = widget.child;
    final unread =
        ref
            .watch(notificationInboxProvider)
            .valueOrNull
            ?.where((item) => !item.isRead)
            .length ??
        0;
    final colors = Theme.of(context).colorScheme;
    final showBrandedHeader =
        path == '/products' ||
        path == '/products/categories' ||
        path == '/branches' ||
        path == '/users' ||
        path == '/permissions' ||
        path == '/audit' ||
        path == '/business-days';
    final brandedActionStyle = showBrandedHeader
        ? IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            minimumSize: const Size.square(AppSize.touchTarget),
          )
        : null;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final selected = AdminShell.destinations.indexWhere(
      (item) => path == item.path || path.startsWith('${item.path}/'),
    );
    final mobileDestinations = AdminShell.destinations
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
    final nestedPrimary = mobileDestinations.any(
      (item) => path.startsWith('${item.path}/'),
    );
    final secondaryDestination =
        (selected >= 0 &&
            !mobileDestinations.any(
              (item) => item.path == AdminShell.destinations[selected].path,
            )) ||
        nestedPrimary ||
        path == '/change-password';
    final canPop = context.canPop();
    final returnToHome = secondaryDestination && !canPop;
    String backTarget() {
      if (nestedPrimary) {
        return mobileDestinations
            .firstWhere((item) => path.startsWith('${item.path}/'))
            .path;
      }
      return '/home';
    }

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(backTarget());
      }
    }

    void navigate(int index) => context.go(AdminShell.destinations[index].path);

    Future<void> selectMobileDestination(int index) async {
      if (index < mobileDestinations.length) {
        context.go(mobileDestinations[index].path);
        return;
      }
      final selected = await showAdminMoreMenu(
        context,
        currentPath: path,
        items: [
          for (final item in AdminShell.destinations.where(
            (item) =>
                !mobileDestinations.any((primary) => primary.path == item.path),
          ))
            AdminMoreMenuItem(
              path: item.path,
              title: item.label,
              icon: item.icon,
            ),
        ],
      );
      if (selected != null && context.mounted) context.go(selected);
    }

    final defaultTitle = _defaultShellTitle(path);
    final mobileItems = [
      for (final item in mobileDestinations)
        (icon: item.icon, label: item.label),
      (icon: Icons.grid_view_rounded, label: 'Más'),
    ];

    return PopScope(
      canPop: !returnToHome,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && returnToHome) context.go(backTarget());
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: showBrandedHeader
              ? AppSize.touchTarget + AppSpace.md
              : null,
          titleSpacing: showBrandedHeader ? AppSpace.xs : null,
          actionsPadding: showBrandedHeader
              ? const EdgeInsetsDirectional.only(end: AppSpace.screen)
              : null,
          leadingWidth: showBrandedHeader
              ? AppSize.touchTarget + AppSpace.screen
              : secondaryDestination
              ? null
              : AppSize.touchTarget + AppSpace.sm,
          leading: showBrandedHeader
              ? const Padding(
                  padding: EdgeInsetsDirectional.only(start: AppSpace.screen),
                  child: Center(child: AdminBrandMark()),
                )
              : AnimatedBuilder(
                  animation: _headerController,
                  builder: (context, _) =>
                      _headerController.header?.leading ??
                      (secondaryDestination
                          ? IconButton(
                              key: const Key('backToMainMenu'),
                              tooltip: canPop
                                  ? 'Volver'
                                  : nestedPrimary
                                  ? 'Volver a la lista'
                                  : 'Volver al inicio',
                              onPressed: goBack,
                              icon: const Icon(Icons.arrow_back_rounded),
                            )
                          : Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: AppSpace.sm,
                              ),
                              child: wide
                                  ? const Center(child: AdminBrandMark())
                                  : IconButton(
                                      key: const Key('openNavigationMenu'),
                                      tooltip: 'Abrir menú de navegación',
                                      padding: EdgeInsets.zero,
                                      onPressed: () {
                                        selectMobileDestination(
                                          mobileDestinations.length,
                                        );
                                      },
                                      icon: const AdminBrandMark(),
                                    ),
                            )),
                ),
          surfaceTintColor: Colors.transparent,
          backgroundColor: colors.surface,
          foregroundColor: colors.onSurface,
          title: showBrandedHeader
              ? const Text(
                  'Pirry Ledger',
                  style: AppType.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : AnimatedBuilder(
                  animation: _headerController,
                  builder: (context, _) =>
                      Text(_headerController.header?.title ?? defaultTitle),
                ),
          actions: [
            if (!showBrandedHeader)
              AnimatedBuilder(
                animation: _headerController,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...?_headerController.header?.actions,
                    const SizedBox(width: AppSpace.xs),
                  ],
                ),
              ),
            IconButton(
              style: brandedActionStyle,
              tooltip: 'Notificaciones, $unread sin leer',
              onPressed: () async {
                ref.invalidate(notificationInboxProvider);
                await showNotificationsModal(context);
                if (context.mounted) {
                  ref.invalidate(notificationInboxProvider);
                }
              },
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text(unread > 99 ? '99+' : '$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
            if (showBrandedHeader) const SizedBox(width: AppSpace.sm),
            IconButton(
              style: brandedActionStyle,
              tooltip: 'Mi cuenta',
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () async {
                final action = await showDialog<_AccountAction>(
                  context: context,
                  barrierColor: Theme.of(context).colorScheme.scrim
                      .withValues(alpha: .64),
                  builder: (context) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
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
            if (!showBrandedHeader) const SizedBox(width: AppSpace.xs),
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
                  for (final item in AdminShell.destinations)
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
              child: AdminShellHeaderScope(
                controller: _headerController,
                onBack: goBack,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : AdminMobileNavigationBar(
                items: mobileItems,
                onSelected: selectMobileDestination,
                selectedIndex: activeMobileIndex,
              ),
      ),
    );
  }
}

String _defaultShellTitle(String path) {
  if (path == '/change-password') return 'Cambiar contraseña';
  for (final item in AdminShell.destinations) {
    if (path == item.path) return item.label;
    if (path.startsWith('${item.path}/')) {
      return item.path == '/invoices'
          ? 'Detalle de factura'
          : 'Detalle de deuda';
    }
  }
  return 'Administración';
}

enum _AccountAction { password, logout }

class _AccountDialog extends ConsumerWidget {
  const _AccountDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider);
    return LayoutBuilder(
      builder: (context, constraints) => Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.lg,
        ),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.clear,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
        child: SizedBox(
          width: math.min(520, constraints.maxWidth - 2 * AppSpace.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.min(
                828,
                math.max(0, constraints.maxHeight - 3 * AppSpace.xl),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AccountHeader(profile: profile),
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileDetails(profile: profile),
                        const SizedBox(height: AppSpace.md),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.surfaceHighest,
                            foregroundColor: AppColors.onSurface,
                            minimumSize: const Size.fromHeight(
                              AppSize.primaryButton,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () =>
                              Navigator.pop(context, _AccountAction.password),
                          icon: const Icon(Icons.key_rounded),
                          label: const Text('Cambiar contraseña'),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            minimumSize: const Size.fromHeight(
                              AppSize.primaryButton,
                            ),
                            shape: const StadiumBorder(),
                            side: const BorderSide(color: AppColors.danger),
                          ),
                          onPressed: () =>
                              Navigator.pop(context, _AccountAction.logout),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Cerrar sesión'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.profile});

  final AuthState profile;

  @override
  Widget build(BuildContext context) {
    final role = _accountRole(profile.role);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primaryContainer, AppColors.surface],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.brandPanel,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: AppSize.touchTarget + AppSpace.xs,
                child: Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.onSurface,
                  size: AppSize.icon,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Mi cuenta', style: AppType.screenTitle),
                  const SizedBox(height: AppSpace.xxs),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.pill),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xxs,
                      ),
                      child: Text(
                        role,
                        style: AppType.body.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceHighest,
                foregroundColor: AppColors.onSurface,
                minimumSize: const Size.square(AppSize.touchTarget),
                shape: const CircleBorder(),
              ),
              tooltip: 'Cerrar cuenta',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value, icon) in [
          ('Nombre', profile.name, Icons.person_outline_rounded),
          ('Correo electrónico', profile.email, Icons.mail_outline_rounded),
          ('Rol', _accountRole(profile.role), Icons.verified_user_outlined),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: _AccountProfileCard(label: label, value: value, icon: icon),
          ),
      ],
    );
  }
}

class _AccountProfileCard extends StatelessWidget {
  const _AccountProfileCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String? value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surfaceHigh,
    surfaceTintColor: AppColors.clear,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.sm,
      ),
      child: Row(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: AppSize.shortcutIconBackground,
              child: Icon(icon, color: AppColors.danger, size: AppSize.icon),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppType.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                SelectionArea(
                  child: Text(
                    value == null || value!.trim().isEmpty
                        ? 'Sin información'
                        : value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.title,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

String _accountRole(String? role) => switch (role) {
  'Administrator' => 'Administrador',
  'Standard' => 'Estándar',
  null || '' => 'Sin información',
  final value => value,
};

CustomTransitionPage<T> adminPage<T>(GoRouterState state, Widget child) {
  return CustomTransitionPage<T>(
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
