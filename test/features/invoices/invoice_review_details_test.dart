import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoice_detail_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/user_reference.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/payment_record_card.dart';

import 'invoice_metadata_test.dart' show invoiceFixture;

InvoicePayment paymentFixture({bool transfer = false}) =>
    InvoicePayment.fromJson({
      'id': 'pago',
      'kind': transfer ? 'Debt' : 'Sale',
      'method': transfer ? 'Transfer' : 'Cash',
      'status': transfer ? 'Rejected' : 'Confirmed',
      'amount': 100,
      'receivedAmount': transfer ? null : 150,
      'changeAmount': transfer ? null : 50,
      'registeredAtUtc': '2026-11-27T12:00:00Z',
      'registeredByUserId': 'cajero',
      'resolvedAtUtc': '2026-11-27T13:00:00Z',
      'resolvedByUserId': 'admin',
      'rejectionReason': transfer ? 'No se recibió el depósito.' : null,
    });

Widget paymentApp({bool transfer = false, bool failNames = false}) =>
    ProviderScope(
      overrides: [
        userDisplayNamesProvider.overrideWith((ref) async {
          if (failNames) throw StateError('Directorio no disponible');
          return {'cajero': 'Ana', 'admin': 'Luis'};
        }),
      ],
      child: MaterialApp(
        theme: adminTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaymentRecordCard(
              payment: paymentFixture(transfer: transfer),
            ),
          ),
        ),
      ),
    );

class FacturasSimuladas extends Fake implements InvoicesRepository {
  @override
  Future<Invoice> get(String id) async => Invoice.fromJson({
    ...invoiceFixture(),
    'payments': [
      {
        'id': 'pago',
        'kind': 'Sale',
        'method': 'Cash',
        'status': 'Confirmed',
        'amount': 100,
        'receivedAmount': 150,
        'changeAmount': 50,
        'registeredAtUtc': '2026-11-27T12:00:00Z',
        'registeredByUserId': 'cajero',
        'resolvedAtUtc': '2026-11-27T13:00:00Z',
        'resolvedByUserId': 'admin',
        'rejectionReason': null,
      },
    ],
  });
  @override
  Future<List<InvoiceEdit>> edits(String id) async => [
    InvoiceEdit(
      id: 'edicion',
      invoiceId: id,
      editedAtUtc: DateTime.utc(2026, 11, 27, 12),
      editedByUserId: 'editor',
      itemCount: 2,
    ),
  ];
}

class FacturaSinPagos extends Fake implements InvoicesRepository {
  @override
  Future<List<InvoiceEdit>> edits(String id) async => const [];

  @override
  Future<Invoice> get(String id) async => Invoice.fromJson({
    ...invoiceFixture(),
    'id': id,
    'state': 'NotDelivered',
    'issuedByUserName': 'Cajera de prueba',
    'issuedByUserId': '11111111-aaaa-1111-aaaa-111111111111',
    'businessDayId': '22222222-bbbb-2222-bbbb-222222222222',
    'total': 1500,
    'paidAmount': 0,
    'balance': 1500,
    'items': [
      {
        'id': 'producto',
        'name': 'La Pirry burger',
        'unitPrice': 300,
        'quantity': 5,
        'lineTotal': 1500,
      },
    ],
  });
}

