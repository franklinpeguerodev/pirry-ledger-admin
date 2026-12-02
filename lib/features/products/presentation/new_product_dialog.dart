import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../shared/widgets/admin_theme.dart';
import '../data/product_models.dart';
import 'product_photo_picker.dart';

class NewProductDialog extends StatefulWidget {
  const NewProductDialog({
    required this.loadCategories,
    required this.createProduct,
    required this.setActive,
    required this.uploadPhoto,
    required this.manageCategories,
    super.key,
  });

  final Future<List<ProductCategory>> Function() loadCategories;
  final Future<Product> Function({
    required String name,
    required String description,
    required double price,
    required String? subcategoryId,
  })
  createProduct;
  final Future<Product> Function(String id, bool active) setActive;
  final Future<void> Function(String id, String path) uploadPhoto;
  final Future<void> Function(BuildContext context) manageCategories;

  @override
  State<NewProductDialog> createState() => _NewProductDialogState();
}

class _NewProductDialogState extends State<NewProductDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  late Future<List<ProductCategory>> _categories;
  Product? _created;
  String? _categoryId;
  String? _subcategoryId;
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _active = true;
  bool _saving = false;
  bool _picking = false;
  String? _saveError;
  String? _classificationError;

  bool get _canEdit => !_saving && _created == null;
  double? get _amount =>
      double.tryParse(_price.text.trim().replaceAll(',', '.'));

  @override
  void initState() {
    super.initState();
    _categories = widget.loadCategories();
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop(_created != null);

  Future<void> _manageCategories() async {
    FocusScope.of(context).unfocus();
    await widget.manageCategories(context);
    if (mounted) setState(() => _categories = widget.loadCategories());
  }

  Future<void> _pickPhoto() async {
    if (_saving || _picking) return;
    FocusScope.of(context).unfocus();
    setState(() => _picking = true);
    try {
      final action = await showProductPhotoOptions(
        context,
        canRemove: _photo != null,
      );
      if (!mounted || action == null) return;
      if (action == ProductPhotoAction.remove) {
        setState(() {
          _photo = null;
          _photoBytes = null;
          if (_created == null) _saveError = null;
        });
        return;
      }
      final photo = await pickProductPhoto(action);
      if (!mounted || photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = photo;
        _photoBytes = bytes;
        if (_created == null) _saveError = null;
      });
    } on FormatException catch (error) {
      if (mounted) _showPhotoError(error.message);
    } catch (_) {
      if (mounted) _showPhotoError('No se pudo abrir la foto.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showPhotoError(String message) {
    setState(() {
      _saveError = _created == null
          ? message
          : 'El producto ya fue creado. $message';
    });
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    final validFields = _created != null || _form.currentState!.validate();
    final needsSubcategory = _categoryId != null && _subcategoryId == null;
    setState(() {
      _classificationError = needsSubcategory
          ? 'Selecciona una subcategoría para asignar el producto.'
          : null;
    });
    if (!validFields || needsSubcategory) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    var failureMessage = 'No se pudo guardar el producto.';
    try {
      // Conserva el ID confirmado para reintentar los pasos pendientes.
      var product =
          _created ??
          await widget.createProduct(
            name: _name.text.trim(),
            description: _description.text.trim(),
            price: _amount!,
            subcategoryId: _subcategoryId,
          );
      if (!mounted) return;
      _created = product;

      if (product.isActive != _active) {
        failureMessage = 'No se pudo guardar la disponibilidad elegida.';
        product = await widget.setActive(product.id, _active);
        if (!mounted) return;
        _created = product;
      }
      if (_photo case final photo?) {
        failureMessage = 'No se pudo subir la foto.';
        await widget.uploadPhoto(product.id, photo.path);
      }
      if (mounted) _close();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        final detail = error is ApiException ? error.message : '';
        _saveError = [
          if (_created != null) 'El producto ya fue creado.',
          failureMessage,
          if (detail.isNotEmpty) detail,
        ].join(' ');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: !_saving && !_picking && _created == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && !_picking && _created != null) _close();
      },
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.lg,
        ),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.clear,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 520,
          height: 828,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final header = _buildHeader();
              final form = _buildForm();
              final footer = _buildFooter();
              if (constraints.maxHeight < 380) {
                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, form, footer],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: SingleChildScrollView(child: form)),
                  footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.primaryContainer, AppColors.surface],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        spacing: AppSpace.sm,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.brandPanel,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
            ),
            child: SizedBox.square(
              dimension: AppSize.touchTarget,
              child: Icon(Icons.restaurant, color: AppColors.onSurface),
            ),
          ),
          const Expanded(child: Text('Nuevo producto', style: AppType.title)),
          IconButton.filledTonal(
            tooltip: 'Cerrar',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceHighest,
              minimumSize: const Size.square(AppSize.touchTarget),
            ),
            onPressed: _saving || _picking ? null : _close,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    ),
  );

  Widget _buildForm() => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.md,
      AppSpace.xs,
      AppSpace.md,
      AppSpace.md,
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stack =
                  constraints.maxWidth < 260 ||
                  MediaQuery.textScalerOf(context).scale(AppType.bodySize) > 20;
              final photo = _PhotoField(
                bytes: _photoBytes,
                onPressed: _saving || _picking ? null : _pickPhoto,
              );
              final identity = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.sm,
                children: [
                  _field(
                    label: 'Nombre',
                    hint: 'Nombre del producto',
                    controller: _name,
                    validator: _required('Escribe el nombre del producto.'),
                  ),
                  _field(
                    label: 'Precio',
                    hint: '0.00',
                    controller: _price,
                    monetary: true,
                    validator: (_) {
                      final amount = _amount;
                      return amount == null || !amount.isFinite || amount <= 0
                          ? 'Escribe un precio mayor que cero.'
                          : null;
                    },
                  ),
                ],
              );
              return stack
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.sm,
                      children: [photo, identity],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.sm,
                      children: [
                        SizedBox(width: 108, child: photo),
                        Expanded(child: identity),
                      ],
                    );
            },
          ),
          _buildClassification(),
          _field(
            label: 'Descripción',
            hint: 'Ingredientes, tamaño, notas…',
            controller: _description,
            multiline: true,
            validator: _required('Escribe la descripción del producto.'),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.xs,
              ),
              child: Row(
                spacing: AppSpace.xs,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.xxs,
                      children: [
                        const Text('Producto activo', style: AppType.section),
                        Text(
                          _active ? 'Disponible para vender' : 'Fuera de venta',
                          style: AppType.body.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: 'Producto activo',
                    child: Switch(
                      value: _active,
                      onChanged: _canEdit
                          ? (value) => setState(() => _active = value)
                          : null,
                      activeThumbColor: AppColors.primaryContainer,
                      activeTrackColor: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  String? Function(String?) _required(String message) =>
      (value) => (value ?? '').trim().isEmpty ? message : null;

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required FormFieldValidator<String> validator,
    bool monetary = false,
    bool multiline = false,
  }) {
    final radius = multiline ? AppRadius.lg : AppRadius.pill;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide.none,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        ExcludeSemantics(child: _label(label)),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            enabled: _canEdit,
            keyboardType: monetary
                ? const TextInputType.numberWithOptions(decimal: true)
                : multiline
                ? TextInputType.multiline
                : TextInputType.text,
            textInputAction: multiline
                ? TextInputAction.newline
                : TextInputAction.next,
            minLines: multiline ? 3 : 1,
            maxLines: multiline ? 5 : 1,
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: AppColors.surfaceHighest,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.md,
              ),
              prefixIconConstraints: monetary ? const BoxConstraints() : null,
              prefixIcon: monetary
                  ? const Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: AppSpace.md,
                        end: AppSpace.xs,
                      ),
                      child: Text(
                        'RD\$',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : null,
              border: border,
              enabledBorder: border,
              disabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.danger),
              ),
              errorBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.danger),
              ),
              errorMaxLines: 3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsetsDirectional.only(start: AppSpace.xxs),
    child: Text(
      text.toUpperCase(),
      style: AppType.body.copyWith(
        color: AppColors.onSurfaceVariant,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _buildClassification() => FutureBuilder<List<ProductCategory>>(
    future: _categories,
    builder: (context, snapshot) {
      final categories = snapshot.data ?? const <ProductCategory>[];
      final subcategories =
          categories
              .where((category) => category.id == _categoryId)
              .firstOrNull
              ?.subcategories ??
          const <ProductSubcategory>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Row(
            spacing: AppSpace.xs,
            children: [
              Expanded(child: _label('Categoría')),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _canEdit ? _manageCategories : null,
                    icon: const Icon(Icons.account_tree_outlined),
                    label: const Text('Gestionar'),
                  ),
                ),
              ),
            ],
          ),
          if (snapshot.connectionState != ConnectionState.done)
            const LinearProgressIndicator(
              semanticsLabel: 'Cargando categorías',
            ),
          if (snapshot.hasError)
            Row(
              children: [
                const Expanded(
                  child: Text('No se pudieron cargar las categorías.'),
                ),
                TextButton(
                  onPressed: _canEdit
                      ? () => setState(
                          () => _categories = widget.loadCategories(),
                        )
                      : null,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          Wrap(
            spacing: AppSpace.xs,
            children: [
              _chip(
                'Sin categoría',
                _categoryId == null,
                () => _selectCategory(null),
              ),
              for (final category in categories)
                _chip(
                  category.name,
                  category.id == _categoryId,
                  () => _selectCategory(category.id),
                ),
            ],
          ),
          if (_categoryId != null) ...[
            const SizedBox(height: AppSpace.xs),
            _label('Subcategoría'),
            if (snapshot.hasData && subcategories.isEmpty)
              const Text('Aún no hay subcategorías.'),
            Wrap(
              spacing: AppSpace.xs,
              children: [
                for (final subcategory in subcategories)
                  _chip(
                    subcategory.name,
                    subcategory.id == _subcategoryId,
                    () => setState(() {
                      _subcategoryId = subcategory.id;
                      _classificationError = null;
                    }),
                  ),
              ],
            ),
            if (_classificationError != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _classificationError!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
          ],
        ],
      );
    },
  );

  Widget _chip(String label, bool selected, VoidCallback select) =>
      AppFilterChip(
        label: label,
        selected: selected,
        onSelected: _canEdit ? (_) => select() : null,
        selectedBackgroundColor: AppColors.brandPanel,
        selectedForegroundColor: AppColors.onSurface,
      );

  void _selectCategory(String? id) {
    if (_categoryId == id) return;
    setState(() {
      _categoryId = id;
      _subcategoryId = null;
      _classificationError = null;
    });
  }

  Widget _buildFooter() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 1, color: AppColors.surfaceHighest),
      Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.xs,
          children: [
            if (_saveError != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _saveError!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            Row(
              spacing: AppSpace.xs,
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _saving || _picking ? null : _close,
                    child: Text(_created == null ? 'Cancelar' : 'Cerrar'),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _saving || _picking ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Guardando…' : 'Guardar'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandPanel,
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.fromHeight(AppSize.primaryButton),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xs,
                      ),
                      textStyle: AppType.section,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class _PhotoField extends StatelessWidget {
  const _PhotoField({required this.bytes, required this.onPressed});

  final Uint8List? bytes;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _PhotoOutline(),
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.danger,
        minimumSize: const Size.fromHeight(144),
        padding: const EdgeInsets.all(AppSpace.xs),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
        side: BorderSide.none,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.xs,
        children: [
          if (bytes case final photo?)
            ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.sm),
              ),
              child: Image.memory(
                photo,
                height: 84,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              ),
            )
          else
            const Icon(Icons.photo_camera_outlined),
          Text(
            bytes == null ? 'Agregar foto' : 'Cambiar foto',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _PhotoOutline extends CustomPainter {
  const _PhotoOutline();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 1) return;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          const Radius.circular(AppRadius.lg),
        ),
      );
    final paint = Paint()
      ..color = AppColors.brandPanel.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outline = path.computeMetrics().first;
    for (
      double position = 0;
      position < outline.length;
      position += AppSpace.xs
    ) {
      canvas.drawPath(
        outline.extractPath(position, position + AppSpace.xxs),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PhotoOutline oldDelegate) => false;
}

@Preview(name: 'Nuevo producto', group: 'Productos', size: Size(390, 844))
@Preview(
  name: 'Nuevo producto en tablet',
  group: 'Productos',
  size: Size(800, 1280),
)
Widget newProductPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: NewProductDialog(
      loadCategories: () async => const [
        ProductCategory(
          id: 'burgers',
          name: 'Hamburguesas',
          subcategories: [
            ProductSubcategory(id: 'chicken', name: 'Pollo'),
            ProductSubcategory(id: 'beef', name: 'Res'),
          ],
        ),
      ],
      createProduct:
          ({
            required name,
            required description,
            required price,
            required subcategoryId,
          }) async => Product(
            id: 'preview',
            name: name,
            description: description,
            price: price,
            isActive: true,
            subcategoryId: subcategoryId,
          ),
      setActive: (id, active) async =>
          Product(id: id, name: 'Producto', price: 300, isActive: active),
      uploadPhoto: (_, _) async {},
      manageCategories: (_) async {},
    ),
  ),
);
