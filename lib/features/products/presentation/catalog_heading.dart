import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/admin_theme.dart';

class CatalogHeading extends StatelessWidget {
  const CatalogHeading({
    required this.title,
    required this.onBack,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.sm,
      AppSpace.screen,
      0,
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.sm,
          children: [
            IconButton.filledTonal(
              key: const Key('backToMainMenu'),
              tooltip: 'Volver',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.onSurface,
                minimumSize: const Size.square(AppSize.touchTarget),
              ),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xxs,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: AppType.screenTitle),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppType.body.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class ProductsHeading extends StatelessWidget {
  const ProductsHeading({
    required this.onBack,
    required this.onCategories,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onCategories;

  @override
  Widget build(BuildContext context) => CatalogHeading(
    title: 'Productos',
    onBack: onBack,
    trailing: FilledButton.tonal(
      onPressed: onCategories,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.surfaceHighest,
        foregroundColor: AppColors.onSurface,
        minimumSize: const Size.square(AppSize.touchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.xs,
        ),
        shape: const StadiumBorder(),
        textStyle: AppType.body.copyWith(fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.xs,
        children: [
          Icon(
            Icons.account_tree_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const Flexible(child: Text('Categorías')),
        ],
      ),
    ),
  );
}

@Preview(
  name: 'Encabezado de Productos',
  group: 'Productos',
  size: Size(390, 180),
)
@Preview(
  name: 'Encabezado de Productos con texto ampliado',
  group: 'Productos',
  size: Size(360, 220),
  textScaleFactor: 2,
)
Widget productsHeadingPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: ProductsHeading(onBack: () {}, onCategories: () {}),
    ),
  ),
);

@Preview(
  name: 'Encabezado de Categorías',
  group: 'Productos',
  size: Size(390, 180),
)
Widget categoriesHeadingPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: CatalogHeading(
        title: 'Categorías',
        subtitle: '1 categoría · 2 subcategorías',
        onBack: () {},
      ),
    ),
  ),
);
