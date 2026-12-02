import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../shared/widgets/admin_theme.dart';
import '../data/product_models.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.product,
    required this.categoryName,
    required this.onPhoto,
    required this.onEdit,
    required this.onToggle,
    this.photo,
    super.key,
  });

  static const photoSize = 92.0;

  final Product product;
  final String categoryName;
  final Widget? photo;
  final VoidCallback onPhoto;
  final VoidCallback onEdit;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    final active = product.isActive;
    final description = product.description?.trim() ?? '';
    final availability = active ? 'Activo' : 'Inactivo';
    const accent = AppColors.danger;
    const secondary = AppColors.onSurfaceVariant;
    final categoryAccent = active && product.subcategoryId != null;
    final actionStyle = IconButton.styleFrom(
      backgroundColor: AppColors.surfaceHighest,
      foregroundColor: active ? AppColors.onSurface : secondary,
      minimumSize: const Size.square(AppSize.touchTarget),
    );

    return AppCard(
      color: active
          ? AppColors.surface
          : Color.lerp(AppColors.background, AppColors.surface, .65)!,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(AppType.bodySize) > 20;
              final thumbnail = ClipRRect(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.listRow),
                ),
                child: SizedBox.square(
                  dimension: photoSize,
                  child: photo ?? const _MissingPhoto(),
                ),
              );
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xxs,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xxs,
                      children: [
                        Text(
                          product.name,
                          style: AppType.section.copyWith(
                            color: active ? AppColors.onSurface : secondary,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: categoryAccent
                                ? AppColors.primaryContainer
                                : AppColors.surfaceHighest,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.pill),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.xs,
                              vertical: AppSpace.xxs,
                            ),
                            child: Text(
                              categoryName,
                              style: AppType.caption.copyWith(
                                color: categoryAccent
                                    ? Theme.of(context).colorScheme.primary
                                    : secondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (description.isNotEmpty)
                    Text(
                      description,
                      style: AppType.body.copyWith(color: secondary),
                    ),
                  Text(
                    formatMoney(product.price),
                    style: AppType.section.copyWith(
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.sm,
                  children: [thumbnail, details],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.sm,
                children: [
                  thumbnail,
                  Expanded(child: details),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpace.xs),
          const Divider(color: AppColors.surfaceHighest),
          OverflowBar(
            spacing: AppSpace.xs,
            overflowSpacing: AppSpace.xs,
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.xs,
                children: [
                  Semantics(
                    label: 'Disponibilidad de ${product.name}',
                    child: Switch(
                      value: active,
                      onChanged: onToggle,
                      activeThumbColor: AppColors.primaryContainer,
                      activeTrackColor: accent,
                      inactiveTrackColor: AppColors.surfaceHighest,
                      inactiveThumbColor: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      availability,
                      style: AppType.body.copyWith(
                        color: active ? AppColors.onSurface : secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.xs,
                children: [
                  IconButton.filledTonal(
                    style: actionStyle,
                    tooltip: photo == null ? 'Agregar foto' : 'Cambiar foto',
                    onPressed: onPhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
                  IconButton.filledTonal(
                    style: actionStyle,
                    tooltip: 'Editar producto',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.background,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpace.xxs,
      children: [
        Icon(Icons.photo_camera_outlined, color: AppColors.onSurfaceVariant),
        Flexible(
          child: Text(
            'Sin foto',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppType.bodySize,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

@Preview(
  name: 'Tarjetas de productos',
  group: 'Productos',
  size: Size(390, 600),
)
@Preview(
  name: 'Tarjetas de productos en tablet',
  group: 'Productos',
  size: Size(720, 600),
  textScaleFactor: 2,
)
Widget productCardsPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(AppSpace.screen),
      children: [
        ProductCard(
          product: const Product(
            id: 'burger',
            name: 'La Pirry burger',
            description: 'Hamburguesa de res con cebolla caramelizada',
            price: 300,
            isActive: true,
            subcategoryId: 'burgers',
          ),
          categoryName: 'Hamburguesas',
          photo: const ColoredBox(
            color: AppColors.brandPanel,
            child: Icon(Icons.lunch_dining_rounded, color: AppColors.onSurface),
          ),
          onPhoto: () {},
          onEdit: () {},
          onToggle: (_) {},
        ),
        const SizedBox(height: AppSpace.sm),
        ProductCard(
          product: const Product(
            id: 'fries',
            name: 'Papas Pirry',
            description: 'Papas fritas crujientes con sal marina',
            price: 120,
            isActive: false,
          ),
          categoryName: 'Sin categoría',
          onPhoto: () {},
          onEdit: () {},
          onToggle: (_) {},
        ),
      ],
    ),
  ),
);
