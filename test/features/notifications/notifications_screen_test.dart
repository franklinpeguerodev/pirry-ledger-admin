import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/notifications/data/notifications_repository.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/notifications_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/presentation/email_queue_screen.dart';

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

Widget app(
  Repository repository,
  Widget child, {
  bool disableAnimations = false,
}) => ProviderScope(
  overrides: [
    notificationsRepositoryProvider.overrideWithValue(repository),
    notificationInboxProvider.overrideWith(
      (ref) => ref.watch(notificationsRepositoryProvider).inbox(),
    ),
    notificationEmailPreferenceProvider.overrideWith(
      (ref) => ref.watch(notificationsRepositoryProvider).emailPreference(),
    ),
  ],
  child: MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: Scaffold(body: child),
  ),
);

TextButton _paginationButton(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(TextButton, label));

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
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch)).value, true);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      repository.saving!.complete();
      await tester.pumpAndSettle();
      expect(repository.enabled, true);
      expect(find.text('Preferencia rechazada.'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, true);
    },
  );

  testWidgets('La cola pagina y reinicia la página al filtrar por estado', (
    tester,
  ) async {
    final repository = Repository();
    await tester.pumpWidget(app(repository, const EmailQueueScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Página 1 · 51 correos'), findsOneWidget);
    expect(find.text('Sin correos para estos filtros.'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNotNull);
    await tester.ensureVisible(find.text('Siguiente'));
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(repository.queries.last.offset, 50);
    expect(find.text('Página 2 · 51 correos'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNotNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNull);
    final selector = find.text('Todos los estados');
    await tester.ensureVisible(selector);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fallido').last);
    await tester.pumpAndSettle();
    expect(repository.queries.last.offset, 0);
    expect(repository.queries.last.status, EmailQueueStatus.failed);
    expect(find.text('Página 1 · 51 correos'), findsOneWidget);
  });
  testWidgets('La campana abre un modal con pestañas y permite cerrarlo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = Repository();
    await tester.pumpWidget(
      app(
        repository,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showNotificationsModal(context),
            child: const Text('Abrir bandeja'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir bandeja'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    final modal = tester.getRect(find.byType(NotificationsScreen));
    expect(modal.width, greaterThan(320));
    expect(modal.width, lessThanOrEqualTo(360));
    expect(modal.height, greaterThan(600));
    expect(modal.height, lessThanOrEqualTo(740));
    expect(modal.top, greaterThanOrEqualTo(0));
    expect(modal.bottom, lessThanOrEqualTo(740));
    expect(find.byType(ModalBarrier), findsWidgets);
    expect(find.text('Transferencia pendiente'), findsOneWidget);
    await tester.tap(find.text('Correo'));
    await tester.pumpAndSettle();
    expect(find.text('Correo de notificaciones'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Cerrar notificaciones'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.text('Abrir bandeja'), findsOneWidget);
  });

  for (final closeModal in [
    ('Atrás', (WidgetTester tester) => tester.binding.handlePopRoute()),
    ('toque fuera', (WidgetTester tester) => tester.tapAt(const Offset(5, 5))),
  ]) {
    testWidgets(
      'Cerrar notificaciones con ${closeModal.$1} conserva la pantalla anterior',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = Repository();
        await tester.pumpWidget(
          app(
            repository,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showNotificationsModal(context),
                child: const Text('Abrir bandeja'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir bandeja'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsOneWidget);
        await closeModal.$2(tester);
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsNothing);
        expect(find.text('Abrir bandeja'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Notificaciones conserva sus tres pestañas con movimiento reducido',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2220);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = Repository();
      await tester.pumpWidget(
        app(
          repository,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showNotificationsModal(context),
              child: const Text('Abrir bandeja'),
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.tap(find.text('Abrir bandeja'));
      await tester.pump();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      await tester.tap(find.text('Correo'));
      await tester.pumpAndSettle();
      expect(find.text('Correo de notificaciones'), findsOneWidget);
      await tester.tap(find.text('Envíos'));
      await tester.pumpAndSettle();
      expect(find.text('Todos los estados'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsNothing);
      expect(find.text('Abrir bandeja'), findsOneWidget);
    },
  );
}
