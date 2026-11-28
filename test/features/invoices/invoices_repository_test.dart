import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';

class RecordingClient extends Fake implements ApiClient {
  String? path;
  Map<String, dynamic>? body;
  dynamic response;

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    this.path = path;
    this.body = body;
    return response;
  }
}

void main() {
  test('El rechazo envía el deudor y el motivo al servidor', () async {
    final client = RecordingClient()
      ..response = {
        'id': 'factura',
        'state': 'InDebt',
        'branchId': 'sucursal',
        'issuedAtUtc': '2026-11-27T12:00:00Z',
        'total': 100,
        'paidAmount': 0,
        'balance': 100,
      };
    await InvoicesRepository(
      client,
    ).rejectTransfer('factura', 'Cliente', reason: 'Transferencia no recibida');
    expect(client.path, '/api/billing/invoices/factura/transfers/reject');
    expect(client.body, {
      'debtorName': 'Cliente',
      'reason': 'Transferencia no recibida',
    });
  });

  for (final method in ['Cash', 'Transfer']) {
    test('El abono por $method interpreta el resumen de deuda', () async {
      final client = RecordingClient()
        ..response = {
          'invoiceId': 'factura',
          'branchId': 'sucursal',
          'debtorName': 'Cliente',
          'issuedAtUtc': '2026-11-27T12:00:00Z',
          'total': 100,
          'outstandingAmount': method == 'Cash' ? 75 : 100,
          'hasPendingTransfer': method == 'Transfer',
          'isSettled': false,
        };
      final debt = await InvoicesRepository(client)
          .registerDebtPayment('factura', 25, method: method);
      expect(client.path, '/api/billing/invoices/factura/payments');
      expect(client.body, {'amount': 25, 'method': method});
      expect(debt.invoiceId, 'factura');
      expect(debt.outstandingAmount, method == 'Cash' ? 75 : 100);
      expect(debt.hasPendingTransfer, method == 'Transfer');
      expect(debt.isSettled, isFalse);
    });
  }
}
