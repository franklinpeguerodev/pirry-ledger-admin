import 'package:pirry_ledger_core/core/http/api_client.dart';

import 'invoice_models.dart';

class InvoicesRepository {
  InvoicesRepository(this._client);

  final ApiClient _client;

  Future<List<Invoice>> list() async {
    final data = await _client.get('/api/billing/invoices');
    return (data as List<dynamic>)
        .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Invoice> get(String id) async {
    final data = await _client.get('/api/billing/invoices/$id');
    return Invoice.fromJson(data as Map<String, dynamic>);
  }

  Future<List<InvoiceEdit>> edits(String id) async {
    final data = await _client.get('/api/billing/invoices/$id/edits');
    return (data as List<dynamic>)
        .map((e) => InvoiceEdit.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Invoice> confirmTransfer(String id) async {
    final data = await _client.post(
      '/api/billing/invoices/$id/transfers/confirm',
    );
    return Invoice.fromJson(data as Map<String, dynamic>);
  }

  Future<Invoice> rejectTransfer(
    String id,
    String debtorName, {
    required String reason,
  }) async {
    final data = await _client.post(
      '/api/billing/invoices/$id/transfers/reject',
      body: {'debtorName': debtorName, 'reason': reason},
    );
    return Invoice.fromJson(data as Map<String, dynamic>);
  }

  Future<DebtSummary> registerDebtPayment(
    String id,
    double amount, {
    required String method,
  }) async {
    final data = await _client.post(
      '/api/billing/invoices/$id/payments',
      body: {'amount': amount, 'method': method},
    );
    return DebtSummary.fromJson(data as Map<String, dynamic>);
  }

  Future<Invoice> cancel(String id) async {
    final data = await _client.post('/api/billing/invoices/$id/cancel');
    return Invoice.fromJson(data as Map<String, dynamic>);
  }
}
