import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/notifications/data/notifications_repository.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/notifications_screen.dart';

class Repository extends Fake implements NotificationsRepository {
  bool read = false;
  bool enabled = true;
  int marked = 0;
  bool reject = false;
  Completer<void>? saving;
  final queries = <EmailQueueQuery>[];

  @override
  Future<List<InboxNotification>> inbox() async => [
    InboxNotification(
      id: 'aviso',
      subject: 'Transferencia pendiente',
      body: 'Revisar el pago.',
      createdAtUtc: DateTime.utc(2026, 11, 27, 12),
      readAtUtc: read ? DateTime.utc(2026, 11, 27, 13) : null,
    ),
  ];

  @override
  Future<void> markRead(String id) async {
    marked++;
    if (reject) throw ApiException('Lectura rechazada.');
    read = true;
  }

  @override
  Future<int> markAllRead() async {
    marked++;
    read = true;
    return 1;
  }

  @override
  Future<bool> emailPreference() async => enabled;

  @override
  Future<void> setEmailPreference(bool value) async {
    if (saving != null) await saving!.future;
    if (reject) throw ApiException('Preferencia rechazada.');
    enabled = value;
  }

  @override
  Future<EmailQueuePage> emailQueue(EmailQueueQuery query) async {
    queries.add(query);
    return const EmailQueuePage(items: [], total: 51);
  }
}

Widget app(Repository repository, Widget child) => ProviderScope(
  overrides: [
    notificationsRepositoryProvider.overrideWithValue(repository),
    notificationInboxProvider.overrideWith(
      (ref) => ref.watch(notificationsRepositoryProvider).inbox(),
    ),
    notificationEmailPreferenceProvider.overrideWith(
      (ref) => ref.watch(notificationsRepositoryProvider).emailPreference(),
    ),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets(
    'Abrir un aviso conserva sin leer hasta la confirmación del servidor',
    (tester) async {
      final repository = Repository();
      await tester.pumpWidget(app(repository, const NotificationInbox()));
      await tester.pumpAndSettle();
      expect(repository.marked, 0);
      await tester.tap(find.text('Transferencia pendiente'));
      await tester.pumpAndSettle();
      expect(repository.marked, 0);
      await tester.ensureVisible(find.text('Marcar como leída'));
      await tester.tap(find.text('Marcar como leída'));
      await tester.pumpAndSettle();
      expect(repository.marked, 1);
      expect(repository.read, true);
      expect(find.textContaining('Leída ·'), findsOneWidget);
    },
  );

  testWidgets('Un rechazo conserva el aviso sin leer y muestra el mensaje', (
    tester,
  ) async {
    final repository = Repository()..reject = true;
    await tester.pumpWidget(app(repository, const NotificationInbox()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transferencia pendiente'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Marcar como leída'));
    await tester.tap(find.text('Marcar como leída'));
    await tester.pumpAndSettle();
    expect(repository.read, false);
    expect(find.text('Lectura rechazada.'), findsOneWidget);
    expect(find.textContaining('Sin leer ·'), findsOneWidget);
    expect(find.text('Revisar el pago.'), findsOneWidget);
  });

  testWidgets('Marcar todas actualiza el contador de lectura', (tester) async {
    final repository = Repository();
    await tester.pumpWidget(app(repository, const NotificationInbox()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar todas como leídas'));
    await tester.pumpAndSettle();
    expect(repository.marked, 1);
    expect(find.text('Sin leer (0)'), findsOneWidget);
  });

  testWidgets(
    'La preferencia espera al servidor y conserva su valor al fallar',
    (tester) async {
      final repository = Repository()
        ..reject = true
        ..saving = Completer<void>();
      await tester.pumpWidget(
        app(repository, const NotificationEmailPreference()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        true,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      repository.saving!.complete();
      await tester.pumpAndSettle();
      expect(repository.enabled, true);
      expect(find.text('Preferencia rechazada.'), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        true,
      );
    },
  );
}
