import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_tokens.dart';
import '../admin_theme.dart';
import '../modal_transition.dart';

class AdminMoreMenuItem {
  const AdminMoreMenuItem({
    required this.path,
    required this.title,
    required this.icon,
  });

  final String path;
  final String title;
  final IconData icon;

  bool get isTeam => const ['/users', '/permissions', '/audit'].contains(path);

  String get description => switch (path) {
    '/users' => 'Equipo, roles y accesos',
    '/products' => 'Categorías, fotos y precios',
    '/branches' => 'Locales y direcciones',
    '/business-days' => 'Cierres y reaperturas',
    '/permissions' => 'Solicitudes y permisos',
    '/audit' => 'Historial de cambios',
    _ => 'Administrar esta sección',
  };

  Color get accent => switch (path) {
    '/users' => const Color(0xFFBDA8FF),
    '/products' => AppColors.danger,
    '/branches' => const Color(0xFF8BBAFF),
    '/business-days' => const Color(0xFF79DBC1),
    '/permissions' => const Color(0xFFF0C879),
    _ => const Color(0xFFFF858C),
  };
}

Future<String?> showAdminMoreMenu(
  BuildContext context, {
  required List<AdminMoreMenuItem> items,
  required String currentPath,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar menú de opciones',
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .72),
    transitionDuration: adminModalTransitionDuration(context),
    pageBuilder: (context, animation, secondaryAnimation) => AdminMoreMenu(
      items: items,
      currentPath: currentPath,
      onSelected: (path) => Navigator.of(context).pop(path),
      onClose: () => Navigator.of(context).pop(),
    ),
    transitionBuilder: adminModalTransition,
  );
}

class AdminMoreMenu extends StatelessWidget {
  const AdminMoreMenu({
    required this.items,
    required this.currentPath,
    required this.onSelected,
    required this.onClose,
    super.key,
  });

  static const _maxWidth = 520.0;
  static const _maxHeight = 820.0;

  final List<AdminMoreMenuItem> items;
  final String currentPath;
  final ValueChanged<String> onSelected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return SafeArea(
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
        constraints: const BoxConstraints(
          maxWidth: _maxWidth,
          maxHeight: _maxHeight,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(
                  AppColors.brandPanel.withValues(alpha: .20),
                  AppColors.surface,
                ),
                AppColors.surface,
              ],
              stops: const [0, .19],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md,
                  AppSpace.screen,
                  AppSpace.md,
                  AppSpace.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSize.primaryButton,
                      height: AppSize.primaryButton,
                      decoration: const BoxDecoration(
                        color: AppColors.brandPanel,
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.md),
                        ),
                      ),
                      child: const Icon(
                        Icons.grid_view_rounded,
                        color: Colors.white,
                        size: AppSize.icon,
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Más opciones',
                          style: text.headlineSmall?.merge(AppType.title),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    IconButton(
                      onPressed: onClose,
                      tooltip: 'Cerrar menú',
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(AppSize.touchTarget),
                        backgroundColor: colors.onSurface.withValues(
                          alpha: .08,
                        ),
                        foregroundColor: colors.onSurface,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.md,
                    0,
                    AppSpace.md,
                    AppSpace.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Todo para administrar tu negocio',
                        style: text.bodyMedium
                            ?.merge(AppType.body)
                            .copyWith(color: colors.onSurfaceVariant),
                      ),
                      for (final team in [false, true])
                        if (items.any((item) => item.isTeam == team)) ...[
                          SizedBox(height: team ? AppSpace.sm : AppSpace.lg),
                          Semantics(
                            header: true,
                            child: Row(
                              children: [
                                Icon(
                                  team
                                      ? Icons.group_outlined
                                      : Icons.storefront_outlined,
                                  size: AppSpace.md,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppSpace.xs),
                                Expanded(
                                  child: Text(
                                    team ? 'Equipo y acceso' : 'Tu negocio',
                                    style: text.titleSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final item in items.where(
                            (item) => item.isTeam == team,
                          )) ...[
                            const SizedBox(height: AppSpace.xs),
                            _MoreMenuTile(
                              item: item,
                              selected:
                                  currentPath == item.path ||
                                  currentPath.startsWith('${item.path}/'),
                              onTap: () => onSelected(item.path),
                            ),
                          ],
                        ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md,
                  AppSpace.md,
                  AppSpace.md,
                  AppSpace.md,
                ),
                child: FilledButton.icon(
                  onPressed: () => onSelected('/home'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandPanel,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, AppSize.primaryButton),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.sm,
                    ),
                    textStyle: text.titleMedium,
                  ),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text(
                    'Volver al inicio',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreMenuTile extends StatelessWidget {
  const _MoreMenuTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AdminMoreMenuItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = item.accent;
    final surface = selected
        ? colors.surfaceContainerHigh
        : AppColors.surfaceHigh;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('more-option-${item.path}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            child: Row(
              children: [
                Ink(
                  width: AppSize.shortcutIconBackground,
                  height: AppSize.shortcutIconBackground,
                  decoration: ShapeDecoration(
                    color: Color.alphaBlend(
                      accent.withValues(alpha: .14),
                      surface,
                    ),
                    shape: const CircleBorder(),
                  ),
                  child: Icon(item.icon, color: accent, size: AppSize.icon),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.merge(
                          AppType.section,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        item.description,
                        style: theme.textTheme.bodyMedium
                            ?.merge(AppType.body)
                            .copyWith(color: colors.onSurfaceVariant),
                      ),
                      if (selected)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpace.xxs),
                          child: Text(
                            'Estás aquí',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                Icon(
                  selected
                      ? Icons.check_circle_outline_rounded
                      : Icons.chevron_right_rounded,
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@Preview(name: 'Más opciones', group: 'Menús', size: Size(390, 844))
@Preview(
  name: 'Más opciones · tablet vertical',
  group: 'Menús',
  size: Size(800, 1280),
)
@Preview(
  name: 'Más opciones · tablet horizontal con texto grande',
  group: 'Menús',
  size: Size(1280, 800),
  textScaleFactor: 2,
)
@Preview(
  name: 'Más opciones · teléfono con texto grande',
  group: 'Menús',
  size: Size(320, 640),
  textScaleFactor: 2,
)
Widget adminMoreMenuPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    appBar: AppBar(title: const Text('Pirry Ledger')),
    body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => showAdminMoreMenu(
            context,
            currentPath: '/home',
            items: const [
              AdminMoreMenuItem(
                path: '/products',
                title: 'Productos',
                icon: Icons.lunch_dining_outlined,
              ),
              AdminMoreMenuItem(
                path: '/branches',
                title: 'Sucursales',
                icon: Icons.store_mall_directory_outlined,
              ),
              AdminMoreMenuItem(
                path: '/business-days',
                title: 'Jornadas',
                icon: Icons.event_outlined,
              ),
              AdminMoreMenuItem(
                path: '/users',
                title: 'Usuarios',
                icon: Icons.badge_outlined,
              ),
              AdminMoreMenuItem(
                path: '/permissions',
                title: 'Permisos',
                icon: Icons.lock_outline_rounded,
              ),
              AdminMoreMenuItem(
                path: '/audit',
                title: 'Auditoría',
                icon: Icons.history_outlined,
              ),
            ],
          ),
          child: const Text('Abrir menú'),
        ),
      ),
    ),
  ),
);
