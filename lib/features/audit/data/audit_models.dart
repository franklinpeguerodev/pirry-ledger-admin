enum AuditEntity {
  user('User', 'Usuario'),
  document('Document', 'Documento'),
  permissionRequest('PermissionRequest', 'Solicitud de permiso');

  const AuditEntity(this.code, this.label);
  final String code;
  final String label;

  static String labelFor(String code) =>
      values.where((entity) => entity.code == code).firstOrNull?.label ?? code;
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actorId,
    required this.action,
    required this.entity,
    required this.entityId,
    required this.occurredAtUtc,
    required this.beforeValue,
    required this.afterValue,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: json['id'] as String,
    actorId: json['actorId'] as String,
    action: json['action'] as String,
    entity: json['entity'] as String,
    entityId: json['entityId'] as String,
    occurredAtUtc: DateTime.parse(json['occurredAtUtc'] as String).toUtc(),
    beforeValue: json['beforeValue'],
    afterValue: json['afterValue'],
  );

  final String id;
  final String actorId;
  final String action;
  final String entity;
  final String entityId;
  final DateTime occurredAtUtc;
  final Object? beforeValue;
  final Object? afterValue;
}

class AuditPage {
  const AuditPage({required this.entries, required this.nextOffset});

  factory AuditPage.fromJson(Map<String, dynamic> json) => AuditPage(
    entries: [
      for (final entry in json['entries'] as List<dynamic>)
        AuditEntry.fromJson(entry as Map<String, dynamic>),
    ],
    nextOffset: json['nextOffset'] as int?,
  );

  final List<AuditEntry> entries;
  final int? nextOffset;
}
