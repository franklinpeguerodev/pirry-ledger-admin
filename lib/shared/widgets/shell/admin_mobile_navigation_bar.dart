import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

class AdminMobileNavigationBar extends StatelessWidget {
  const AdminMobileNavigationBar({
    required this.items,
    required this.onSelected,
    required this.selectedIndex,
    super.key,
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
                                minWidth: AppSize.touchTarget,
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
                                          style: Theme.of(context)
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
