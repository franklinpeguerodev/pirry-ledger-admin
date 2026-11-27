import 'package:pirry_ledger_core/core/http/api_client.dart';

class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.subject,
    required this.body,
    required this.createdAtUtc,
    this.readAtUtc,
  });
  factory InboxNotification.fromJson(Map<String, dynamic> json) =>
      InboxNotification(
        id: json['id'] as String,
        subject: json['subject'] as String,
        body: json['body'] as String,
        createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
        readAtUtc: json['readAtUtc'] == null
            ? null
            : DateTime.parse(json['readAtUtc'] as String),
      );
  final String id;
  final String subject;
  final String body;
  final DateTime createdAtUtc;
  final DateTime? readAtUtc;
  bool get isRead => readAtUtc != null;
}

enum EmailQueueStatus {
  pending('Pending', 'Pendiente'),
  processing('Processing', 'En proceso'),
  sent('Sent', 'Enviado'),
  cancelled('Cancelled', 'Cancelado'),
  failed('Failed', 'Fallido'),
  uncertain('Uncertain', 'Resultado incierto');

  const EmailQueueStatus(this.wireValue, this.label);
  final String wireValue;
  final String label;
  static String labelFor(String value) =>
      EmailQueueStatus.values
          .where((item) => item.wireValue == value)
          .firstOrNull
          ?.label ??
      'Estado desconocido';
}

class QueuedEmail {
  const QueuedEmail({
    required this.id,
    required this.recipient,
    required this.subject,
    required this.status,
    required this.attempts,
    required this.createdAtUtc,
    this.sentAtUtc,
    this.lastAttemptAtUtc,
    this.statusChangedAtUtc,
    this.lastError,
  });
  factory QueuedEmail.fromJson(Map<String, dynamic> json) => QueuedEmail(
    id: json['id'] as String,
    recipient: json['recipient'] as String,
    subject: json['subject'] as String,
    status: json['status'] as String,
    attempts: json['attempts'] as int,
    createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
    sentAtUtc: _date(json['sentAtUtc']),
    lastAttemptAtUtc: _date(json['lastAttemptAtUtc']),
    statusChangedAtUtc: _date(json['statusChangedAtUtc']),
    lastError: json['lastError'] as String?,
  );
  static DateTime? _date(dynamic value) =>
      value == null ? null : DateTime.parse(value as String);
  final String id;
  final String recipient;
  final String subject;
  final String status;
  final int attempts;
  final DateTime createdAtUtc;
  final DateTime? sentAtUtc;
  final DateTime? lastAttemptAtUtc;
  final DateTime? statusChangedAtUtc;
  final String? lastError;
}

class EmailQueuePage {
  const EmailQueuePage({required this.items, required this.total});
  factory EmailQueuePage.fromJson(Map<String, dynamic> json) => EmailQueuePage(
    items: (json['items'] as List<dynamic>)
        .map((item) => QueuedEmail.fromJson(item as Map<String, dynamic>))
        .toList(),
    total: json['total'] as int,
  );
  final List<QueuedEmail> items;
  final int total;
}

class EmailQueueQuery {
  const EmailQueueQuery({
    this.status,
    this.fromUtc,
    this.toUtc,
    this.offset = 0,
    this.limit = 50,
  });
  final EmailQueueStatus? status;
  final DateTime? fromUtc;
  final DateTime? toUtc;
  final int offset;
  final int limit;
  Uri get uri => Uri(
    path: '/api/notifications/email-queue',
    queryParameters: {
      if (status != null) 'status': status!.wireValue,
      if (fromUtc != null) 'fromUtc': fromUtc!.toUtc().toIso8601String(),
      if (toUtc != null) 'toUtc': toUtc!.toUtc().toIso8601String(),
      'offset': '$offset',
      'limit': '$limit',
    },
  );
}

class NotificationsRepository {
  NotificationsRepository(this._client);
  final ApiClient _client;

  Future<List<InboxNotification>> inbox() async {
    final data = await _client.get('/api/notifications');
    return (data as List<dynamic>)
        .map((item) => InboxNotification.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> markRead(String id) async {
    await _client.post('/api/notifications/$id/read');
  }

  Future<int> markAllRead() async {
    final data = await _client.post('/api/notifications/read-all');
    return data['marked'] as int;
  }

  Future<bool> emailPreference() async {
    final data = await _client.get('/api/notifications/email-preference');
    return data['emailEnabled'] as bool;
  }

  Future<void> setEmailPreference(bool enabled) async {
    await _client.put(
      '/api/notifications/email-preference',
      body: {'emailEnabled': enabled},
    );
  }

  Future<EmailQueuePage> emailQueue(EmailQueueQuery query) async {
    final data = await _client.get(query.uri.toString());
    return EmailQueuePage.fromJson(data as Map<String, dynamic>);
  }
}
