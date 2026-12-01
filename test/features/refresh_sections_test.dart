import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/core/storage/secure_token_storage.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_core/features/media/media_providers.dart';
import 'package:pirry_ledger_core/features/media/product_image_cache.dart';
import 'package:pirry_ledger_admin/features/branches/presentation/branches_screen.dart';
import 'package:pirry_ledger_admin/features/business_days/presentation/business_days_screen.dart';
import 'package:pirry_ledger_admin/features/debts/presentation/debts_screen.dart';
import 'package:pirry_ledger_admin/features/debts/presentation/debt_detail_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoices_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoice_detail_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/notifications_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/email_queue_screen.dart';
import 'package:pirry_ledger_admin/features/products/presentation/products_screen.dart';
import 'package:pirry_ledger_admin/features/permissions/presentation/permissions_screen.dart';
import 'package:pirry_ledger_admin/features/reports/data/reports_repository.dart';
import 'package:pirry_ledger_admin/features/reports/presentation/reports_screen.dart';
import 'package:pirry_ledger_admin/features/users/presentation/users_screen.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_home.dart';

import 'reports/report_fixtures.dart';
import 'operations/operation_fixtures.dart';
import 'invoices/invoice_metadata_test.dart' show invoiceFixture;

const invoiceId = '11111111-1111-1111-1111-111111111111';

class AlmacenSimulado extends Fake implements SecureTokenStorage {}

class FotosSimuladas extends Fake implements ProductImageCache {
  @override
  Future<void> sync({bool forceFull = false}) async {}
}

class SesionSimulada extends AuthController {
  SesionSimulada(Ref ref) : super(AlmacenSimulado(), ref) {
    state = const AuthState(role: 'Administrator', email: 'admin@example.com');
  }
}

class ClienteSimulado extends Fake implements ApiClient {
  final requests = <Uri>[];
  final failures = <String>{};
  bool delayInvoices = false;
  final invoiceRequests = <Completer<dynamic>>[];
  int count(String path) => requests.where((uri) => uri.path == path).length;
  @override
  Future<dynamic> get(String path) async {
    final uri = Uri.parse(path);
    requests.add(uri);
    if (failures.contains(uri.path)) {
      throw ApiException('No se pudo actualizar.');
    }
    if (uri.path == '/api/billing/invoices' && delayInvoices) {
      final pending = Completer<dynamic>();
      invoiceRequests.add(pending);
      return pending.future;
    }
    if (uri.path == '/api/admin/branches') {
      return [
        {
          'id': 'sucursal',
          'name': 'Centro',
          'address': '',
          'isAll': false,
          'active': true,
        },
      ];
    }
    if (uri.path == '/api/notifications/email-preference') {
      return {'emailEnabled': true};
    }
    if (uri.path == '/api/notifications/email-queue') {
      return {'items': [], 'total': 0};
    }
    if (uri.path.endsWith('/business-days/current')) return dayFixture();
    if (uri.path == '/api/billing/invoices/$invoiceId') return invoiceFixture();
    if (uri.path == '/api/billing/debts/$invoiceId') return debtFixture();
    if (uri.path == '/api/admin/debts/$invoiceId/payments') {
      return {...historyFixture(), 'payments': []};
    }
    for (final kind in ReportKind.values) {
      if (uri.path == '/api/reports/${kind.path}') return fixture(kind);
    }
    return [];
  }

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async => {
    'fullSync': true,
    'revision': 0,
    'upserts': [],
    'removed': [],
  };
}

