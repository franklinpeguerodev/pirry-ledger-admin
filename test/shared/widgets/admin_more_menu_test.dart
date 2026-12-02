import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_more_menu.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';

GoRouter router({String initial = '/home'}) => GoRouter(
  initialLocation: initial,
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AdminShell(path: state.uri.path, child: child),
      routes: [
        for (final item in AdminShell.destinations)
          GoRoute(
            path: item.path,
            builder: (_, state) => Text('Contenido de ${item.label}'),
          ),
      ],
    ),
  ],
);

Widget app(GoRouter router) => ProviderScope(
  overrides: [notificationInboxProvider.overrideWith((ref) async => [])],
  child: MaterialApp.router(theme: adminTheme(), routerConfig: router),
);

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Más'));
  await tester.pumpAndSettle();
}

Future<void> selectOption(WidgetTester tester, String path) async {
  await openMenu(tester);
  final option = find.byKey(ValueKey('more-option-$path'));
  await tester.ensureVisible(option);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

List<AdminMoreMenuItem> menuItems() => [
  for (final item in AdminShell.destinations.where(
    (item) => !['/home', '/invoices', '/debts', '/reports'].contains(item.path),
  ))
    AdminMoreMenuItem(path: item.path, title: item.label, icon: item.icon),
];

void main() {
  for (final item in menuItems().where(
    (item) => !['/users', '/permissions', '/audit'].contains(item.path),
  )) {
    testWidgets('Desde ${item.title} la flecha y Atrás regresan al inicio', (
      tester,
    ) async {
      phone(tester);
      final navigation = router();
      addTearDown(navigation.dispose);
      await tester.pumpWidget(app(navigation));
      await tester.pumpAndSettle();
      await selectOption(tester, item.path);
      expect(find.text('Contenido de ${item.title}'), findsOneWidget);
      await tester.tap(find.byKey(const Key('backToMainMenu')));
      await tester.pumpAndSettle();
      expect(find.text('Contenido de Inicio'), findsOneWidget);
      await selectOption(tester, item.path);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Contenido de Inicio'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Usuarios mantiene fija la marca en la cabecera del shell', (
    tester,
  ) async {
    phone(tester);
    final navigation = router(initial: '/users');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AdminBrandMark),
      ),
      findsOneWidget,
    );
    expect(find.text('Pirry Ledger'), findsOneWidget);
    expect(find.text('Contenido de Usuarios'), findsOneWidget);
  });

  testWidgets('Permisos mantiene fija la marca en la cabecera del shell', (
    tester,
  ) async {
    phone(tester);
    final navigation = router(initial: '/permissions');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation));
    await tester.pumpAndSettle();

    final permissions = AdminShell.destinations.singleWhere(
      (item) => item.path == '/permissions',
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AdminBrandMark),
      ),
      findsOneWidget,
    );
    expect(find.text('Pirry Ledger'), findsOneWidget);
    expect(find.text('Contenido de ${permissions.label}'), findsOneWidget);
  });

  testWidgets(
    'El menú agrupa las secciones y conserva la pantalla al cerrarlo',
    (tester) async {
      phone(tester);
      final navigation = router(initial: '/users');
      addTearDown(navigation.dispose);
      await tester.pumpWidget(app(navigation));
      await tester.pumpAndSettle();
      await openMenu(tester);
      expect(find.text('Tu negocio'), findsOneWidget);
      expect(find.text('Equipo y acceso'), findsOneWidget);
      expect(find.text('Categorías, fotos y precios'), findsOneWidget);
      expect(find.text('Estás aquí'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar menú'));
      await tester.pumpAndSettle();
      expect(find.byType(AdminMoreMenu), findsNothing);
      expect(find.text('Contenido de Usuarios'), findsOneWidget);
      await openMenu(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AdminMoreMenu), findsNothing);
      expect(find.text('Contenido de Usuarios'), findsOneWidget);
      await openMenu(tester);
      await tester.tap(find.text('Volver al inicio'));
      await tester.pumpAndSettle();
      expect(find.text('Contenido de Inicio'), findsOneWidget);
    },
  );

  testWidgets('La marca de Pirry abre el menú de navegación', (tester) async {
    phone(tester);
    final navigation = router();
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation));
    await tester.pumpAndSettle();

    final menuButton = find.byTooltip('Abrir menú de navegación');
    expect(menuButton, findsOneWidget);
    expect(
      find.descendant(of: menuButton, matching: find.byType(AdminBrandMark)),
      findsOneWidget,
    );

    await tester.tap(menuButton);
    await tester.pumpAndSettle();
    expect(find.byType(AdminMoreMenu), findsOneWidget);

    final usersOption = find.byKey(const ValueKey('more-option-/users'));
    await tester.ensureVisible(usersOption);
    await tester.tap(usersOption);
    await tester.pumpAndSettle();
    expect(find.text('Contenido de Usuarios'), findsOneWidget);
    expect(navigation.routeInformationProvider.value.uri.path, '/users');
  });

  testWidgets('La barra superior de tablet muestra la marca de Pirry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final navigation = router(initial: '/debts');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AdminBrandMark),
      ),
      findsOneWidget,
    );
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('Volver conserva la operación anterior cuando existe historial', (
    tester,
  ) async {
    phone(tester);
    final navigation = router(initial: '/products');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation));
    await tester.pumpAndSettle();
    final pending = navigation.push<void>('/audit');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('backToMainMenu')));
    await tester.pumpAndSettle();
    await pending;
    expect(find.text('Contenido de Productos'), findsOneWidget);
    final second = navigation.push<void>('/audit');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await second;
    expect(find.text('Contenido de Productos'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 640),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets(
      'El menú mantiene el botón de inicio visible al 200 % en $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? selected;
        await tester.pumpWidget(
          MaterialApp(
            theme: adminTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () async {
                    selected = await showAdminMoreMenu(
                      context,
                      items: menuItems(),
                      currentPath: '/products',
                    );
                  },
                  child: const Text('Abrir menú'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir menú'));
        await tester.pumpAndSettle();
        final home = find.widgetWithText(FilledButton, 'Volver al inicio');
        expect(home.hitTestable(), findsOneWidget);
        final homePosition = tester.getTopLeft(home);
        final option = find.byKey(const ValueKey('more-option-/audit'));
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        expect(home.hitTestable(), findsOneWidget);
        expect(tester.getTopLeft(home), homePosition);
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(selected, '/audit');
        expect(find.byType(AdminMoreMenu), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Con movimiento reducido el menú devuelve la opción elegida', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: adminTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await showAdminMoreMenu(
                context,
                items: menuItems(),
                currentPath: '/home',
              );
            },
            child: const Text('Abrir menú'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir menú'));
    await tester.pumpAndSettle();
    final option = find.byKey(const ValueKey('more-option-/products'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(selected, '/products');
    expect(find.text('Abrir menú'), findsOneWidget);
    expect(find.byType(AdminMoreMenu), findsNothing);
  });
}
