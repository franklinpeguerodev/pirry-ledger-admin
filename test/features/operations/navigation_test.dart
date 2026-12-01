import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/business_days/data/business_days_repository.dart';
import 'package:pirry_ledger_admin/features/business_days/presentation/business_days_screen.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_mobile_navigation_bar.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell_header.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoices_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/features/notifications/data/notifications_repository.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/notifications_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'operation_fixtures.dart';

class NavigationDays extends Fake implements BusinessDaysRepository {
  @override
  Future<BusinessDay?> current(String branchId) async =>
      BusinessDay.fromJson(dayFixture());

  @override
  Future<BusinessDay> close(String branchId, String id) async =>
      throw ClosingBlockedException(
        ApiException('Hay facturas inconclusas.', statusCode: 409),
        const [
          BlockingInvoice(
            invoiceId: 'factura-1',
            issuerId: 'usuario-1',
            issuerName: 'Usuario de prueba',
          ),
        ],
      );
}

class Invoices extends Fake implements InvoicesRepository {
  @override
  Future<List<Invoice>> list() async => [
    for (final (state, day, branch) in [
      ('Paid', 'jornada', 'sucursal'),
      ('InDebt', 'otra', 'sucursal'),
      ('PendingVerification', 'jornada', 'otra'),
    ])
      Invoice.fromJson({
        'id': '11111111-1111-1111-1111-111111111111',
        'state': state,
        'businessDayId': day,
        'branchId': branch,
        'issuedAtUtc': '2026-11-27T12:00:00Z',
        'total': 100,
        'paidAmount': 0,
        'balance': 100,
      }),
  ];
}

class Notifications extends Fake implements NotificationsRepository {
  @override
  Future<List<InboxNotification>> inbox() async => [];
}

GoRouter routerForShell() => GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AdminShell(path: state.uri.path, child: child),
      routes: [
        for (final item in AdminShell.destinations)
          GoRoute(
            path: item.path,
            builder: (context, state) =>
                AdminShellPage(title: item.label, body: Text(item.label)),
          ),
      ],
    ),
  ],
);

