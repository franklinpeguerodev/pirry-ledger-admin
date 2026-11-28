import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/business_days/data/business_days_repository.dart';
import 'package:pirry_ledger_admin/features/business_days/presentation/business_days_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';

import 'operation_fixtures.dart';

const blockedInvoiceId = '11111111-1111-1111-1111-111111111111';
const otherInvoiceId = '22222222-2222-2222-2222-222222222222';

Map<String, dynamic> blockingDetails() => {
  'invoices': [
    {
      'invoiceId': blockedInvoiceId,
      'issuerId': 'emisor-ana',
      'issuerName': 'Ana',
    },
    {
      'invoiceId': otherInvoiceId,
      'issuerId': 'emisor-luis',
      'issuerName': 'Luis',
    },
  ],
};

ApiException blockedError() => ApiException(
  'Hay facturas inconclusas.',
  statusCode: 409,
  code: 'UnfinishedInvoices',
  details: blockingDetails(),
);

class ClienteDeJornadas extends Fake implements ApiClient {
  int closes = 0;
  int reads = 0;
  bool open = true;
  bool allowClose = false;
  ApiException rejection = blockedError();
  String? lastPost;
  @override
  Future<dynamic> get(String path) async {
    reads++;
    final branch = path.split('/')[4];
    return {
      ...dayFixture(open: open),
      'branchId': branch,
      'id': branch == 'sucursal' ? 'jornada' : 'otra-jornada',
    };
  }

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    lastPost = path;
    closes++;
    if (!allowClose) throw rejection;
    open = false;
    return dayFixture(open: false);
  }
}

GoRouter navigation() => GoRouter(
  initialLocation: '/business-days',
  routes: [
    GoRoute(
      path: '/business-days',
      builder: (_, state) => const BusinessDaysScreen(),
    ),
    GoRoute(
      path: '/invoices/:id',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Factura por revisar')),
        body: Column(
          children: [
            Text(state.pathParameters['id']!),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Volver a jornadas'),
            ),
          ],
        ),
      ),
    ),
  ],
);

Widget app(
  ClienteDeJornadas client, {
  GoRouter? router,
  bool largeText = false,
}) => ProviderScope(
  overrides: [
    businessDaysRepositoryProvider.overrideWithValue(
      BusinessDaysRepository(client),
    ),
    reportBranchesProvider.overrideWith(
      (ref) async => [
        const Branch(
          id: 'sucursal',
          name: 'Centro',
          address: '',
          isAll: false,
          active: true,
        ),
        const Branch(
          id: 'norte',
          name: 'Norte',
          address: '',
          isAll: false,
          active: true,
        ),
      ],
    ),
  ],
  child: router == null
      ? MaterialApp(
          theme: adminTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(largeText ? 1.4 : 1),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const BusinessDaysScreen(),
        )
      : MaterialApp.router(theme: adminTheme(), routerConfig: router),
);

