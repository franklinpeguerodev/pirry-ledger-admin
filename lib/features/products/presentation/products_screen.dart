import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/media/media_providers.dart';
import 'package:pirry_ledger_core/features/media/product_image_sync.dart';
import 'package:pirry_ledger_core/features/media/product_image_thumbnail.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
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
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(text: existing?.price.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nuevo producto' : 'Editar producto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descripcion')),
            TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Precio'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok != true) return;
    final name = nameCtrl.text.trim();
    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
    try {
      if (existing == null) {
        await ref.read(productsRepositoryProvider).create(name: name, description: descCtrl.text.trim(), price: price);
      } else {
        await ref.read(productsRepositoryProvider).update(id: existing.id, name: name, description: descCtrl.text.trim(), price: price);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _toggle(Product p) async {
    try {
      await ref.read(productsRepositoryProvider).setActive(p.id, !p.isActive);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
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
      await ref.read(productImagesAdminRepositoryProvider).upload(
            productId: p.id,
            filePath: elegida.path,
          );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Productos')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createOrEdit(),
        child: const Icon(Icons.add),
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
                      FilledButton(onPressed: _load, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _products.isEmpty
                  ? const Center(child: Text('Sin productos.'))
                  : ListView.builder(
                      itemCount: _products.length,
                      itemBuilder: (ctx, i) {
                        final p = _products[i];
                        return ListTile(
                          leading: ProductImageThumbnail(imageKey: p.imageKey),
                          title: Text(p.name),
                          subtitle: Text('${p.description ?? ''} - \$${p.price.toStringAsFixed(2)}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(p.isActive ? Icons.check_circle : Icons.block,
                                  color: p.isActive ? Colors.green : Colors.red),
                              IconButton(
                                icon: const Icon(Icons.photo_library_outlined),
                                tooltip: p.imageKey == null ? 'Agregar foto' : 'Cambiar foto',
                                onPressed: () => _imageMenu(p),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _createOrEdit(existing: p),
                              ),
                              IconButton(
                                icon: Icon(p.isActive ? Icons.toggle_on : Icons.toggle_off),
                                onPressed: () => _toggle(p),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}