import '../../../core/theme/app_formatters.dart';
import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/media/media_providers.dart';
import 'package:pirry_ledger_core/features/media/product_image_sync.dart';
import 'package:pirry_ledger_core/features/media/product_image_thumbnail.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'product_categories_screen.dart';

/// El limite del backend para una foto (5 MiB).
const int maxImageBytes = 5 * 1024 * 1024;

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  List<Product> _products = const [];
  bool _loading = true;
  final _updatingAvailability = <String>{};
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

  Future<void> _manageCategories() async {
    final repository = ref.read(productsRepositoryProvider);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ProductCategoriesScreen(repository: repository),
      ),
    );
    if (mounted) await _loadCategories();
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
    _syncImages();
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

  Future<void> _createOrEdit({Product? existing}) async {
    final form = GlobalKey<FormState>();
    var name = existing?.name ?? '';
    var description = existing?.description ?? '';
    var price = existing?.price ?? 0.0;
    final repository = ref.read(productsRepositoryProvider);
    Future<List<ProductCategory>>? categories;
    var subcategoryId = existing?.subcategoryId;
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
                    Expanded(
                      child: Text(
                        existing == null ? 'Nuevo producto' : 'Editar producto',
                      ),
                    ),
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
                                await _manageCategories();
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
                      initialValue: existing?.price.toStringAsFixed(2),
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
                          if (existing == null) {
                            await repository.create(
                              name: name,
                              description: description,
                              price: price,
                              subcategoryId: subcategoryId,
                            );
                          } else {
                            await repository.update(
                              id: existing.id,
                              name: name,
                              description: description,
                              price: price,
                              subcategoryId: subcategoryId,
                            );
                          }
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

  /// El menu de la foto del producto: tomar una foto, elegirla de la galeria
  /// o quitarla.
  Future<void> _imageMenu(Product p) async {
    final accion = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galeria'),
              onTap: () => Navigator.pop(ctx, 'galeria'),
            ),
            if (p.imageKey != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Quitar foto'),
                onTap: () => Navigator.pop(ctx, 'quitar'),
              ),
          ],
        ),
      ),
    );

    if (accion == null) return;
    if (accion == 'quitar') {
      await _removeImage(p);
      return;
    }
    await _pickAndUpload(
      p,
      accion == 'camara' ? ImageSource.camera : ImageSource.gallery,
    );
  }

  /// Sube la foto elegida. El backend la valida, le quita los metadatos y
  /// guarda la version (ADR 015).
  Future<void> _pickAndUpload(Product p, ImageSource source) async {
    final elegida = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (elegida == null) return;

    final bytes = await elegida.length();
    if (bytes > maxImageBytes) {
      final megas = (bytes / (1024 * 1024)).toStringAsFixed(1);
      _aviso('La imagen pesa $megas MB. El limite es 5 MB.');
      return;
    }

    try {
      await ref
          .read(productImagesAdminRepositoryProvider)
          .upload(productId: p.id, filePath: elegida.path);
      await _load();
      await _syncImages();
      _aviso('Foto actualizada.');
    } on ApiException catch (e) {
      _aviso(e.message);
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

  String _search = "";

  Future<void> _refresh() async {
    await Future.wait<void>([_load(), _loadCategories(), _syncImages()]);
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final matchingSubcategories = {
      for (final category in _categories)
        if (category.id == _categoryFilter)
          for (final subcategory in category.subcategories) subcategory.id,
    };
    final products = _products
        .where(
          (product) =>
              (product.name.toLowerCase().contains(query) ||
                  (product.description ?? '').toLowerCase().contains(query)) &&
              switch (_categoryFilter) {
                '' => true,
                'unclassified' => product.subcategoryId == null,
                _ => matchingSubcategories.contains(product.subcategoryId),
              },
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: _manageCategories,
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onSecondaryContainer,
              ),
              icon: const Icon(Icons.account_tree_outlined, size: 18),
              label: const Text('Categorías'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createOrEdit(),
        icon: const Icon(Icons.add_circle_outline_rounded),
        label: const Text('Nuevo producto'),
      ),
      body: RefreshableBody(
        onRefresh: _refresh,
        child: _loading
            ? const RefreshPlaceholder(
                child: Center(child: CircularProgressIndicator()),
              )
            : _error != null
            ? RefreshPlaceholder(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (value) =>
                                  setState(() => _search = value),
                              decoration: const InputDecoration(
                                labelText: 'Buscar producto',
                                prefixIcon: Icon(Icons.search),
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Filtrar por categoría',
                            initialValue: _categoryFilter,
                            icon: Icon(
                              _categoryFilter.isEmpty
                                  ? Icons.filter_list
                                  : Icons.filter_list_alt,
                            ),
                            onSelected: (value) =>
                                setState(() => _categoryFilter = value),
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: '',
                                child: Text('Todas las categorías'),
                              ),
                              const PopupMenuItem(
                                value: 'unclassified',
                                child: Text('Sin categoría'),
                              ),
                              for (final category in _categories)
                                PopupMenuItem(
                                  value: category.id,
                                  child: Text(category.name),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (products.isEmpty)
                    SliverToBoxAdapter(
                      child: Center(
                        child: Text(
                          _products.isEmpty
                              ? 'Sin productos.'
                              : 'No se encontraron productos.',
                        ),
                      ),
                    ),

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    sliver: SliverList.separated(
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return _ProductCard(
                          key: ValueKey(product.id),
                          product: product,
                          onPhoto: () => _imageMenu(product),
                          onEdit: () => _createOrEdit(existing: product),
                          onToggle: _updatingAvailability.contains(product.id)
                              ? null
                              : () => _toggle(product),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onPhoto,
    required this.onEdit,
    required this.onToggle,
    super.key,
  });

  final Product product;
  final VoidCallback onPhoto;
  final VoidCallback onEdit;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPhoto = product.imageKey?.isNotEmpty ?? false;
    final description = product.description?.trim() ?? '';
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: colors.surfaceContainerHigh,
                    child: SizedBox.square(
                      dimension: 100,
                      child: hasPhoto
                          ? ProductImageThumbnail(
                              key: ValueKey(product.imageKey),
                              imageKey: product.imageKey,
                              size: 100,
                            )
                          : Icon(
                              Icons.lunch_dining_rounded,
                              color: colors.primary,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: theme.textTheme.titleMedium),
                      if (product.subcategoryId == null)
                        Text('Sin categoría', style: theme.textTheme.bodySmall),
                      if (description.isNotEmpty)
                        Text(description, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(product.price),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: product.isActive,
                      onChanged: onToggle == null ? null : (_) => onToggle!(),
                    ),
                    const SizedBox(width: 4),
                    Text(product.isActive ? 'Activo' : 'Inactivo'),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: hasPhoto ? 'Cambiar foto' : 'Agregar foto',
                      onPressed: onPhoto,
                      icon: const Icon(Icons.photo_camera_outlined),
                    ),
                    IconButton(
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
      ),
    );
  }
}
