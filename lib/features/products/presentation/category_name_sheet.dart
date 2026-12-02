import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/admin_theme.dart';

class CategoryNameSheet extends StatefulWidget {
  const CategoryNameSheet({
    required this.onSave,
    this.initialName,
    this.parentCategoryName,
    super.key,
  });

  final Future<void> Function(String name) onSave;
  final String? initialName;
  final String? parentCategoryName;

  @override
  State<CategoryNameSheet> createState() => _CategoryNameSheetState();
}

class _CategoryNameSheetState extends State<CategoryNameSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);
  bool _saving = false;
  String? _error;

  String get _kind =>
      widget.parentCategoryName == null ? 'categoría' : 'subcategoría';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final name = _name.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(name);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'No se pudo guardar la $_kind.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.listRow)),
      borderSide: BorderSide(color: AppColors.danger),
    );
    final cancel = FilledButton.tonal(
      onPressed: _saving ? null : () => Navigator.pop(context),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.surfaceHighest,
        foregroundColor: AppColors.onSurface,
        minimumSize: const Size(0, AppSize.primaryButton),
        shape: const StadiumBorder(),
        textStyle: AppType.section,
      ),
      child: const Text('Cancelar'),
    );
    final save = FilledButton.icon(
      onPressed: _saving ? null : _save,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brandPanel,
        foregroundColor: AppColors.onSurface,
        minimumSize: const Size(0, AppSize.primaryButton),
        shape: const StadiumBorder(),
        textStyle: AppType.section,
      ),
      icon: const Icon(Icons.save_outlined),
      label: Text(_saving ? 'Guardando…' : 'Guardar'),
    );
    final stackActions =
        MediaQuery.textScalerOf(context).scale(AppType.bodySize) > 20;

    return PopScope<bool>(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: AppBottomSheet(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.md,
                children: [
                  Center(
                    child: Container(
                      width: AppSpace.xl + AppSpace.xs,
                      height: AppSpace.xxs,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    spacing: AppSpace.sm,
                    children: [
                      const CircleAvatar(
                        radius: AppSize.touchTarget / 2,
                        backgroundColor: AppColors.surfaceHighest,
                        foregroundColor: AppColors.danger,
                        child: Icon(Icons.account_tree_outlined),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            widget.initialName == null
                                ? 'Nueva $_kind'
                                : 'Editar $_kind',
                            style: AppType.title,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.parentCategoryName case final parentName?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceHighest,
                          borderRadius: BorderRadius.all(
                            Radius.circular(AppRadius.pill),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.md,
                            vertical: AppSpace.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: AppSpace.xs,
                            children: [
                              const Icon(
                                Icons.account_tree_outlined,
                                color: AppColors.danger,
                                size: AppSpace.md,
                              ),
                              Flexible(
                                child: Text(
                                  parentName,
                                  style: AppType.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.xs,
                    children: [
                      const ExcludeSemantics(
                        child: Text('Nombre', style: AppType.body),
                      ),
                      Semantics(
                        label: 'Nombre',
                        child: TextFormField(
                          controller: _name,
                          enabled: !_saving,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _save(),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? 'Escribe un nombre.'
                              : null,
                          decoration: InputDecoration(
                            hintText: widget.parentCategoryName == null
                                ? 'Ej. Bebidas'
                                : 'Nombre de la subcategoría',
                            filled: true,
                            fillColor: AppColors.surface,
                            contentPadding: const EdgeInsets.all(AppSpace.md),
                            border: fieldBorder,
                            enabledBorder: fieldBorder,
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(AppRadius.listRow),
                              ),
                              borderSide: BorderSide(
                                color: AppColors.danger,
                                width: 2,
                              ),
                            ),
                            errorMaxLines: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error case final message?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  if (stackActions)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.xs,
                      children: [cancel, save],
                    )
                  else
                    Row(
                      spacing: AppSpace.sm,
                      children: [
                        Expanded(flex: 3, child: cancel),
                        Expanded(flex: 4, child: save),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@Preview(name: 'Nueva categoría', group: 'Productos', size: Size(390, 420))
Widget newCategorySheetPreview() => _categorySheetPreview();

@Preview(name: 'Editar categoría', group: 'Productos', size: Size(390, 420))
Widget editCategorySheetPreview() =>
    _categorySheetPreview(initialName: 'Hamburguesas');

@Preview(name: 'Nueva subcategoría', group: 'Productos', size: Size(390, 420))
Widget newSubcategorySheetPreview() =>
    _categorySheetPreview(parentCategoryName: 'Hamburguesas');

@Preview(name: 'Editar subcategoría', group: 'Productos', size: Size(390, 420))
Widget editSubcategorySheetPreview() => _categorySheetPreview(
  initialName: 'Pollo',
  parentCategoryName: 'Hamburguesas',
);

Widget _categorySheetPreview({
  String? initialName,
  String? parentCategoryName,
}) => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: AppColors.surfaceHigh,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        child: CategoryNameSheet(
          initialName: initialName,
          parentCategoryName: parentCategoryName,
          onSave: (_) async {},
        ),
      ),
    ),
  ),
);