Future<void> selectBranch(WidgetTester tester, [String name = 'Centro']) async {
  final selector = find.byType(DropdownButtonFormField<String>);
  await tester.ensureVisible(selector);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Future<void> closeDay(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Cerrar jornada'));
  await tester.tap(find.text('Cerrar jornada'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Confirmar'));
  await tester.pumpAndSettle();
}

void main() {
  test(
    'El repositorio conserva el rechazo y lo convierte en facturas tipadas',
    () async {
      final client = ClienteDeJornadas();
      try {
        await BusinessDaysRepository(client).close('sucursal', 'jornada');
        fail('El cierre debe rechazarse.');
      } on ClosingBlockedException catch (error) {
        expect(error.statusCode, 409);
        expect(error.code, 'UnfinishedInvoices');
        expect(error.message, 'Hay facturas inconclusas.');
        expect(error.invoices.map((item) => item.invoiceId), [
          blockedInvoiceId,
          otherInvoiceId,
        ]);
        expect(error.invoices.first.issuerId, 'emisor-ana');
        expect(error.invoices.first.issuerName, 'Ana');
        expect(() => error.invoices.clear(), throwsUnsupportedError);
      }
      expect(
        client.lastPost,
        '/api/billing/branches/sucursal/business-days/jornada/close',
      );
      expect(client.open, true);
    },
  );

  test('Los rechazos sin lista válida conservan el error original', () async {
    for (final error in [
      ApiException(
        'Sin permiso.',
        statusCode: 403,
        code: 'UnfinishedInvoices',
        details: blockingDetails(),
      ),
      ApiException(
        'Otro conflicto.',
        statusCode: 409,
        code: 'BranchDenied',
        details: blockingDetails(),
      ),
      ApiException(
        'Sin detalles.',
        statusCode: 409,
        code: 'UnfinishedInvoices',
      ),
      ApiException(
        'Lista inválida.',
        statusCode: 409,
        code: 'UnfinishedInvoices',
        details: {
          'invoices': [
            blockingDetails()['invoices'][0],
            {'invoiceId': 'incompleta'},
          ],
        },
      ),
      ApiException(
        'Lista vacía.',
        statusCode: 409,
        code: 'UnfinishedInvoices',
        details: {'invoices': []},
      ),
    ]) {
      final client = ClienteDeJornadas()..rejection = error;
      await expectLater(
        BusinessDaysRepository(client).close('sucursal', 'jornada'),
        throwsA(same(error)),
      );
      expect(client.open, true);
    }
  });

  testWidgets(
    'El cierre muestra cada factura bloqueante sin cerrar la jornada',
    (tester) async {
      final client = ClienteDeJornadas();
      await tester.pumpWidget(app(client));
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await closeDay(tester);
      expect(client.closes, 1);
      expect(client.open, true);
      expect(find.text('Jornada abierta'), findsOneWidget);
      expect(find.text('Facturas que impiden el cierre'), findsOneWidget);
      expect(find.text('Emisor: Ana'), findsOneWidget);
      expect(find.text('Emisor: Luis'), findsOneWidget);
      expect(find.text('Factura: $blockedInvoiceId'), findsOneWidget);
      expect(find.text('Factura: $otherInvoiceId'), findsOneWidget);
    },
  );

  testWidgets(
    'Revisar una factura abre su detalle y actualiza la jornada al volver',
    (tester) async {
      final client = ClienteDeJornadas();
      final router = navigation();
      addTearDown(router.dispose);
      await tester.pumpWidget(app(client, router: router));
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await closeDay(tester);
      final review = find.byKey(const ValueKey('review-$blockedInvoiceId'));
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(find.text('Factura por revisar'), findsOneWidget);
      expect(find.text(blockedInvoiceId), findsOneWidget);
      await tester.tap(find.text('Volver a jornadas'));
      await tester.pumpAndSettle();
      expect(client.reads, 2);
      expect(client.closes, 1);
      expect(find.text('Facturas que impiden el cierre'), findsOneWidget);
      expect(
        find.text(
          'La lista corresponde al último intento. Revisa las facturas y vuelve a intentar el cierre.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Cambiar de sucursal descarta los bloqueos del intento anterior',
    (tester) async {
      final client = ClienteDeJornadas();
      await tester.pumpWidget(app(client));
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await closeDay(tester);
      await selectBranch(tester, 'Norte');
      expect(find.text('Facturas que impiden el cierre'), findsNothing);
      expect(find.text('Emisor: Ana'), findsNothing);
      expect(find.text('Jornada abierta'), findsOneWidget);
      expect(client.open, true);
    },
  );

  testWidgets('El cierre confirmado elimina los bloqueos anteriores', (
    tester,
  ) async {
    final client = ClienteDeJornadas();
    await tester.pumpWidget(app(client));
    await tester.pumpAndSettle();
    await selectBranch(tester);
    await closeDay(tester);
    client.allowClose = true;
    await closeDay(tester);
    expect(client.closes, 2);
    expect(client.open, false);
    expect(find.text('Jornada cerrada'), findsOneWidget);
    expect(find.text('Facturas que impiden el cierre'), findsNothing);
    expect(find.text('Hay facturas inconclusas.'), findsNothing);
  });

  testWidgets(
    'Un rechazo sin detalles mantiene el mensaje y acceso general a las facturas',
    (tester) async {
      final client = ClienteDeJornadas()
        ..rejection = ApiException(
          'Hay facturas inconclusas.',
          statusCode: 409,
          code: 'UnfinishedInvoices',
        );
      await tester.pumpWidget(app(client));
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await closeDay(tester);
      expect(find.text('Hay facturas inconclusas.'), findsOneWidget);
      expect(find.text('Ver facturas de la jornada'), findsOneWidget);
      expect(find.text('Facturas que impiden el cierre'), findsNothing);
      expect(client.open, true);
    },
  );

  testWidgets('El emisor sin nombre conserva su identificador', (tester) async {
    final details = blockingDetails();
    details['invoices'][0]['issuerName'] = '';
    final client = ClienteDeJornadas()
      ..rejection = ApiException(
        'Hay facturas inconclusas.',
        statusCode: 409,
        code: 'UnfinishedInvoices',
        details: details,
      );
    await tester.pumpWidget(app(client));
    await tester.pumpAndSettle();
    await selectBranch(tester);
    await closeDay(tester);
    expect(find.text('Emisor: emisor-ana'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 640),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('La lista de bloqueos admite texto grande en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final client = ClienteDeJornadas();
      await tester.pumpWidget(app(client, largeText: true));
      await tester.pumpAndSettle();
      await selectBranch(tester);
      await closeDay(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('review-$otherInvoiceId')),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
