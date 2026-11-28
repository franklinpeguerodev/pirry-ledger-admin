import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

class BlockingInvoice {
  const BlockingInvoice({
    required this.invoiceId,
    required this.issuerId,
    required this.issuerName,
  });
  final String invoiceId;
  final String issuerId;
  final String issuerName;

  static List<BlockingInvoice>? fromDetails(Map<String, dynamic> details) {
    final rows = details['invoices'];
    if (rows is! List || rows.isEmpty) return null;
    final invoices = <BlockingInvoice>[];
    for (final row in rows) {
      if (row is! Map<String, dynamic> ||
          row['invoiceId'] is! String ||
          row['issuerId'] is! String ||
          row['issuerName'] is! String ||
          (row['invoiceId'] as String).isEmpty ||
          (row['issuerId'] as String).isEmpty) {
        return null;
      }
      invoices.add(
        BlockingInvoice(
          invoiceId: row['invoiceId'] as String,
          issuerId: row['issuerId'] as String,
          issuerName: row['issuerName'] as String,
        ),
      );
    }
    return List.unmodifiable(invoices);
  }
}

class ClosingBlockedException extends ApiException {
  ClosingBlockedException(ApiException error, this.invoices)
    : super(
        error.message,
        statusCode: error.statusCode,
        code: error.code,
        details: error.details,
      );
  final List<BlockingInvoice> invoices;
}

class BusinessDay {
  const BusinessDay({
    required this.id,
    required this.branchId,
    required this.businessDate,
    required this.isOpen,
    required this.isReopened,
    required this.openedAtUtc,
    required this.issueDeadlineUtc,
    this.lastClosedAtUtc,
    this.lastClosedByUserId,
    this.closing,
  });
  factory BusinessDay.fromJson(Map<String, dynamic> json) => BusinessDay(
    id: json['id'] as String,
    branchId: json['branchId'] as String,
    businessDate: json['businessDate'] as String,
    isOpen: json['isOpen'] as bool,
    isReopened: json['isReopened'] as bool,
    openedAtUtc: DateTime.parse(json['openedAtUtc'] as String),
    issueDeadlineUtc: DateTime.parse(json['issueDeadlineUtc'] as String),
    lastClosedAtUtc: json['lastClosedAtUtc'] == null
        ? null
        : DateTime.parse(json['lastClosedAtUtc'] as String),
    lastClosedByUserId: json['lastClosedByUserId'] as String?,
    closing: (json['closing'] as Map<String, dynamic>?)?.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    ),
  );
  final String id;
  final String branchId;
  final String businessDate;
  final bool isOpen;
  final bool isReopened;
  final DateTime openedAtUtc;
  final DateTime issueDeadlineUtc;
  final DateTime? lastClosedAtUtc;
  final String? lastClosedByUserId;
  final Map<String, double>? closing;
}

class BusinessDaysRepository {
  BusinessDaysRepository(this._client);
  final ApiClient _client;
  Future<BusinessDay?> current(String branchId) async {
    final data = await _client.get(
      '/api/billing/branches/$branchId/business-days/current',
    );
    return data == null
        ? null
        : BusinessDay.fromJson(data as Map<String, dynamic>);
  }

  Future<BusinessDay> close(String branchId, String id) async {
    try {
      return BusinessDay.fromJson(
        await _client.post(
          '/api/billing/branches/$branchId/business-days/$id/close',
        ) as Map<String, dynamic>,
      );
    } on ApiException catch (error) {
      if (error.statusCode == 409 && error.code == 'UnfinishedInvoices') {
        final invoices = BlockingInvoice.fromDetails(error.details);
        if (invoices != null) throw ClosingBlockedException(error, invoices);
      }
      rethrow;
    }
  }

  Future<BusinessDay> reopen(String branchId, String id) async =>
      BusinessDay.fromJson(
        await _client.post(
          '/api/billing/branches/$branchId/business-days/$id/reopen',
        ) as Map<String, dynamic>,
      );
}
