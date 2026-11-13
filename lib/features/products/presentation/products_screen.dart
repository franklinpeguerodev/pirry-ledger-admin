import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/media/media_providers.dart';
import 'package:pirry_ledger_core/features/media/product_image_sync.dart';
import 'package:pirry_ledger_core/features/media/product_image_thumbnail.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(productsRepositoryProvider).list();
      if (!mounted) return;
      setState(() {
        _products = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  Future<void> _createOrEdit({Product? existing}) async {
    final form = GlobalKey<FormState>();
    var name = existing?.name ?? '';
    var description = existing?.description ?? '';
    var price = existing?.price ?? 0.0;
    final colors = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: colors.shadow.withValues(alpha: .30),
        scrollable: true,
        title: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.surfaceContainerHigh, colors.primaryContainer],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: pirryYellow,
                  foregroundColor: pirryBlack,
                  child: Icon(Icons.restaurant_menu_rounded),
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
                TextFormField(
                  initialValue: description,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                  ),
                  minLines: 2,
                  maxLines: 4,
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
                  onSaved: (value) =>
                      price = double.parse(value!.trim().replaceAll(',', '.')),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              form.currentState!.save();
              Navigator.pop(ctx, true);
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      if (existing == null) {
        await ref
            .read(productsRepositoryProvider)
            .create(name: name, description: description, price: price);
      } else {
        await ref
            .read(productsRepositoryProvider)
            .update(
              id: existing.id,
              name: name,
              description: description,
              price: price,
            );
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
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

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final products = _products
        .where(
          (product) =>
              product.name.toLowerCase().contains(query) ||
              (product.description ?? '').toLowerCase().contains(query),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Productos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createOrEdit(),
        icon: const Icon(Icons.add_circle_outline_rounded),
        label: const Text('Nuevo producto'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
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
            )
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: TextField(
                      onChanged: (value) => setState(() => _search = value),
                      decoration: const InputDecoration(
                        labelText: 'Buscar producto',
                        prefixIcon: Icon(Icons.search),
                      ),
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
                      if (description.isNotEmpty)
                        Text(description, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        'RD\$ ${product.price.toStringAsFixed(2)}',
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
