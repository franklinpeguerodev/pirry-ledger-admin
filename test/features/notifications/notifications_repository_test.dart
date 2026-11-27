import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/notifications/data/notifications_repository.dart';

class Client extends Fake implements ApiClient {
  String? method;
  String? path;
  Map<String, dynamic>? body;
  dynamic response;
  ApiException? error;
  dynamic record(String method, String path, [Map<String, dynamic>? body]) {
    this.method = method;
    this.path = path;
    this.body = body;
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<dynamic> get(String path) async => record('GET', path);
  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async =>
      record('POST', path, body);
  @override
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async =>
      record('PUT', path, body);
}

void main() {
  test(
    'Consultar la bandeja conserva las fechas de lectura sin modificarla',
    () async {
      final client = Client()
        ..response = [
          {
            'id': 'uno',
            'subject': 'Aviso',
            'body': 'Transferencia pendiente',
            'createdAtUtc': '2026-11-27T12:00:00Z',
            'readAtUtc': null,
          },
          {
            'id': 'dos',
            'subject': 'Resuelto',
            'body': 'Permiso resuelto',
            'createdAtUtc': '2026-11-27T12:00:00Z',
            'readAtUtc': '2026-11-27T13:00:00Z',
          },
        ];
      final items = await NotificationsRepository(client).inbox();
      expect(client.method, 'GET');
      expect(client.path, '/api/notifications');
      expect(items.first.isRead, false);
      expect(items.last.isRead, true);
      expect(items.first.body, 'Transferencia pendiente');
    },
  );

  test('Marcar una notificación admite respuesta sin contenido', () async {
    final client = Client();
    await NotificationsRepository(client).markRead('uno');
    expect(client.method, 'POST');
    expect(client.path, '/api/notifications/uno/read');
    expect(client.body, isNull);
  });

  test(
    'Marcar todas interpreta la cantidad confirmada por el servidor',
    () async {
      final client = Client()..response = {'marked': 3};
      expect(await NotificationsRepository(client).markAllRead(), 3);
      expect(client.path, '/api/notifications/read-all');
      expect(client.method, 'POST');
    },
  );

  test('La preferencia consulta y guarda el booleano del contrato', () async {
    final client = Client()..response = {'emailEnabled': true};
    final repository = NotificationsRepository(client);
    expect(await repository.emailPreference(), true);
    expect(client.method, 'GET');
    expect(client.path, '/api/notifications/email-preference');
    client.response = null;
    await repository.setEmailPreference(false);
    expect(client.method, 'PUT');
    expect(client.body, {'emailEnabled': false});
  });

  test('La cola conserva sus metadatos y filtros UTC con paginación', () async {
    final client = Client()
      ..response = {
        'total': 51,
        'items': [
          {
            'id': 'correo',
            'recipient': 'admin@example.com',
            'subject': 'Aviso',
            'status': 'Failed',
            'attempts': 5,
            'createdAtUtc': '2026-11-27T12:00:00Z',
            'sentAtUtc': null,
            'lastAttemptAtUtc': '2026-11-27T13:00:00Z',
            'statusChangedAtUtc': '2026-11-27T13:00:00Z',
            'lastError': 'Error de transporte.',
          },
        ],
      };
    final result = await NotificationsRepository(client).emailQueue(
      EmailQueueQuery(
        status: EmailQueueStatus.failed,
        fromUtc: DateTime.parse('2026-11-01T00:00:00-04:00'),
        toUtc: DateTime.parse('2026-11-27T23:59:59-04:00'),
        offset: 25,
        limit: 25,
      ),
    );
    final uri = Uri.parse(client.path!);
    expect(uri.path, '/api/notifications/email-queue');
    expect(uri.queryParameters, {
      'status': 'Failed',
      'fromUtc': '2026-11-01T04:00:00.000Z',
      'toUtc': '2026-11-28T03:59:59.000Z',
      'offset': '25',
      'limit': '25',
    });
    expect(result.total, 51);
    expect(result.items.single.attempts, 5);
    expect(result.items.single.sentAtUtc, isNull);
    expect(result.items.single.lastError, 'Error de transporte.');
  });

  test('La cola sin filtros conserva los seis estados y omite fechas', () {
    final uri = const EmailQueueQuery().uri;
    expect(uri.queryParameters, {'offset': '0', 'limit': '50'});
    expect(EmailQueueStatus.values.map((item) => item.wireValue), [
      'Pending',
      'Processing',
      'Sent',
      'Cancelled',
      'Failed',
      'Uncertain',
    ]);
  });

  test(
    'Un rechazo al guardar conserva el error controlado del servidor',
    () async {
      final client = Client()
        ..error = ApiException('Acceso denegado.', statusCode: 403);
      await expectLater(
        NotificationsRepository(client).setEmailPreference(false),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'estado',
            403,
          ),
        ),
      );
    },
  );
}
