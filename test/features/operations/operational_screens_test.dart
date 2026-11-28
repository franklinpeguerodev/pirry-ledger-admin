import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/debts/data/debts_repository.dart';
import 'package:pirry_ledger_admin/features/debts/presentation/debt_detail_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'operation_fixtures.dart';

class Debts extends Fake implements DebtsRepository {
  int rejected = 0;
  int confirmed = 0;
  bool fail = false;
  bool pending = true;
  @override
  Future<DebtSummary> get(String id) async => DebtSummary.fromJson({
    ...debtFixture(),
    'outstandingAmount': pending ? 100 : 50,
    'hasPendingTransfer': pending,
  });
  @override
  Future<DebtHistory> history(String id) async {
    final fixture = historyFixture();
    fixture['payments'][0]['status'] = pending ? 'Registered' : 'Confirmed';
    return DebtHistory.fromJson(fixture);
  }

  @override
  Future<DebtSummary> reject(String id, String paymentId, String reason) async {
    rejected++;
    if (fail) throw ApiException('El pago ya fue resuelto.');
    return get(id);
  }

  @override
  Future<DebtSummary> confirm(String id, String paymentId) async {
    confirmed++;
    pending = false;
    return get(id);
  }
}

Widget app({required Widget child, Debts? debts}) => ProviderScope(
  overrides: [
    if (debts != null) debtsRepositoryProvider.overrideWithValue(debts),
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
    openSalesProvider.overrideWith(
      (ref) async => throw StateError('Sin consulta en esta prueba'),
    ),
  ],
  child: MaterialApp(home: child),
);

void main() {
  testWidgets(
    'El rechazo de un abono exige motivo y conserva el texto ante un error',
    (tester) async {
      final debts = Debts()..fail = true;
      await tester.pumpWidget(
        app(
          debts: debts,
          child: const DebtDetailScreen(id: 'factura'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Rechazar transferencia'));
      await tester.tap(find.text('Rechazar transferencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.rejected, 0);
      await tester.enterText(find.byType(TextFormField), 'No recibida');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.rejected, 1);
      expect(debts.pending, true);
      expect(find.text('No recibida'), findsOneWidget);
      expect(find.text('El pago ya fue resuelto.'), findsOneWidget);
    },
  );

  testWidgets(
    'Confirmar un abono recarga el saldo y el historial del servidor',
    (tester) async {
      final debts = Debts();
      await tester.pumpWidget(
        app(
          debts: debts,
          child: const DebtDetailScreen(id: 'factura'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirmar transferencia'));
      await tester.tap(find.text('Confirmar transferencia'));
      await tester.pumpAndSettle();
      expect(debts.confirmed, 0);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(debts.confirmed, 1);
      expect(debts.pending, false);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(find.text('Confirmar transferencia'), findsNothing);
    },
  );
}
