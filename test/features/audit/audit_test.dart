import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/core/theme/app_tokens.dart';
import 'package:pirry_ledger_admin/core/widgets/app_filter_chip.dart';
import 'package:pirry_ledger_admin/features/audit/data/audit_models.dart';
import 'package:pirry_ledger_admin/features/audit/data/audit_repository.dart';
import 'package:pirry_ledger_admin/features/audit/presentation/audit_screen.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/features/users/data/users_repository.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell.dart';

const _actor = '11111111-1111-4111-8111-111111111111';
const _entityId = '22222222-2222-4222-8222-222222222222';

class _AuditClient extends Fake implements ApiClient {
  final requests = <Uri>[];
  ApiException? error;
  bool emptyFirstPage = false;

  @override
  Future<dynamic> get(String path) async {
    final uri = Uri.parse(path);
    requests.add(uri);
    if (error case final failure?) throw failure;
    if (uri.path == '/api/admin/users') {
      return [
        {
          'id': _actor,
          'name': 'Ana Pérez',
          'email': 'caja@example.com',
          'createdAtUtc': '2026-11-29T10:00:00Z',
        },
        {
          'id': _entityId,
          'name': 'Joel Díaz',
          'email': 'joel@example.com',
          'createdAtUtc': '2026-11-29T10:00:00Z',
        },
      ];
    }
    final firstPage = uri.queryParameters['offset'] == '0';
    return {
      'entries': emptyFirstPage && firstPage
          ? []
          : [
              {
                'id': '33333333-3333-4333-8333-333333333333',
                'actorId': _actor,
                'action': firstPage ? 'UserRoleChanged' : 'UserDeactivated',
                'entity': 'User',
                'entityId': _entityId,
                'occurredAtUtc': '2026-11-30T15:30:00Z',
                'beforeValue': null,
                'afterValue': {'role': 'Administrator'},
              },
            ],
      'nextOffset': firstPage ? 50 : null,
    };
  }
}

TextButton _paginationButton(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(TextButton, label));

Future<void> _openAudit(
  WidgetTester tester,
  _AuditClient client,
  Size size, {
  double textScaleFactor = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        auditRepositoryProvider.overrideWithValue(AuditRepository(client)),
        usersRepositoryProvider.overrideWithValue(UsersRepository(client)),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
          child: child!,
        ),
        home: const Scaffold(body: AuditScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

GoRouter _auditShellRouter() => GoRouter(
  initialLocation: '/audit',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AdminShell(path: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Inicio')),
        ),
        GoRoute(path: '/audit', builder: (_, _) => const AuditScreen()),
      ],
    ),
  ],
);