void main() {
  for (final (size, scale) in [
    (const Size(390, 860), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(800, 1280), 2.0),
    (const Size(1280, 800), 2.0),
  ]) {
    testWidgets(
      'El detalle muestra el resumen y permite abrir el historial en $size a $scale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              invoicesRepositoryProvider.overrideWithValue(FacturaSinPagos()),
            ],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const InvoiceDetailScreen(id: '0a7cdfc2'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Factura 0a7cdfc2'), findsOneWidget);
        expect(find.text('Total de la factura'), findsOneWidget);
        expect(find.text('RD\$ 1,500.00'), findsNWidgets(3));
        expect(find.text('RD\$ 0.00'), findsOneWidget);
        expect(find.text('Sin entregar'), findsOneWidget);
        expect(find.text('La Pirry burger'), findsOneWidget);
        expect(find.text('Sin pagos registrados.'), findsOneWidget);
        final history = find.text('Historial de ediciones');
        await tester.ensureVisible(history);
        await tester.tap(history);
        await tester.pumpAndSettle();
        expect(find.text('Sin ediciones registradas.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('El historial muestra el responsable de la edición', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          invoicesRepositoryProvider.overrideWithValue(FacturasSimuladas()),
        ],
        child: const MaterialApp(
          home: InvoiceDetailScreen(id: '11111111-1111-1111-1111-111111111111'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Historial de ediciones'));
    await tester.tap(find.text('Historial de ediciones'));
    await tester.pumpAndSettle();
    expect(find.text('Editada por: editor'), findsOneWidget);
    expect(find.text('Productos: 2'), findsOneWidget);
    expect(find.text('2026-11-27 08:00:00 (RD)'), findsOneWidget);
  });

  testWidgets('El pago muestra recibido, cambio, fechas y responsables', (
    tester,
  ) async {
    await tester.pumpWidget(paymentApp());
    await tester.tap(find.text('Pago de venta · Efectivo'));
    await tester.pumpAndSettle();
    expect(find.text('Recibido: RD\$ 150.00'), findsOneWidget);
    expect(find.text('Cambio: RD\$ 50.00'), findsOneWidget);
    expect(find.text('Registrado: 2026-11-27 08:00:00 (RD)'), findsOneWidget);
    expect(find.text('Resuelto: 2026-11-27 09:00:00 (RD)'), findsOneWidget);
    expect(find.text('Registrado por: Ana'), findsOneWidget);
    expect(find.text('Resuelto por: Luis'), findsOneWidget);
  });

  testWidgets(
    'La transferencia rechazada conserva el motivo sin inventar recibido o cambio',
    (tester) async {
      await tester.pumpWidget(paymentApp(transfer: true));
      await tester.tap(find.text('Abono · Transferencia'));
      await tester.pumpAndSettle();
      expect(find.text('Rechazado'), findsOneWidget);
      expect(find.text('Motivo del rechazo'), findsOneWidget);
      expect(find.text('No se recibió el depósito.'), findsOneWidget);
      expect(find.textContaining('Recibido:'), findsNothing);
      expect(find.textContaining('Cambio:'), findsNothing);
    },
  );

  testWidgets(
    'Si el directorio falla se conserva la identificación de cada responsable',
    (tester) async {
      await tester.pumpWidget(paymentApp(failNames: true));
      await tester.tap(find.text('Pago de venta · Efectivo'));
      await tester.pumpAndSettle();
      expect(find.text('Registrado por: cajero'), findsOneWidget);
      expect(find.text('Resuelto por: admin'), findsOneWidget);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('El modelo conserva la resolución y admite respuestas anteriores', () {
    final payment = paymentFixture(transfer: true);
    expect(payment.resolvedByUserId, 'admin');
    expect(payment.rejectionReason, 'No se recibió el depósito.');
    final legacy = InvoicePayment.fromJson({
      'id': 'antiguo',
      'kind': 'Sale',
      'method': 'Cash',
      'status': 'Confirmed',
      'amount': 100,
      'registeredAtUtc': '2026-11-27T12:00:00Z',
      'registeredByUserId': 'cajero',
    });
    expect(legacy.resolvedByUserId, isNull);
    expect(legacy.resolvedAtUtc, isNull);
    expect(legacy.receivedAmount, isNull);
    expect(legacy.changeAmount, isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('Los detalles de pago admiten texto grande en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [userDisplayNamesProvider.overrideWith((ref) async => {})],
          child: MaterialApp(
            theme: adminTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.5),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: PaymentRecordCard(
                  payment: paymentFixture(transfer: true),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abono · Transferencia'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('No se recibió el depósito.'));
      expect(tester.takeException(), isNull);
    });
  }
}
