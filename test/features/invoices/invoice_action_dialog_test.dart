import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoice_action_dialog.dart';

class RejectedRepository extends Fake implements InvoicesRepository {
  int calls = 0;
  final pending = Completer<Invoice>();

  @override
  Future<Invoice> rejectTransfer(String id, String debtorName, {required String reason}) {
    calls++;
    return pending.future;
  }
}

void main() {
  testWidgets('El rechazo exige motivo y conserva los datos tras un error', (tester) async {
    final repository = RejectedRepository();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: InvoiceActionDialog(
      repository: repository, invoiceId: 'factura', isPayment: false,
    ))));
    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    expect(repository.calls, 0);
    await tester.enterText(find.byType(TextFormField).first, 'Cliente');
    await tester.enterText(find.byType(TextFormField).last, 'No recibida');
    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    expect(repository.calls, 1);
    expect(find.text('Procesando…'), findsOneWidget);
    repository.pending.completeError(ApiException('Operación rechazada.'));
    await tester.pumpAndSettle();
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('No recibida'), findsOneWidget);
    expect(find.text('Operación rechazada.'), findsOneWidget);
    expect(find.text('Confirmar'), findsOneWidget);
  });
}
