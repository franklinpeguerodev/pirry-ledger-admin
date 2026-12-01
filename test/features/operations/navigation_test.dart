import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_shell.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoices_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/providers.dart';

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

void main() {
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
      await tester.tap(find.byTooltip('Más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jornadas'));
      await tester.pumpAndSettle();
      expect(find.text('Jornada seleccionada'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        4,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
