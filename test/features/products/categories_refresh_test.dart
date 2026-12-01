import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/features/products/data/products_repository.dart';
import 'package:pirry_ledger_admin/features/products/presentation/product_categories_screen.dart';
import 'package:pirry_ledger_admin/features/products/presentation/products_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';

class CatalogoSimulado extends Fake implements ProductsRepository {
  List<ProductCategory> categories = [];
  List<Product> products = [];
  int reads = 0;
  bool failSave = false;
  bool failRead = false;
  Completer<List<ProductCategory>>? pending;
  @override
  Future<List<ProductCategory>> listCategories() async {
    reads++;
    if (failRead) throw ApiException('No se pudieron cargar las categorías.');
    if (pending != null) return pending!.future;
    return List.of(categories);
  }

  @override
  Future<void> saveCategory(String name, {String? id}) async {
    if (failSave) throw ApiException('Nombre no disponible.');
    categories = [
      ProductCategory(
        id: id ?? 'categoria',
        name: name,
        subcategories: const [],
      ),
    ];
  }

  @override
  Future<void> saveSubcategory(
    String categoryId,
    String name, {
    String? id,
  }) async {
    if (failSave) throw ApiException('Nombre no disponible.');
    categories = [
      for (final category in categories)
        ProductCategory(
          id: category.id,
          name: category.name,
          subcategories: [
            if (id == null) ...category.subcategories,
            ProductSubcategory(id: id ?? 'subcategoria', name: name),
          ],
        ),
    ];
  }

  @override
  Future<List<Product>> list() async => List.of(products);
}

Future<void> pull(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
  await tester.pumpAndSettle();
}

Widget categoryApp(CatalogoSimulado repository) =>
    MaterialApp(home: ProductCategoriesScreen(repository: repository));

void main() {
  testWidgets(
    'La tarjeta de producto muestra el precio con separador de miles',
    (tester) async {
      final repository = CatalogoSimulado()
        ..products = [
          const Product(
            id: 'producto',
            name: 'Combo familiar',
            price: 1500,
            isActive: true,
          ),
        ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [productsRepositoryProvider.overrideWithValue(repository)],
          child: const MaterialApp(home: ProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Combo familiar'), findsOneWidget);
      expect(find.text(r'RD$ 1,500.00'), findsOneWidget);
    },
  );

  for (final size in [
    const Size(390, 844),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('Crear y refrescar categorías sin salir en $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = CatalogoSimulado();
      await tester.pumpWidget(categoryApp(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva categoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Hamburguesas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Hamburguesas'), findsOneWidget);
      expect(repository.reads, 2);
      await pull(tester);
      expect(repository.reads, 3);
      expect(find.text('Hamburguesas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets(
      'La tarjeta de categoría y su acción caben con texto grande en $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = CatalogoSimulado()
          ..categories = [
            const ProductCategory(
              id: 'categoria',
              name: 'Categoría de bebidas y acompañamientos especiales',
              subcategories: [],
            ),
          ];
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: categoryApp(repository),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppCard), findsOneWidget);
        expect(
          find.text('Categoría de bebidas y acompañamientos especiales'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Nueva categoría'));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Crear y editar una subcategoría actualiza la categoría expandida',
    (tester) async {
      final repository = CatalogoSimulado()
        ..categories = [
          const ProductCategory(
            id: 'categoria',
            name: 'Comida',
            subcategories: [],
          ),
        ];
      await tester.pumpWidget(categoryApp(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comida'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva subcategoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Hamburguesas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Hamburguesas'), findsOneWidget);
      await tester.tap(find.byTooltip('Editar subcategoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Clásicas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Clásicas'), findsOneWidget);
      expect(find.text('Hamburguesas'), findsNothing);
      expect(repository.reads, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Un rechazo al guardar conserva el formulario y el catálogo anterior',
    (tester) async {
      final repository = CatalogoSimulado()..failSave = true;
      await tester.pumpWidget(categoryApp(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva categoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Comida');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(repository.categories, isEmpty);
      expect(repository.reads, 1);
      expect(find.text('Nombre no disponible.'), findsOneWidget);
      expect(find.text('Comida'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    },
  );

  testWidgets('El gesto funciona con el catálogo vacío y tras un error', (
    tester,
  ) async {
    final repository = CatalogoSimulado();
    await tester.pumpWidget(categoryApp(repository));
    await tester.pumpAndSettle();
    repository.failRead = true;
    await pull(tester);
    expect(repository.reads, 2);
    expect(find.text('No se pudieron cargar las categorías.'), findsOneWidget);
    repository.failRead = false;
    repository.categories = [
      const ProductCategory(id: 'categoria', name: 'Nueva', subcategories: []),
    ];
    await pull(tester);
    expect(repository.reads, 3);
    expect(find.text('Nueva'), findsOneWidget);
  });

  testWidgets('El indicador permanece hasta recibir la lista actualizada', (
    tester,
  ) async {
    final repository = CatalogoSimulado();
    await tester.pumpWidget(categoryApp(repository));
    await tester.pumpAndSettle();
    repository.pending = Completer<List<ProductCategory>>();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(repository.reads, 2);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    repository.pending!.complete([
      const ProductCategory(
        id: 'categoria',
        name: 'Actualizada',
        subcategories: [],
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Actualizada'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets(
    'El formulario de producto recibe las categorías creadas al volver y conserva su nombre',
    (tester) async {
      final repository = CatalogoSimulado();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [productsRepositoryProvider.overrideWithValue(repository)],
          child: const MaterialApp(home: ProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuevo producto'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Producto de prueba',
      );
      await tester.ensureVisible(find.text('Gestionar categorías'));
      await tester.tap(find.text('Gestionar categorías'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva categoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Comida');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Producto de prueba'), findsOneWidget);
      final category = find.byType(DropdownButton<String>).first;
      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(find.text('Comida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
