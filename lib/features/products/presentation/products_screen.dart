import 'dart:ui' show ImageFilter;

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/media/media_providers.dart';
import 'package:pirry_ledger_core/features/media/product_image_sync.dart';
import 'package:pirry_ledger_core/features/media/product_image_thumbnail.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'catalog_heading.dart';
import 'catalog_primary_action.dart';
import 'new_product_dialog.dart';
import 'product_card.dart';
import 'product_categories_screen.dart';
import 'product_photo_picker.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  List<Product> _products = const [];
  bool _loading = true;
  final _updatingAvailability = <String>{};
  final _searchController = TextEditingController();
  String? _error;
  List<ProductCategory> _categories = const [];
  String _categoryFilter = '';

  int _categoryLoadVersion = 0;
  Future<void> _loadCategories() async {
    final requestVersion = ++_categoryLoadVersion;
    try {
      final categories = await ref
          .read(productsRepositoryProvider)
          .listCategories();
      if (mounted && requestVersion == _categoryLoadVersion) {
        setState(() => _categories = categories);
      }
    } catch (_) {
      // Conserva las últimas categorías válidas si la consulta falla.
    }
  }

  Future<void> _manageCategories({BuildContext? dialogContext}) async {
    final repository = ref.read(productsRepositoryProvider);
    final selection = dialogContext == null && GoRouter.maybeOf(context) != null
        ? await context.push<String>('/products/categories')
        : await Navigator.of(dialogContext ?? context).push<String>(
            MaterialPageRoute(
              builder: (_) => ProductCategoriesScreen(
                repository: repository,
                showProducts: dialogContext == null,
              ),
            ),
          );
    if (!mounted) return;
    await Future.wait([_loadCategories(), if (selection != null) _load()]);
    if (!mounted || selection == null) return;
    setState(() {
      _searchController.clear();
      _categoryFilter = selection;
    });
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
    _syncImages();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Trae las fotos del catalogo. La pantalla no espera a que terminen: si
  /// la sincronizacion falla, el catalogo se muestra igual, sin imagenes.
  Future<void> _syncImages() async {
    final ok = await syncProductImages(ref);
    if (!mounted || !ok) return;
    setState(() {});
  }

  void _aviso(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _products.isEmpty;
      _error = null;
    });
    try {
      final list = await ref.read(productsRepositoryProvider).list();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _products = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = switch (e) {
          ApiException(:final statusCode) when statusCode != null =>
            'No se pudieron cargar los productos. ${e.message} (HTTP $statusCode)',
          ApiException(:final message) => message,
          _ => 'No se pudo leer el catálogo de productos.',
        };
        _loading = false;
      });
    }
  }

  Future<void> _createProduct() async {
    final repository = ref.read(productsRepositoryProvider);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Stack(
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
          NewProductDialog(
            loadCategories: repository.listCategories,
            createProduct: repository.create,
            setActive: repository.setActive,
            uploadPhoto: (id, path) => ref
                .read(productImagesAdminRepositoryProvider)
                .upload(productId: id, filePath: path),
            manageCategories: (context) =>
                _manageCategories(dialogContext: context),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      await _load();
      await _syncImages();
    }
  }

  Future<void> _editProduct(Product existing) async {
    final form = GlobalKey<FormState>();
    var name = existing.name;
    var description = existing.description ?? '';
    var price = existing.price;
    final repository = ref.read(productsRepositoryProvider);
    Future<List<ProductCategory>>? categories;
    var subcategoryId = existing.subcategoryId;
    String? selectedCategoryId;
    var classificationChanged = false;
    var saving = false;
    String? saveError;
    final colors = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => PopScope(
          canPop: !saving,
          child: AlertDialog(
            backgroundColor: colors.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 12,
            shadowColor: colors.shadow.withValues(alpha: .30),
            scrollable: true,
            title: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.surfaceContainerHigh,
                    colors.primaryContainer,
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .secondaryContainer,
                      foregroundColor: Theme.of(context)
                          .colorScheme
                          .onSecondaryContainer,
                      child: const Icon(Icons.restaurant_menu_rounded),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Editar producto')),
                  ],
                ),
              ),
            ),
            content: SizedBox(
              width: 400,
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      initialValue: name,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      textInputAction: TextInputAction.next,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Escribe el nombre del producto.'
                          : null,
                      onSaved: (value) => name = value!.trim(),
                    ),
                    const SizedBox(height: 14),
                    FutureBuilder<List<ProductCategory>>(
                      future: categories ??= repository.listCategories(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Cargando categorías…'),
                              LinearProgressIndicator(),
                            ],
                          );
                        }
                        if (snapshot.hasError) {
                          return Column(
                            children: [
                              const Text(
                                'No se pudieron cargar las categorías.',
                              ),
                              TextButton(
                                onPressed: saving
                                    ? null
                                    : () => setDialogState(() {
                                        categories = repository
                                            .listCategories();
                                      }),
                                child: const Text('Reintentar'),
                              ),
                            ],
                          );
                        }
                        final items = snapshot.requireData;
                        if (items.isEmpty) {
                          return const InputDecorator(
                            decoration: InputDecoration(labelText: 'Categoría'),
                            child: Text(
                              'Sin categoría · No hay categorías registradas',
                            ),
                          );
                        }
                        ProductCategory? category;
                        for (final item in items) {
                          if (classificationChanged
                              ? item.id == selectedCategoryId
                              : item.subcategories.any(
                                  (sub) => sub.id == subcategoryId,
                                )) {
                            category = item;
                            break;
                          }
                        }
                        final subcategories =
                            category?.subcategories ??
                            const <ProductSubcategory>[];
                        return Column(
                          children: [
                            InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Categoría',
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: category?.id ?? '',
                                  items: [
                                    const DropdownMenuItem(
                                      value: '',
                                      child: Text('Sin categoría'),
                                    ),
                                    for (final item in items)
                                      DropdownMenuItem(
                                        value: item.id,
                                        child: Text(item.name),
                                      ),
                                  ],
                                  onChanged: saving
                                      ? null
                                      : (value) => setDialogState(() {
                                          classificationChanged = true;
                                          selectedCategoryId = value;
                                          subcategoryId = null;
                                        }),
                                ),
                              ),
                            ),
                            if (category != null) ...[
                              const SizedBox(height: 14),
                              InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Subcategoría',
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value:
                                        subcategories.any(
                                          (item) => item.id == subcategoryId,
                                        )
                                        ? subcategoryId
                                        : '',
                                    items: [
                                      DropdownMenuItem(
                                        value: '',
                                        child: Text(
                                          subcategories.isEmpty
                                              ? 'No hay subcategorías'
                                              : 'Sin subcategoría',
                                        ),
                                      ),
                                      for (final item in subcategories)
                                        DropdownMenuItem(
                                          value: item.id,
                                          child: Text(item.name),
                                        ),
                                    ],
                                    onChanged: saving || subcategories.isEmpty
                                        ? null
                                        : (value) => setDialogState(() {
                                            classificationChanged = true;
                                            selectedCategoryId = category!.id;
                                            subcategoryId = value == ''
                                                ? null
                                                : value;
                                          }),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                await _manageCategories(dialogContext: ctx);
                                if (!ctx.mounted) return;
                                setDialogState(() {
                                  categories = repository.listCategories();
                                });
                              },
                        icon: const Icon(Icons.category_outlined),
                        label: const Text('Gestionar categorías'),
                      ),
                    ),
                    TextFormField(
                      initialValue: description,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                      ),
                      minLines: 2,
                      maxLines: 4,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Escribe la descripción del producto.'
                          : null,
                      onSaved: (value) => description = (value ?? '').trim(),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      initialValue: existing.price.toStringAsFixed(2),
                      decoration: const InputDecoration(
                        labelText: 'Precio',
                        prefixText: 'RD\$ ',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final amount = double.tryParse(
                          (value ?? '').trim().replaceAll(',', '.'),
                        );
                        return amount == null || !amount.isFinite || amount <= 0
                            ? 'Escribe un precio mayor que cero.'
                            : null;
                      },
                      onSaved: (value) => price = double.parse(
                        value!.trim().replaceAll(',', '.'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (saveError != null)
                      Text(saveError!, style: TextStyle(color: colors.error)),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: saving
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        form.currentState!.save();
                        setDialogState(() {
                          saving = true;
                          saveError = null;
                        });
                        try {
                          await repository.update(
                            id: existing.id,
                            name: name,
                            description: description,
                            price: price,
                            subcategoryId: subcategoryId,
                          );
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (error) {
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            saving = false;
                            saveError = error is ApiException
                                ? error.message
                                : 'No se pudo guardar el producto.';
                          });
                        }
                      },
                icon: const Icon(Icons.save_outlined),
                label: Text(saving ? 'Guardando…' : 'Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _toggle(Product product) async {
    if (!_updatingAvailability.add(product.id)) return;
    setState(() {});
    try {
      final updated = await ref
          .read(productsRepositoryProvider)
          .setActive(product.id, !product.isActive);
      if (!mounted) return;
      setState(() {
        _products = [
          for (final item in _products)
            if (item.id == updated.id) updated else item,
        ];
      });
      await _load();
    } catch (error) {
      _aviso(
        error is ApiException
            ? error.message
            : 'No se pudo cambiar la disponibilidad.',
      );
    } finally {
      if (mounted) setState(() => _updatingAvailability.remove(product.id));
    }
  }

  Future<void> _imageMenu(Product product) async {
    final action = await showProductPhotoOptions(
      context,
      canRemove: product.imageKey != null,
    );
    if (!mounted || action == null) return;
    if (action == ProductPhotoAction.remove) {
      await _removeImage(product);
      return;
    }

    try {
      final photo = await pickProductPhoto(action);
      if (!mounted || photo == null) return;
      await ref
          .read(productImagesAdminRepositoryProvider)
          .upload(productId: product.id, filePath: photo.path);
      await _load();
      await _syncImages();
      _aviso('Foto actualizada.');
    } on FormatException catch (error) {
      _aviso(error.message);
    } on ApiException catch (error) {
      _aviso(error.message);
    } catch (_) {
      _aviso('No se pudo subir la foto.');
    }
  }

  Future<void> _removeImage(Product p) async {
    try {
      await ref.read(productImagesAdminRepositoryProvider).remove(p.id);
      await _load();
      await _syncImages();
      _aviso('Foto quitada.');
    } on ApiException catch (e) {
      _aviso(e.message);
    } catch (_) {
      _aviso('No se pudo quitar la foto.');
    }
  }

  Future<void> _refresh() async {
    await Future.wait<void>([_load(), _loadCategories(), _syncImages()]);
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final categoryBySubcategory = {
      for (final category in _categories)
        for (final subcategory in category.subcategories)
          subcategory.id: category,
    };
    final products = _products.where((product) {
      final matchesSearch =
          product.name.toLowerCase().contains(query) ||
          (product.description ?? '').toLowerCase().contains(query);
      return matchesSearch &&
          switch (_categoryFilter) {
            '' => true,
            unclassifiedProductFilter => product.subcategoryId == null,
            _ =>
              categoryBySubcategory[product.subcategoryId]?.id ==
                  _categoryFilter,
          };
    }).toList();
    final activeCount = products.where((product) => product.isActive).length;
    final productLabel = products.length == 1 ? 'producto' : 'productos';
    final activeLabel = activeCount == 1 ? 'activo' : 'activos';

    final colors = Theme.of(context).colorScheme;
    final shellBack = AdminShellHeaderScope.backActionOf(context);
    const searchBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      borderSide: BorderSide.none,
    );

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
                child: ProductsHeading(
                  onBack: shellBack ?? () => Navigator.of(context).maybePop(),
                  onCategories: _manageCategories,
                ),
              ),
              Expanded(
                child: RefreshableBody(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    slivers: [
                      if (_loading)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: CircularProgressIndicator(
                              semanticsLabel: 'Cargando productos',
                            ),
                          ),
                        )
                      else ...[
                        if (_error == null || _products.isNotEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpace.screen,
                              AppSpace.sm,
                              AppSpace.screen,
                              AppSpace.sm,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpace.sm,
                                children: [
                                  TextField(
                                    controller: _searchController,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      hintText: 'Buscar producto',
                                      prefixIcon: const Icon(Icons.search),
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      enabledBorder: searchBorder,
                                      focusedBorder: searchBorder.copyWith(
                                        borderSide: BorderSide(
                                          color: colors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      spacing: AppSpace.xs,
                                      children: [
                                        _filterChip('', 'Todas'),
                                        _filterChip(
                                          unclassifiedProductFilter,
                                          'Sin categoría',
                                        ),
                                        for (final category in _categories)
                                          _filterChip(
                                            category.id,
                                            category.name,
                                          ),
                                      ],
                                    ),
                                  ),
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      '${products.length} $productLabel · '
                                      '$activeCount $activeLabel',
                                      style: AppType.body.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_error != null)
                          SliverPadding(
                            padding: const EdgeInsets.all(AppSpace.screen),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                spacing: AppSpace.xs,
                                children: [
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      _error!,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _refresh,
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (products.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.all(AppSpace.screen),
                            sliver: SliverToBoxAdapter(
                              child: Center(
                                child: Text(
                                  _products.isEmpty
                                      ? 'Sin productos.'
                                      : 'No se encontraron productos.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.screen,
                            0,
                            AppSpace.screen,
                            AppSpace.md,
                          ),
                          sliver: SliverList.separated(
                            itemCount: products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpace.sm),
                            itemBuilder: (context, index) {
                              final product = products[index];
                              return ProductCard(
                                key: ValueKey(product.id),
                                product: product,
                                categoryName: product.subcategoryId == null
                                    ? 'Sin categoría'
                                    : categoryBySubcategory[product
                                                  .subcategoryId]
                                              ?.name ??
                                          'Categoría no disponible',
                                photo: (product.imageKey?.isNotEmpty ?? false)
                                    ? ProductImageThumbnail(
                                        key: ValueKey(product.imageKey),
                                        imageKey: product.imageKey,
                                        size: ProductCard.photoSize,
                                      )
                                    : null,
                                onPhoto: () => _imageMenu(product),
                                onEdit: () => _editProduct(product),
                                onToggle:
                                    _updatingAvailability.contains(product.id)
                                    ? null
                                    : (_) => _toggle(product),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              CatalogPrimaryAction(
                label: 'Nuevo producto',
                onPressed: _createProduct,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label) => AppFilterChip(
    label: label,
    selected: _categoryFilter == id,
    onSelected: (_) => setState(() => _categoryFilter = id),
    selectedBackgroundColor: AppColors.brandPanel,
    selectedForegroundColor: AppColors.onSurface,
  );
}
