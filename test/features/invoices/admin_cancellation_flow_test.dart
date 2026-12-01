import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoice_detail_screen.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permission_models.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permissions_repository.dart';
import 'package:pirry_ledger_admin/features/permissions/presentation/permissions_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'invoice_metadata_test.dart' show invoiceFixture;

const invoiceId = '11111111-1111-1111-1111-111111111111';
const otherInvoice = '22222222-2222-2222-2222-222222222222';

class Invoices extends Fake implements InvoicesRepository {
  String state = 'Paid';
  @override
  Future<Invoice> get(String id) async => Invoice.fromJson({
    ...invoiceFixture(),
    'state': state,
    'issuedByUserId': 'emisor',
    'issuedByUserName': 'Ana',
    'businessDayId': 'jornada',
  });
  @override
  Future<List<InvoiceEdit>> edits(String id) async => [];
}

class Permissions extends Fake implements PermissionsRepository {
  Permissions(this.invoices);
  final Invoices invoices;
  int approved = 0;
  bool rejectApproval = false;
  @override
  Future<List<PermissionRequest>> pending() async => [
    if (invoices.state != 'Cancelled')
      PermissionRequest(
        id: 'solicitud',
        requesterId: 'emisor',
        requestedPermission: 'CancelInvoice:$invoiceId',
        state: 'Pending',
        createdAtUtc: DateTime.utc(2026, 11, 27),
      ),
    PermissionRequest(
      id: 'otra',
      requesterId: 'otro',
      requestedPermission: 'CancelInvoice:$otherInvoice',
      state: 'Pending',
      createdAtUtc: DateTime.utc(2026, 11, 27),
    ),
  ];
  @override
  Future<List<PermissionRequest>> mine() async => [];
  @override
  Future<void> approve(String id) async {
    approved++;
    if (rejectApproval) throw ApiException('La solicitud ya fue resuelta.');
    expect(id, 'solicitud');
    invoices.state = 'Cancelled';
  }
}

GoRouter router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: '/invoices/:id',
      builder: (context, state) =>
          InvoiceDetailScreen(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/permissions',
      builder: (context, state) =>
          PermissionsScreen(invoiceId: state.uri.queryParameters['invoiceId']),
    ),
    GoRoute(
      path: '/reports',
      builder: (context, state) =>
          const Scaffold(body: Text('Reportes reales')),
    ),
  ],
);

Widget app(GoRouter router, Invoices invoices, Permissions permissions) =>
    ProviderScope(
      overrides: [
        invoicesRepositoryProvider.overrideWithValue(invoices),
        permissionsRepositoryProvider.overrideWithValue(permissions),
      ],
      child: MaterialApp.router(routerConfig: router),
    );

void main() {
  testWidgets(
    'El administrador revisa la solicitud y confirma la anulación mediante Permisos',
    (tester) async {
      final invoices = Invoices();
      final permissions = Permissions(invoices);
      final navigation = router('/invoices/$invoiceId');
      addTearDown(navigation.dispose);
      await tester.pumpWidget(app(navigation, invoices, permissions));
      await tester.pumpAndSettle();
      expect(find.text('Emisor'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Jornada asociada'), findsOneWidget);
      expect(find.text('jornada'), findsOneWidget);
      expect(find.text('Anular'), findsNothing);
      await tester.ensureVisible(find.text('Revisar anulación'));
      await tester.tap(find.text('Revisar anulación'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PermissionsScreen>(find.byType(PermissionsScreen))
            .invoiceId,
        invoiceId,
      );
      expect(find.textContaining(otherInvoice), findsNothing);
      await tester.tap(find.byTooltip('Aprobar solicitud'));
      await tester.pumpAndSettle();
      expect(permissions.approved, 0);
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(permissions.approved, 0);
      await tester.tap(find.byTooltip('Aprobar solicitud'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aprobar y anular'));
      await tester.pumpAndSettle();
      expect(permissions.approved, 1);
      expect(invoices.state, 'Cancelled');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.text('Revisar anulación'), findsNothing);
    },
  );

  testWidgets('Un rechazo del servidor conserva la solicitud y la factura', (
    tester,
  ) async {
    final invoices = Invoices();
    final permissions = Permissions(invoices)..rejectApproval = true;
    final navigation = router('/permissions?invoiceId=$invoiceId');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation, invoices, permissions));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Aprobar solicitud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar y anular'));
    await tester.pumpAndSettle();
    expect(invoices.state, 'Paid');
    expect(find.byTooltip('Aprobar solicitud'), findsOneWidget);
    expect(find.text('La solicitud ya fue resuelta.'), findsOneWidget);
  });

  testWidgets('El acceso de ventas en Permisos abre los reportes reales', (
    tester,
  ) async {
    final invoices = Invoices();
    final permissions = Permissions(invoices);
    final navigation = router('/permissions');
    addTearDown(navigation.dispose);
    await tester.pumpWidget(app(navigation, invoices, permissions));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ver reportes de ventas'));
    await tester.pumpAndSettle();
    expect(navigation.routeInformationProvider.value.uri.path, '/reports');
    expect(find.text('Reportes reales'), findsOneWidget);
    expect(permissions.approved, 0);
  });
}
