import 'package:pirry_ledger_core/core/http/api_client.dart';

import 'audit_models.dart';

typedef AuditFilters = ({
  String? actorId,
  AuditEntity? entity,
  DateTime? from,
  DateTime? to,
});

String auditDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

class AuditRepository {
  AuditRepository(this._client);

  static const pageSize = 50;
  final ApiClient _client;

  Future<AuditPage> list({
    required AuditFilters filters,
    int offset = 0,
  }) async {
    final (:actorId, :entity, :from, :to) = filters;
    final uri = Uri(
      path: '/api/audit',
      queryParameters: {
        if (actorId != null) 'actorId': actorId,
        if (entity != null) 'entity': entity.code,
        if (from != null) 'from': auditDate(from),
        if (to != null) 'to': auditDate(to),
        'offset': '$offset',
        'pageSize': '$pageSize',
      },
    );
    return AuditPage.fromJson(
      await _client.get(uri.toString()) as Map<String, dynamic>,
    );
  }
}
