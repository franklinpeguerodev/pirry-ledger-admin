import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/app.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_admin/features/products/data/product_models.dart';
import 'package:pirry_ledger_admin/features/products/data/products_repository.dart';
import 'package:pirry_ledger_admin/features/products/presentation/product_categories_screen.dart';
import 'package:pirry_ledger_admin/features/products/presentation/products_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';

import '../auth/logout_redirect_test.dart'
    show AlmacenSimulado, ClienteSimulado;

class CatalogoSimulado extends Fake implements ProductsRepository {
  List<ProductCategory> categories = [];
  List<Product> products = [];
  int reads = 0;
  int productCreates = 0;
  int availabilityUpdates = 0;
  bool failSave = false;
  bool failRead = false;
  bool failAvailability = false;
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
      for (final category in categories)
        if (category.id == id)
          ProductCategory(
            id: category.id,
            name: name,
            subcategories: category.subcategories,
          )
        else
          category,
      if (id == null)
        ProductCategory(id: 'categoria', name: name, subcategories: const []),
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
        if (category.id == categoryId)
          ProductCategory(
            id: category.id,
            name: category.name,
            subcategories: [
              for (final item in category.subcategories)
                if (item.id == id)
                  ProductSubcategory(id: item.id, name: name)
                else
                  item,
              if (id == null)
                ProductSubcategory(id: 'subcategoria', name: name),
            ],
          )
        else
          category,
    ];
  }

  @override
  Future<List<Product>> list() async => List.of(products);

  @override
  Future<Product> create({
    required String name,
    required String description,
    required double price,
    required String? subcategoryId,
  }) async {
    productCreates++;
    final product = Product(
      id: 'producto-$productCreates',
      name: name,
      description: description,
      price: price,
      isActive: true,
      subcategoryId: subcategoryId,
    );
    products = [...products, product];
    return product;
  }

  @override
  Future<Product> setActive(String id, bool isActive) async {
    availabilityUpdates++;
    if (failAvailability) throw ApiException('Disponibilidad rechazada.');
    final current = products.singleWhere((product) => product.id == id);
    final updated = Product(
      id: id,
      name: current.name,
      description: current.description,
      price: current.price,
      isActive: isActive,
      subcategoryId: current.subcategoryId,
    );
    products = [
      for (final product in products)
        if (product.id == id) updated else product,
    ];
    return updated;
  }
}

Future<void> pull(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
  await tester.pumpAndSettle();
}

Widget categoryApp(CatalogoSimulado repository) =>
    MaterialApp(home: ProductCategoriesScreen(repository: repository));