void main() {
  testWidgets(
    'La pantalla aporta su título y acciones a la cabecera del shell',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AdminShell(path: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const AdminShellPage(
                  title: 'Título de pantalla',
                  actions: [
                    IconButton(
                      tooltip: 'Acción de prueba',
                      onPressed: null,
                      icon: Icon(Icons.refresh),
                    ),
                  ],
                  body: Text('Contenido de prueba'),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Título de pantalla'), findsOneWidget);
      expect(find.byTooltip('Acción de prueba'), findsOneWidget);
    },
  );

  testWidgets(
    'La selección y los filtros se conservan al cruzar el umbral del rail',
    (tester) async {
      tester.view.physicalSize = const Size(839, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: '/business-days',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AdminShell(path: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const AdminShellPage(
                  title: 'Inicio',
                  body: Text('Inicio abierto'),
                ),
              ),
              GoRoute(
                path: '/business-days',
                builder: (context, state) => const BusinessDaysScreen(),
              ),
              GoRoute(
                path: '/invoices',
                builder: (context, state) => AdminShellPage(
                  title: 'Facturas de la jornada',
                  body: Text(
                    '${state.uri.queryParameters['businessDayId']}|'
                    '${state.uri.queryParameters['branchId']}',
                  ),
                ),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => AdminShellPage(
                      title: 'Detalle de factura',
                      body: Text('Factura ${state.pathParameters['id']}'),
                    ),
                  ),
                ],
              ),
              for (final section in ['debts', 'reports'])
                GoRoute(
                  path: '/$section',
                  builder: (context, state) =>
                      AdminShellPage(title: section, body: Text(section)),
                ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessDaysRepositoryProvider.overrideWithValue(NavigationDays()),
            reportBranchesProvider.overrideWith(
              (ref) async => [
                const Branch(
                  id: 'sucursal',
                  name: 'Centro',
                  address: '',
                  isAll: false,
                  active: true,
                ),
              ],
            ),
            notificationInboxProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AdminMobileNavigationBar), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Centro').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Cerrar jornada'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Cerrar jornada'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver facturas de la jornada'));
      await tester.pumpAndSettle();
      expect(find.text('jornada|sucursal'), findsOneWidget);
      final detail = router.push<void>(
        '/invoices/factura-1?businessDayId=jornada&branchId=sucursal',
      );
      await tester.pumpAndSettle();
      expect(find.text('Factura factura-1'), findsOneWidget);

      tester.view.physicalSize = const Size(840, 1280);
      await tester.pumpAndSettle();
      expect(find.byType(AdminMobileNavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .selectedIndex,
        4,
      );
      expect(find.text('Factura factura-1'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await detail;
      expect(find.text('jornada|sucursal'), findsOneWidget);
      tester.view.physicalSize = const Size(839, 1280);
      await tester.pumpAndSettle();
      for (final (label, path) in [
        ('Inicio', '/home'),
        ('Facturas', '/invoices'),
        ('Deudas', '/debts'),
        ('Reportes', '/reports'),
      ]) {
        await tester.tap(find.byTooltip(label));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, path);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'La campana conserva la pantalla al abrir y cerrar notificaciones',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AdminShell(path: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const AdminShellPage(
                  title: 'Inicio',
                  body: Text('Inicio permanece'),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(Notifications()),
            notificationInboxProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notificaciones, 0 sin leer'));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsOneWidget);
      for (final tab in ['Bandeja', 'Correo', 'Envíos']) {
        expect(find.text(tab), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Cerrar notificaciones'));
      await tester.pumpAndSettle();
      expect(find.text('Inicio permanece'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'El shell mantiene visibles los controles con el teclado abierto',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AdminShell(path: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const AdminShellPage(
                  title: 'Inicio',
                  body: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(key: Key('shell-keyboard-field')),
                        Spacer(),
                        FilledButton(
                          key: Key('shell-keyboard-submit'),
                          onPressed: null,
                          child: Text('Guardar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.byKey(const Key('shell-keyboard-field')));
      await tester.pump();

      expect(
        tester.getRect(find.byKey(const Key('shell-keyboard-submit'))).bottom,
        lessThanOrEqualTo(500),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('La navegación móvil no recorta destinos con texto al 200 %', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = routerForShell();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationInboxProvider.overrideWith((ref) async => [])],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final targets = find.descendant(
      of: find.byType(AdminMobileNavigationBar),
      matching: find.byType(InkWell),
    );
    expect(targets, findsNWidgets(5));
    for (var index = 0; index < 5; index++) {
      final rect = tester.getRect(targets.at(index));
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('La revisión de jornada filtra por jornada y sucursal', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [invoicesRepositoryProvider.overrideWithValue(Invoices())],
        child: const MaterialApp(
          home: InvoicesScreen(businessDayId: 'jornada', branchId: 'sucursal'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StatusChip), findsOneWidget);
    expect(find.widgetWithText(StatusChip, 'Pagada'), findsOneWidget);
  });

  testWidgets(
    'La barra móvil tiene cinco accesos y Más permite abrir Jornadas',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2220);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AdminShell(path: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const Text('Inicio de prueba'),
              ),
              GoRoute(
                path: '/business-days',
                builder: (context, state) => const Text('Jornada seleccionada'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationInboxProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['Inicio', 'Facturas', 'Deudas', 'Reportes', 'Más']) {
        expect(find.byTooltip(label), findsOneWidget);
      }
      final navigationTargets = find.descendant(
        of: find.byType(AdminMobileNavigationBar),
        matching: find.byType(InkWell),
      );
      expect(navigationTargets, findsNWidgets(5));
      for (var index = 0; index < 5; index++) {
        final target = tester.getRect(navigationTargets.at(index));
        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
      }
      await tester.tap(find.byTooltip('Más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jornadas'));
      await tester.pumpAndSettle();
      expect(find.text('Jornada seleccionada'), findsOneWidget);
      expect(
        tester
            .widget<AdminMobileNavigationBar>(
              find.byType(AdminMobileNavigationBar),
            )
            .selectedIndex,
        4,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
