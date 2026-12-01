import 'package:flutter/material.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../data/product_models.dart';
import '../data/products_repository.dart';

class ProductCategoriesScreen extends StatefulWidget {
  const ProductCategoriesScreen({super.key, required this.repository});

  final ProductsRepository repository;

  @override
  State<ProductCategoriesScreen> createState() =>
      _ProductCategoriesScreenState();
}

class _ProductCategoriesScreenState extends State<ProductCategoriesScreen> {
  late Future<List<ProductCategory>> _categories;

  @override
  void initState() {
    super.initState();
    _categories = widget.repository.listCategories();
  }

  Future<void> _reload() async {
    final request = widget.repository.listCategories();
    setState(() {
      _categories = request;
    });
    await waitForRefresh(request);
  }

  Future<void> _edit({
    ProductCategory? category,
    ProductSubcategory? subcategory,
    required bool isSubcategory,
  }) async {
    final formKey = GlobalKey<FormState>();
    var name = isSubcategory ? subcategory?.name ?? '' : category?.name ?? '';
    final editing = isSubcategory ? subcategory != null : category != null;
    final kind = isSubcategory ? 'subcategoría' : 'categoría';
    var saving = false;
    String? errorMessage;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: !saving,
          child: AlertDialog(
            title: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .secondaryContainer,
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onSecondaryContainer,
                  child: const Icon(Icons.account_tree_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(editing ? 'Editar $kind' : 'Nueva $kind')),
              ],
            ),
            scrollable: true,
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isSubcategory) ...[
                    Text(category!.name),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    initialValue: name,
                    autofocus: true,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Escribe un nombre.'
                        : null,
                    onSaved: (value) => name = value!.trim(),
                  ),
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: saving
                    ? null
                    : () async {
                        if (saving || !formKey.currentState!.validate()) return;
                        formKey.currentState!.save();
                        setDialogState(() {
                          saving = true;
                          errorMessage = null;
                        });
                        try {
                          if (isSubcategory) {
                            await widget.repository.saveSubcategory(
                              category!.id,
                              name,
                              id: subcategory?.id,
                            );
                          } else {
                            await widget.repository.saveCategory(
                              name,
                              id: category?.id,
                            );
                          }
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (error) {
                          if (!context.mounted) return;
                          setDialogState(() {
                            saving = false;
                            errorMessage = error is ApiException
                                ? error.message
                                : 'No se pudo guardar.';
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
    if (saved == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) => AdminShellPage(
    title: 'Categorías y subcategorías',
    leading: IconButton(
      tooltip: 'Volver',
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.arrow_back_rounded),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(isSubcategory: false),
      icon: const Icon(Icons.add_circle_outline_rounded),
      label: const Text('Nueva categoría'),
    ),
    body: RefreshableBody(
      onRefresh: _reload,
      child: FutureBuilder<List<ProductCategory>>(
        future: _categories,
        builder: (context, snapshot) {
          final refreshing = snapshot.connectionState != ConnectionState.done;
          if (refreshing && !snapshot.hasData) {
            return const RefreshPlaceholder(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return RefreshPlaceholder(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No se pudieron cargar las categorías.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }
          final categories = snapshot.requireData;
          if (categories.isEmpty && !refreshing) {
            return const RefreshPlaceholder(
              child: Center(child: Text('Aún no hay categorías.')),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (refreshing)
                const LinearProgressIndicator(
                  semanticsLabel: 'Actualizando categorías',
                ),
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.md),
                  child: AppCard(
                    key: ValueKey(category.id),
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      key: PageStorageKey(category.id),
                      leading: const Icon(Icons.account_tree_outlined),
                      title: Text(category.name),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton.tonalIcon(
                              icon: const Icon(Icons.drive_file_rename_outline),
                              label: const Text('Editar categoría'),
                              onPressed: () => _edit(
                                category: category,
                                isSubcategory: false,
                              ),
                            ),
                          ),
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 24,
                          ),
                          title: Text(
                            'Subcategorías',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          subtitle: category.subcategories.isEmpty
                              ? const Text('Aún no hay subcategorías.')
                              : null,
                        ),
                        for (final subcategory in category.subcategories)
                          ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.only(
                              left: 32,
                              right: 16,
                            ),
                            leading: const Icon(Icons.subdirectory_arrow_right),
                            title: Text(subcategory.name),
                            trailing: IconButton(
                              tooltip: 'Editar subcategoría',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _edit(
                                category: category,
                                subcategory: subcategory,
                                isSubcategory: true,
                              ),
                            ),
                          ),
                        ListTile(
                          leading: const Icon(Icons.add),
                          title: const Text('Nueva subcategoría'),
                          onTap: () =>
                              _edit(category: category, isSubcategory: true),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
