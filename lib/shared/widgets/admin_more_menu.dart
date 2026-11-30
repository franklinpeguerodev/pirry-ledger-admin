import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'admin_theme.dart';

class AdminMoreMenuItem {
  const AdminMoreMenuItem({
    required this.path,
    required this.title,
    required this.icon,
    required this.detailIcon,
  });
  final String path;
  final String title;
  final IconData icon;
  final IconData detailIcon;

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
    '/products' => const Color(0xFFFF998B),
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
    barrierColor: Colors.black.withValues(alpha: .72),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) => AdminMoreMenu(
      items: items,
      currentPath: currentPath,
      onSelected: (path) => Navigator.of(context).pop(path),
      onClose: () => Navigator.of(context).pop(),
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curve,
        child: ScaleTransition(
          scale: Tween<double>(begin: .96, end: 1).animate(curve),
          child: child,
        ),
      );
    },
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
  final List<AdminMoreMenuItem> items;
  final String currentPath;
  final ValueChanged<String> onSelected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height -
        media.viewInsets.vertical -
        media.padding.vertical -
        48;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: availableHeight.clamp(160, 740),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      adminRed.withValues(alpha: .24),
                      colors.surface,
                    ),
                    colors.surfaceContainerLow,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: adminRed,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.space_dashboard_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Más opciones',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        onPressed: onClose,
                        tooltip: 'Cerrar menú',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Todo para administrar tu negocio',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final team in [false, true])
                      if (items.any((item) => item.isTeam == team)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                          child: Row(
                            children: [
                              Icon(
                                team
                                    ? Icons.groups_outlined
                                    : Icons.storefront_outlined,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  team ? 'Equipo y acceso' : 'Tu negocio',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final item in items.where(
                          (item) => item.isTeam == team,
                        )) ...[
                          _MoreMenuTile(
                            item: item,
                            selected:
                                currentPath == item.path ||
                                currentPath.startsWith('${item.path}/'),
                            onTap: () => onSelected(item.path),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (!team) const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () => onSelected('/home'),
                  icon: const Icon(Icons.home_rounded),
                  label: const Text('Volver al inicio'),
                ),
              ),
            ),
          ],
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
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            accent.withValues(alpha: selected ? .13 : .055),
            colors.surfaceContainerLow,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: .7)
                : accent.withValues(alpha: .19),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('more-option-${item.path}'),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accent.withValues(alpha: .24),
                                  accent.withValues(alpha: .09),
                                ],
                              ),
                            ),
                            child: Icon(item.icon, color: accent, size: 27),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHigh,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surfaceContainerLow,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              item.detailIcon,
                              color: accent,
                              size: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Estás aquí',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: selected ? accent : colors.onSurfaceVariant,
                    size: 20,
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

@Preview(name: 'Más opciones', group: 'Menús', size: Size(390, 844))
@Preview(
  name: 'Más opciones · texto grande',
  group: 'Menús',
  size: Size(320, 640),
  textScaleFactor: 1.3,
)
Widget adminMoreMenuPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: AdminMoreMenu(
      currentPath: '/products',
      onSelected: (_) {},
      onClose: () {},
      items: const [
        AdminMoreMenuItem(
          path: '/users',
          title: 'Usuarios',
          icon: Icons.badge_rounded,
          detailIcon: Icons.group_rounded,
        ),
        AdminMoreMenuItem(
          path: '/products',
          title: 'Productos',
          icon: Icons.lunch_dining_rounded,
          detailIcon: Icons.restaurant_menu_rounded,
        ),
        AdminMoreMenuItem(
          path: '/branches',
          title: 'Sucursales',
          icon: Icons.store_mall_directory_rounded,
          detailIcon: Icons.place_rounded,
        ),
        AdminMoreMenuItem(
          path: '/business-days',
          title: 'Jornadas',
          icon: Icons.event_rounded,
          detailIcon: Icons.lock_clock_rounded,
        ),
        AdminMoreMenuItem(
          path: '/permissions',
          title: 'Permisos',
          icon: Icons.lock_rounded,
          detailIcon: Icons.key_rounded,
        ),
      ],
    ),
  ),
);
