import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../data/product_models.dart';
import '../data/products_repository.dart';
import 'catalog_heading.dart';
import 'catalog_primary_action.dart';
import 'category_name_sheet.dart';
import 'product_category_card.dart';

const unclassifiedProductFilter = 'unclassified';

class ProductCategoriesScreen extends StatefulWidget {
  const ProductCategoriesScreen({
    super.key,
    required this.repository,
    this.showProducts = true,
  });

  final ProductsRepository repository;
  final bool showProducts;

  @override
  State<ProductCategoriesScreen> createState() =>
      _ProductCategoriesScreenState();
}

class _ProductCategoriesScreenState extends State<ProductCategoriesScreen> {
  List<ProductCategory>? _categories;
  List<Product>? _products;
  bool _categoryError = false;
  bool _productsError = false;
  int _reloadVersion = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final version = ++_reloadVersion;
    setState(() {
      _categoryError = false;
      _productsError = false;
    });
    await Future.wait([_loadCategories(version), _loadProducts(version)]);
  }

  Future<void> _loadCategories(int version) async {
    try {
      final categories = await widget.repository.listCategories();
      if (!mounted || version != _reloadVersion) return;
      setState(() => _categories = categories);
    } catch (_) {
      if (!mounted || version != _reloadVersion) return;
      setState(() => _categoryError = true);
    }
  }

  Future<void> _loadProducts(int version) async {
    try {
      final products = await widget.repository.list();
      if (!mounted || version != _reloadVersion) return;
      setState(() => _products = products);
    } catch (_) {
      if (!mounted || version != _reloadVersion) return;
      setState(() => _productsError = true);
    }
  }

  Future<void> _showNameForm({
    required Future<void> Function(String) onSave,
    String? initialName,
    String? parentCategoryName,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: false,
      barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .64),
      backgroundColor: AppColors.surfaceHigh,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (_) => CategoryNameSheet(
        initialName: initialName,
        parentCategoryName: parentCategoryName,
        onSave: onSave,
      ),
    );
    if (saved == true && mounted) await _reload();
  }

  void _viewProducts(String filter) => Navigator.of(context).pop(filter);

  @override
  Widget build(BuildContext context) {
    final categories = _categories ?? const [];
    final products = _products;
    final subcategoryCount = categories.fold(
      0,
      (count, category) => count + category.subcategories.length,
    );
    final categoryBySubcategory = {
      for (final category in categories)
        for (final subcategory in category.subcategories)
          subcategory.id: category.id,
    };
    final productCounts = <String, int>{};
    var unclassifiedCount = 0;
    for (final product in products ?? const <Product>[]) {
      final categoryId = categoryBySubcategory[product.subcategoryId];
      if (categoryId != null) {
        productCounts.update(
          categoryId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      } else if (product.subcategoryId == null) {
        unclassifiedCount++;
      }
    }
    final hasUnclassified = widget.showProducts && unclassifiedCount > 0;
    final loadingCategories = _categories == null && !_categoryError;
    final categoryLabel = categories.length == 1 ? 'categoría' : 'categorías';
    final subcategoryLabel = subcategoryCount == 1
        ? 'subcategoría'
        : 'subcategorías';

    final shellBack = AdminShellHeaderScope.backActionOf(context);
    final showEmpty =
        _categories != null && categories.isEmpty && !hasUnclassified;
    final hasStatus = showEmpty || _categoryError || _productsError;

    return Scaffold(
      resizeToAvoidBottomInset: shellBack == null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: CatalogHeading(
                  title: 'Categorías',
                  subtitle: _categories == null
                      ? null
                      : '${categories.length} $categoryLabel · '
                            '$subcategoryCount $subcategoryLabel',
                  onBack: shellBack ?? () => Navigator.of(context).maybePop(),
                ),
              ),
              Expanded(
                child: RefreshableBody(
                  onRefresh: _reload,
                  child: loadingCategories
                      ? const RefreshPlaceholder(
                          child: Center(
                            child: CircularProgressIndicator(
                              semanticsLabel: 'Cargando categorías',
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.screen,
                            AppSpace.sm,
                            AppSpace.screen,
                            AppSpace.md,
                          ),
                          itemCount:
                              categories.length +
                              (hasUnclassified ? 1 : 0) +
                              (hasStatus ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpace.sm),
                          itemBuilder: (context, index) {
                            if (hasStatus && index == 0) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpace.xs,
                                children: [
                                  if (showEmpty)
                                    const Text('Aún no hay categorías.'),
                                  if (_categoryError || _productsError) ...[
                                    Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        _categoryError
                                            ? 'No se pudieron cargar las categorías.'
                                            : 'No se pudieron actualizar los conteos de productos.',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _reload,
                                      child: const Text('Reintentar'),
                                    ),
                                  ],
                                ],
                              );
                            }
                            final categoryIndex = index - (hasStatus ? 1 : 0);
                            if (categoryIndex == categories.length) {
                              return ProductCategoryCard(
                                key: const ValueKey(unclassifiedProductFilter),
                                category: null,
                                productCount: unclassifiedCount,
                                onViewProducts: widget.showProducts
                                    ? () => _viewProducts(
                                        unclassifiedProductFilter,
                                      )
                                    : null,
                              );
                            }
                            final category = categories[categoryIndex];
                            return ProductCategoryCard(
                              key: ValueKey(category.id),
                              category: category,
                              productCount: products == null
                                  ? null
                                  : productCounts[category.id] ?? 0,
                              onEdit: () => _showNameForm(
                                initialName: category.name,
                                onSave: (name) => widget.repository
                                    .saveCategory(name, id: category.id),
                              ),
                              onViewProducts: widget.showProducts
                                  ? () => _viewProducts(category.id)
                                  : null,
                              onAddSubcategory: () => _showNameForm(
                                parentCategoryName: category.name,
                                onSave: (name) => widget.repository
                                    .saveSubcategory(category.id, name),
                              ),
                              onEditSubcategory: (subcategory) => _showNameForm(
                                initialName: subcategory.name,
                                parentCategoryName: category.name,
                                onSave: (name) =>
                                    widget.repository.saveSubcategory(
                                      category.id,
                                      name,
                                      id: subcategory.id,
                                    ),
                              ),
                            );
                          },
                        ),
                ),
              ),
              CatalogPrimaryAction(
                label: 'Nueva categoría',
                onPressed: () =>
                    _showNameForm(onSave: widget.repository.saveCategory),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