void main() {
  testWidgets('Los chips y la búsqueda actualizan el conteo visible', (
    tester,
  ) async {
    final repository = CatalogoSimulado()
      ..categories = const [
        ProductCategory(
          id: 'hamburguesas',
          name: 'Hamburguesas',
          subcategories: [ProductSubcategory(id: 'clasicas', name: 'Clásicas')],
        ),
      ]
      ..products = const [
        Product(
          id: 'pirry',
          name: 'La Pirry burger',
          description: 'Hamburguesa con cebolla caramelizada',
          price: 300,
          isActive: true,
          subcategoryId: 'clasicas',
        ),
        Product(id: 'papas', name: 'Papas Pirry', price: 120, isActive: false),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productsRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: ProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 productos · 1 activo'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Hamburguesas'));
    await tester.pumpAndSettle();
    expect(find.text('La Pirry burger'), findsOneWidget);
    expect(find.text('Papas Pirry'), findsNothing);
    expect(find.text('1 producto · 1 activo'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'caramelizada');
    await tester.pumpAndSettle();
    expect(find.text('1 producto · 1 activo'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sin categoría'));
    await tester.pumpAndSettle();
    expect(find.text('0 productos · 0 activos'), findsOneWidget);
    expect(find.text('No se encontraron productos.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Papas Pirry'), findsOneWidget);
    expect(find.text('1 producto · 0 activos'), findsOneWidget);
  });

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

  testWidgets('Ver productos aplica el filtro mostrado en Categorías', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = CatalogoSimulado()
      ..categories = const [
        ProductCategory(
          id: 'hamburguesas',
          name: 'Hamburguesas',
          subcategories: [
            ProductSubcategory(id: 'pollo', name: 'Pollo'),
            ProductSubcategory(id: 'res', name: 'Res'),
          ],
        ),
      ]
      ..products = const [
        Product(
          id: 'burger',
          name: 'La Pirry burger',
          price: 300,
          isActive: true,
          subcategoryId: 'res',
        ),
        Product(id: 'papas', name: 'Papas Pirry', price: 120, isActive: false),
      ];
    final container = ProviderContainer(
      overrides: [
        secureTokenStorageProvider.overrideWithValue(AlmacenSimulado()),
        apiClientProvider.overrideWithValue(ClienteSimulado()),
        productsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PirryLedgerAdminApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/products');
    await tester.pumpAndSettle();

    final heading = tester.getCenter(find.text('Productos'));
    final back = tester.getCenter(find.byKey(const Key('backToMainMenu')));
    final categories = find.widgetWithText(FilledButton, 'Categorías');
    final category = tester.getCenter(categories);
    final toolbarLogo = find.descendant(
      of: find.byType(AppBar),
      matching: find.byIcon(Icons.lunch_dining_rounded),
    );
    final toolbarBack = find.descendant(
      of: find.byType(AppBar),
      matching: find.byIcon(Icons.arrow_back_rounded),
    );
    expect(toolbarLogo, findsOneWidget);
    expect(toolbarBack, findsNothing);
    expect(
      tester.getCenter(find.text('Pirry Ledger')).dy,
      lessThan(heading.dy),
    );
    expect(back.dy, closeTo(heading.dy, 1));
    expect(category.dy, closeTo(heading.dy, 1));
    expect(back.dx, lessThan(heading.dx));
    expect(category.dx, greaterThan(heading.dx));

    await tester.enterText(find.byType(TextField), 'ninguno');

    await tester.tap(categories);
    await tester.pumpAndSettle();
    final categoriesTitle = find.text('Categorías');
    final categoriesCount = find.text('1 categoría · 2 subcategorías');
    final categoriesBack = find.byKey(const Key('backToMainMenu'));
    final titlePosition = tester.getTopLeft(categoriesTitle);
    final countPosition = tester.getTopLeft(categoriesCount);
    expect(toolbarLogo, findsOneWidget);
    expect(toolbarBack, findsNothing);
    expect(
      tester.getCenter(find.text('Pirry Ledger')).dy,
      lessThan(titlePosition.dy),
    );
    expect(tester.getCenter(categoriesBack).dx, lessThan(titlePosition.dx));
    expect(countPosition.dx, closeTo(titlePosition.dx, 1));
    expect(countPosition.dy, greaterThan(titlePosition.dy));
    expect(find.text('1 producto · 2 subcategorías'), findsOneWidget);
    expect(find.text('1 producto por organizar'), findsOneWidget);
    expect(find.byTooltip('Mi cuenta'), findsOneWidget);

    await tester.tap(categoriesBack);
    await tester.pumpAndSettle();
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('No se encontraron productos.'), findsOneWidget);
    await tester.tap(categories);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hamburguesas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver productos'));
    await tester.pumpAndSettle();
    expect(find.text('La Pirry burger'), findsOneWidget);
    expect(find.text('Papas Pirry'), findsNothing);

    await tester.tap(categories);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sin categoría'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver productos'));
    await tester.tap(find.text('Ver productos'));
    await tester.pumpAndSettle();
    expect(find.text('Papas Pirry'), findsOneWidget);
    expect(find.text('La Pirry burger'), findsNothing);
    await tester.tap(find.byKey(const Key('backToMainMenu')));
    await tester.pumpAndSettle();
    expect(find.text('Panel de administración'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
      final sheet = tester.getRect(find.byType(BottomSheet));
      expect(sheet.bottom, closeTo(size.height, 1));
      expect(sheet.top, greaterThan(0));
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
    'Editar carga el nombre y conserva las subcategorías al guardar',
    (tester) async {
      final subcategories = [
        const ProductSubcategory(id: 'pollo', name: 'Pollo'),
      ];
      final repository = CatalogoSimulado()
        ..categories = [
          ProductCategory(
            id: 'hamburguesas',
            name: 'Hamburguesas',
            subcategories: subcategories,
          ),
        ];
      await tester.pumpWidget(categoryApp(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hamburguesas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Editar categoría'), findsOneWidget);
      final field = find.byType(TextFormField);
      expect(
        tester.widget<TextFormField>(field).controller?.text,
        'Hamburguesas',
      );
      await tester.enterText(field, '  Hamburguesas especiales  ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Hamburguesas especiales'), findsOneWidget);
      expect(repository.categories.single.id, 'hamburguesas');
      expect(repository.categories.single.subcategories, subcategories);
    },
  );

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
          const ProductCategory(
            id: 'bebidas',
            name: 'Bebidas',
            subcategories: [],
          ),
        ];
      await tester.pumpWidget(categoryApp(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comida'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva subcategoría'));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('Nueva subcategoría')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Comida')),
        findsOneWidget,
      );
      expect(find.text('Nombre de la subcategoría'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Hamburguesas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Hamburguesas'), findsOneWidget);
      expect(
        repository.categories.first.subcategories.single.name,
        'Hamburguesas',
      );
      expect(repository.categories.last.subcategories, isEmpty);
      await tester.tap(find.byTooltip('Editar subcategoría'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sheet, matching: find.text('Editar subcategoría')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Comida')),
        findsOneWidget,
      );
      final field = find.descendant(
        of: sheet,
        matching: find.byType(TextFormField),
      );
      expect(
        tester.widget<TextFormField>(field).controller?.text,
        'Hamburguesas',
      );
      await tester.enterText(field, 'Clásicas');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Clásicas'), findsOneWidget);
      expect(find.text('Hamburguesas'), findsNothing);
      expect(
        repository.categories.first.subcategories.single.id,
        'subcategoria',
      );
      expect(repository.categories.last.subcategories, isEmpty);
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
      expect(find.byType(BottomSheet), findsOneWidget);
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
      await tester.ensureVisible(find.text('Gestionar'));
      await tester.tap(find.text('Gestionar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva categoría'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Comida');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Producto de prueba'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Comida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Guardar reintenta la disponibilidad sin duplicar el producto', (
    tester,
  ) async {
    final repository = CatalogoSimulado()..failAvailability = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productsRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: ProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo producto'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(find.text('Agregar foto'), findsOneWidget);
    await tester.enterText(fields.at(0), 'Combo');
    await tester.enterText(fields.at(1), '300,50');
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), 'Hamburguesa y papas');
    final activeSwitch = find.byType(Switch);
    await tester.ensureVisible(activeSwitch);
    await tester.tap(activeSwitch);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repository.productCreates, 1);
    expect(repository.products.single.isActive, isTrue);
    expect(repository.products.single.price, 300.50);
    expect(find.textContaining('El producto ya fue creado.'), findsOneWidget);
    expect(find.text('Combo'), findsOneWidget);

    repository.failAvailability = false;
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repository.productCreates, 1);
    expect(repository.availabilityUpdates, 2);
    expect(repository.products.single.isActive, isFalse);
    expect(find.text('Inactivo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