void main() {
  test(
    'La consulta envía los filtros y conserva los valores del registro',
    () async {
      final client = _AuditClient();
      final page = await AuditRepository(client).list(
        filters: (
          actorId: _actor,
          entity: AuditEntity.user,
          from: DateTime(2026, 11, 29),
          to: DateTime(2026, 11, 30),
        ),
      );

      final request = client.requests.single;
      expect(request.path, '/api/audit');
      expect(request.queryParameters, {
        'actorId': _actor,
        'entity': 'User',
        'from': '2026-11-29',
        'to': '2026-11-30',
        'offset': '0',
        'pageSize': '50',
      });
      expect(page.nextOffset, 50);
      expect(page.entries.single.actorId, _actor);
      expect(page.entries.single.entityId, _entityId);
      expect(
        page.entries.single.occurredAtUtc,
        DateTime.utc(2026, 11, 30, 15, 30),
      );
      expect(page.entries.single.beforeValue, isNull);
      expect(page.entries.single.afterValue, {'role': 'Administrator'});
    },
  );

  for (final size in [
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'El detalle muestra ambos valores en ${size.width} × ${size.height}',
      (tester) async {
        await _openAudit(tester, _AuditClient(), size);
        await tester.tap(find.text('Rol cambiado'));
        await tester.pumpAndSettle();
        expect(find.text('Valor anterior'), findsOneWidget);
        expect(find.text('Valor nuevo'), findsOneWidget);
        expect(find.text('Sin valor'), findsOneWidget);
        expect(find.textContaining(_actor), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Los filtros se ajustan al texto ampliado al 200 %', (
    tester,
  ) async {
    await _openAudit(
      tester,
      _AuditClient(),
      const Size(360, 800),
      textScaleFactor: 2,
    );
    expect(find.byKey(const Key('audit-submit-filters')), findsOneWidget);
    expect(find.byKey(const Key('audit-clear-filters')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La tarjeta usa texto mayor y acciones compactas', (
    tester,
  ) async {
    await _openAudit(tester, _AuditClient(), const Size(390, 844));

    final heading = tester.widget<Text>(find.text('USUARIO'));
    final actorLabel = tester.widget<Text>(find.text('Buscar usuario'));
    final entityChip = tester.widget<AppFilterChip>(
      find.byKey(const Key('audit-entity-all')),
    );
    expect(heading.style?.fontSize, AppType.filter.fontSize);
    expect(actorLabel.style?.fontSize, AppType.section.fontSize);
    expect(entityChip.labelStyle?.fontSize, AppType.body.fontSize);
    expect(
      tester.getSize(find.byKey(const Key('audit-submit-filters'))).height,
      lessThan(AppSize.primaryButton),
    );
    expect(
      tester.getSize(find.byKey(const Key('audit-submit-filters'))).height,
      greaterThanOrEqualTo(AppSize.touchTarget),
    );
    expect(
      tester.getSize(find.byKey(const Key('audit-clear-filters'))).height,
      lessThan(AppSize.primaryButton),
    );
    expect(
      tester.getSize(find.byKey(const Key('audit-clear-filters'))).height,
      greaterThanOrEqualTo(AppSize.touchTarget),
    );
  });

  testWidgets(
    'Las opciones de entidad no cambian de posición al seleccionarse',
    (tester) async {
      await _openAudit(tester, _AuditClient(), const Size(390, 844));

      const labels = ['Todas', 'Usuario', 'Documento', 'Solicitud de permiso'];
      Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
      final initialPositions = {
        for (final label in labels) label: tester.getTopLeft(chip(label)),
      };
      expect(initialPositions['Documento']!.dy, initialPositions['Todas']!.dy);

      await tester.tap(chip('Documento'));
      await tester.pumpAndSettle();
      for (final label in labels) {
        expect(tester.getTopLeft(chip(label)), initialPositions[label]);
      }

      await tester.tap(chip('Solicitud de permiso'));
      await tester.pumpAndSettle();
      for (final label in labels) {
        expect(tester.getTopLeft(chip(label)), initialPositions[label]);
      }
    },
  );

  testWidgets('Auditoría conserva la marca y vuelve a Inicio desde el título', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _AuditClient();
    final navigation = _auditShellRouter();
    addTearDown(navigation.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auditRepositoryProvider.overrideWithValue(AuditRepository(client)),
          usersRepositoryProvider.overrideWithValue(UsersRepository(client)),
          notificationInboxProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp.router(
          theme: adminTheme(),
          routerConfig: navigation,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pirry Ledger'), findsOneWidget);
    expect(find.byKey(const Key('backToMainMenu')), findsOneWidget);
    expect(find.text('Auditoría'), findsOneWidget);
    await tester.tap(find.byKey(const Key('backToMainMenu')));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El filtro de usuario cubre el menú lateral en tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final navigation = _auditShellRouter();
    addTearDown(navigation.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auditRepositoryProvider.overrideWithValue(
            AuditRepository(_AuditClient()),
          ),
          usersRepositoryProvider.overrideWithValue(
            UsersRepository(_AuditClient()),
          ),
          notificationInboxProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp.router(
          theme: adminTheme(),
          routerConfig: navigation,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);

    await tester.tap(find.text('Buscar usuario'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    final barriers = find.byType(ModalBarrier);
    expect(barriers, findsWidgets);
    expect(tester.getRect(barriers.last).width, closeTo(1024, 1));
    expect(find.text('Filtrar por usuario'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets(
      'Los filtros de auditoría se adaptan a ${size.width} × ${size.height}',
      (tester) async {
        await _openAudit(tester, _AuditClient(), size);
        expect(find.byKey(const Key('audit-filters-panel')), findsOneWidget);
        expect(find.text('USUARIO'), findsOneWidget);
        expect(find.text('ENTIDAD'), findsOneWidget);
        expect(find.text('FECHAS'), findsOneWidget);
        expect(find.text('Desde'), findsOneWidget);
        expect(find.text('Hasta'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('La consulta usa el desplazamiento de la página siguiente', (
    tester,
  ) async {
    final client = _AuditClient();
    await _openAudit(tester, client, const Size(390, 844));
    expect(find.text('Página 1'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNotNull);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(client.requests.last.queryParameters['offset'], '50');
    expect(find.text('Página 2'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNotNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNull);
    expect(find.text('Usuario desactivado'), findsOneWidget);
    expect(find.text('Rol cambiado'), findsNothing);
    await tester.tap(find.text('Anterior'));
    await tester.pumpAndSettle();
    expect(client.requests.last.queryParameters['offset'], '0');
    expect(find.text('Página 1'), findsOneWidget);
  });

  testWidgets('La página vacía conserva la navegación siguiente disponible', (
    tester,
  ) async {
    final client = _AuditClient()..emptyFirstPage = true;
    await _openAudit(tester, client, const Size(390, 844));
    expect(find.text('No hay registros para esta consulta'), findsOneWidget);
    expect(
      find.text('Prueba con otra entidad o amplía el rango de fechas.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.history_rounded), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNotNull);
  });

  testWidgets('Cambiar filtros reinicia la consulta a la primera página', (
    tester,
  ) async {
    final client = _AuditClient();
    await _openAudit(tester, client, const Size(390, 844));
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('audit-entity-Document')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar'));
    await tester.pumpAndSettle();
    expect(client.requests.last.queryParameters['offset'], '0');
    expect(client.requests.last.queryParameters['entity'], 'Document');
  });

  testWidgets('Busca por nombre y correo y consulta por el usuario elegido', (
    tester,
  ) async {
    final client = _AuditClient();
    await _openAudit(tester, client, const Size(390, 844));
    await tester.tap(find.text('Buscar usuario'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrar por usuario'), findsOneWidget);
    final closeButton = find.byKey(const Key('audit-user-picker-close'));
    expect(closeButton, findsOneWidget);
    expect(tester.getTopLeft(closeButton).dy, greaterThan(200));
    final search = find.byKey(const Key('audit-user-search-field'));
    expect(search, findsOneWidget);
    expect(tester.getSize(search).height, AppSize.auditUserSearchFieldHeight);
    await tester.enterText(search, 'PÉREZ');
    await tester.pumpAndSettle();
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Joel Díaz'), findsNothing);
    await tester.enterText(search, 'caja@');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Pérez'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar'));
    await tester.pumpAndSettle();
    expect(client.requests.last.queryParameters['actorId'], _actor);
    await tester.tap(find.byTooltip('Quitar filtro de usuario'));
    await tester.tap(find.text('Consultar'));
    await tester.pumpAndSettle();
    expect(client.requests.last.queryParameters['actorId'], isNull);
  });

  testWidgets('El rechazo de acceso deja el historial oculto', (tester) async {
    final client = _AuditClient()
      ..error = ApiException(
        'No tiene permiso para consultar la auditoría.',
        statusCode: 403,
      );
    await _openAudit(tester, client, const Size(390, 844));
    expect(
      find.text('No tiene permiso para consultar la auditoría.'),
      findsOneWidget,
    );
    expect(find.text('Rol cambiado'), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
