import 'package:pirry_ledger_core/core/http/api_client.dart';

import '../../invoices/data/invoice_models.dart';

class DebtHistory {
  const DebtHistory({required this.payments, this.paidAtUtc});
  factory DebtHistory.fromJson(Map<String, dynamic> json) => DebtHistory(
    paidAtUtc: json['paidAtUtc'] == null
        ? null
        : DateTime.parse(json['paidAtUtc'] as String),
    payments: (json['payments'] as List<dynamic>)
        .map((item) => InvoicePayment.fromJson(item as Map<String, dynamic>))
        .toList(),
  );
  final DateTime? paidAtUtc;
  final List<InvoicePayment> payments;
}

class DebtsRepository {
  DebtsRepository(this._client);
  final ApiClient _client;

  Future<List<DebtSummary>> list({String? branchId}) async {
    final uri = Uri(
      path: '/api/billing/debts',
      queryParameters: {if (branchId != null) 'branchId': branchId},
    );
    final data = await _client.get(uri.toString());
    return (data as List<dynamic>)
        .map((item) => DebtSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<DebtSummary> get(String id) async => DebtSummary.fromJson(
    await _client.get('/api/billing/debts/$id') as Map<String, dynamic>,
  );
  Future<DebtHistory> history(String id) async => DebtHistory.fromJson(
    await _client.get('/api/admin/debts/$id/payments') as Map<String, dynamic>,
  );
  Future<DebtSummary> confirm(String id, String paymentId) async =>
      DebtSummary.fromJson(
        await _client.post('/api/admin/debts/$id/payments/$paymentId/confirm')
            as Map<String, dynamic>,
      );
  Future<DebtSummary> reject(
    String id,
    String paymentId,
    String reason,
  ) async => DebtSummary.fromJson(
    await _client.post(
      '/api/admin/debts/$id/payments/$paymentId/reject',
      body: {'reason': reason},
    ) as Map<String, dynamic>,
  );
}
