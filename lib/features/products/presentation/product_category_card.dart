import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../shared/widgets/admin_theme.dart';
import '../data/product_models.dart';

class ProductCategoryCard extends StatelessWidget {
  const ProductCategoryCard({
    required this.category,
    required this.productCount,
    this.onEdit,
    this.onViewProducts,
    this.onAddSubcategory,
    this.onEditSubcategory,
    this.initiallyExpanded = false,
    super.key,
  });

  final ProductCategory? category;
  final int? productCount;
  final VoidCallback? onEdit;
  final VoidCallback? onViewProducts;
  final VoidCallback? onAddSubcategory;
  final ValueChanged<ProductSubcategory>? onEditSubcategory;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final subcategories = category?.subcategories ?? const [];
    final subcategoryCount = subcategories.length;
    final subcategoryLabel = subcategoryCount == 1
        ? 'subcategoría'
        : 'subcategorías';
    final productLabel = productCount == 1 ? 'producto' : 'productos';
    final subtitle = category == null
        ? '$productCount $productLabel por organizar'
        : [
            if (productCount != null) '$productCount $productLabel',
            '$subcategoryCount $subcategoryLabel',
          ].join(' · ');
    final actions = [
      if (onEdit != null)
        _CategoryAction(
          icon: Icons.edit_outlined,
          label: 'Editar',
          onPressed: onEdit!,
        ),
      if (onViewProducts != null)
        _CategoryAction(
          icon: Icons.visibility_outlined,
          label: 'Ver productos',
          onPressed: onViewProducts!,
        ),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        key: PageStorageKey(category?.id ?? 'unclassified'),
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.all(AppSpace.md),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          0,
          AppSpace.md,
          AppSpace.md,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        leading: CircleAvatar(
          radius: AppSize.touchTarget / 2,
          backgroundColor: category == null
              ? AppColors.surfaceHighest
              : AppColors.primaryContainer,
          foregroundColor: category == null
              ? AppColors.onSurfaceVariant
              : colors.primary,
          child: const Icon(Icons.account_tree_outlined),
        ),
        iconColor: colors.primary,
        collapsedIconColor: AppColors.onSurfaceVariant,
        title: Text(category?.name ?? 'Sin categoría', style: AppType.section),
        subtitle: Text(
          subtitle,
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        children: [
          if (actions.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final labelScale = MediaQuery.textScalerOf(context)
                    .scale(AppType.bodySize);
                if (actions.length == 2 &&
                    constraints.maxWidth >=
                        280 * labelScale / AppType.bodySize) {
                  return Row(
                    spacing: AppSpace.xs,
                    children: [
                      for (final action in actions) Expanded(child: action),
                    ],
                  );
                }
                return Column(
                  spacing: AppSpace.xs,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: actions,
                );
              },
            ),
          if (category != null) ...[
            const SizedBox(height: AppSpace.md),
            Semantics(
              header: true,
              child: Text(
                'Subcategorías',
                style: AppType.body.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            if (subcategories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.sm),
                child: Text('Aún no hay subcategorías.'),
              ),
            for (final subcategory in subcategories)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.xs),
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    const Icon(
                      Icons.subdirectory_arrow_right,
                      color: AppColors.onSurfaceVariant,
                    ),
                    Expanded(
                      child: Text(subcategory.name, style: AppType.section),
                    ),
                    if (onEditSubcategory != null)
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceHighest,
                          minimumSize: const Size.square(AppSize.touchTarget),
                        ),
                        tooltip: 'Editar subcategoría',
                        onPressed: () => onEditSubcategory!(subcategory),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                  ],
                ),
              ),
            if (onAddSubcategory != null) ...[
              const SizedBox(height: AppSpace.xs),
              OutlinedButton.icon(
                onPressed: onAddSubcategory,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.primary,
                  minimumSize: const Size.fromHeight(AppSize.touchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xs,
                  ),
                  side: const BorderSide(color: AppColors.brandPanel),
                ),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Nueva subcategoría',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _CategoryAction extends StatelessWidget {
  const _CategoryAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonal(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.surfaceHighest,
      foregroundColor: AppColors.onSurface,
      minimumSize: const Size.square(AppSize.touchTarget),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.xs,
      children: [
        Icon(icon, size: AppSize.icon),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

@Preview(
  name: 'Categorías del catálogo',
  group: 'Productos',
  size: Size(390, 600),
)
@Preview(
  name: 'Categorías con texto ampliado',
  group: 'Productos',
  size: Size(360, 800),
  textScaleFactor: 2,
)
Widget productCategoryCardsPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(AppSpace.screen),
      children: [
        ProductCategoryCard(
          category: const ProductCategory(
            id: 'burgers',
            name: 'Hamburguesas',
            subcategories: [
              ProductSubcategory(id: 'chicken', name: 'Pollo'),
              ProductSubcategory(id: 'beef', name: 'Res'),
            ],
          ),
          productCount: 1,
          initiallyExpanded: true,
          onEdit: () {},
          onViewProducts: () {},
          onAddSubcategory: () {},
          onEditSubcategory: (_) {},
        ),
        const SizedBox(height: AppSpace.sm),
        ProductCategoryCard(
          category: null,
          productCount: 1,
          onViewProducts: () {},
        ),
      ],
    ),
  ),
);