Widget app(ClienteSimulado client, Widget child) => ProviderScope(
  overrides: [
    apiClientProvider.overrideWithValue(client),
    authControllerProvider.overrideWith((ref) => SesionSimulada(ref)),
    productImageCacheProvider.overrideWithValue(FotosSimuladas()),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

Future<void> pull(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
  await tester.pumpAndSettle();
}

void main() {
  for (final (label, screen, path) in <(String, Widget, String)>[
    ('Inicio', const AdminHome(), '/api/reports/business/open-sales'),
    ('Usuarios', const UsersScreen(), '/api/admin/users'),
    ('Productos', const ProductsScreen(), '/api/billing/products'),
    ('Sucursales', const BranchesScreen(), '/api/admin/branches'),
    ('Facturas', const InvoicesScreen(), '/api/billing/invoices'),
    (
      'Detalle de factura',
      const InvoiceDetailScreen(id: invoiceId),
      '/api/billing/invoices/$invoiceId',
    ),
    (
      'Permisos',
      const PermissionsScreen(),
      '/api/permissions/requests/pending',
    ),
    ('Deudas', const DebtsScreen(), '/api/billing/debts'),
    (
      'Detalle de deuda',
      const DebtDetailScreen(id: invoiceId),
      '/api/billing/debts/$invoiceId',
    ),
    (
      'Jornadas sin selección',
      const BusinessDaysScreen(),
      '/api/admin/branches',
    ),
    ('Reportes', const ReportsScreen(), '/api/reports/business/sales'),
    ('Bandeja', const NotificationInbox(), '/api/notifications'),
    (
      'Correo',
      const NotificationEmailPreference(),
      '/api/notifications/email-preference',
    ),
    ('Envíos', const EmailQueueScreen(), '/api/notifications/email-queue'),
  ]) {
    testWidgets('$label vuelve a consultar al deslizar hacia abajo', (
      tester,
    ) async {
      final client = ClienteSimulado();
      await tester.pumpWidget(app(client, screen));
      await tester.pumpAndSettle();
      expect(client.count(path), 1);
      await pull(tester);
      expect(client.count(path), 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El gesto permite recuperar un listado que falló al cargar', (
    tester,
  ) async {
    final client = ClienteSimulado()..failures.add('/api/admin/users');
    await tester.pumpWidget(app(client, const UsersScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo actualizar.'), findsOneWidget);
    client.failures.clear();
    await pull(tester);
    expect(client.count('/api/admin/users'), 2);
    expect(find.text('Sin usuarios.'), findsOneWidget);
  });

  testWidgets('Refrescar reportes conserva las fechas elegidas', (
    tester,
  ) async {
    final client = ClienteSimulado();
    await tester.pumpWidget(app(client, const ReportsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mes anterior'));
    await tester.pumpAndSettle();
    final before = client.requests.lastWhere(
      (uri) => uri.path == '/api/reports/business/sales',
    );
    await pull(tester);
    final after = client.requests.lastWhere(
      (uri) => uri.path == '/api/reports/business/sales',
    );
    expect(after.queryParametersAll, before.queryParametersAll);
    expect(client.count('/api/reports/business/sales'), 3);
  });

  testWidgets('La jornada seleccionada se consulta de nuevo con el gesto', (
    tester,
  ) async {
    final client = ClienteSimulado();
    await tester.pumpWidget(app(client, const BusinessDaysScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Centro').last);
    await tester.pumpAndSettle();
    await pull(tester);
    expect(
      client.count('/api/billing/branches/sucursal/business-days/current'),
      2,
    );
    expect(find.text('Centro'), findsOneWidget);
  });

  testWidgets(
    'Una respuesta anterior no reemplaza el listado recién actualizado',
    (tester) async {
      final client = ClienteSimulado()..delayInvoices = true;
      await tester.pumpWidget(app(client, const InvoicesScreen()));
      await tester.pump();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(client.invoiceRequests.length, 2);
      client.invoiceRequests[1].complete([
        {...invoiceFixture(), 'state': 'Paid'},
      ]);
      await tester.pumpAndSettle();
      client.invoiceRequests[0].complete([
        {...invoiceFixture(), 'state': 'Issued'},
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Pagada'), findsOneWidget);
      expect(find.text('Pendiente'), findsNothing);
    },
  );
}
