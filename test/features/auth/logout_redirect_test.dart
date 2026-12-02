import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/app.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_home.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/core/storage/secure_token_storage.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

class AlmacenSimulado extends Fake implements SecureTokenStorage {
  String? token = 'sesion-simulada';
  int clears = 0;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<void> clearToken() async {
    token = null;
    clears++;
  }
}

class ClienteSimulado extends Fake implements ApiClient {
  bool failLogout = false;
  int logouts = 0;

  @override
  Future<dynamic> get(String path) async {
    if (path == '/me') {
      return {
        'name': 'Administración',
        'email': 'admin@example.com',
        'role': 'Administrator',
      };
    }
    if (path == '/api/reports/business/open-sales') {
      return {'sold': 0, 'branches': []};
    }
    return [];
  }

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    if (path == '/api/auth/login') return {'token': 'sesion-simulada'};
    if (path == '/api/auth/logout') {
      logouts++;
      if (failLogout) throw ApiException('No se pudo conectar.');
      return null;
    }
    throw StateError('Operación inesperada: $path');
  }
}

Future<ProviderContainer> openApp(
  WidgetTester tester,
  AlmacenSimulado storage,
  ClienteSimulado client,
) async {
  final container = ProviderContainer(
    overrides: [
      secureTokenStorageProvider.overrideWithValue(storage),
      apiClientProvider.overrideWithValue(client),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const PirryLedgerAdminApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> logout(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Mi cuenta'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cerrar sesión'));
  await tester.pumpAndSettle();
}

void expectLoggedOut(ProviderContainer container, AlmacenSimulado storage) {
  expect(storage.token, isNull);
  expect(storage.clears, 1);
  expect(container.read(authControllerProvider).isAuthenticated, isFalse);
  expect(
    container.read(routerProvider).routeInformationProvider.value.uri.path,
    '/login',
  );
  expect(find.text('Entrar al panel'), findsOneWidget);
  expect(find.text('Panel de administración'), findsNothing);
}

void main() {
  testWidgets('La cuenta muestra el perfil y sus acciones', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final storage = AlmacenSimulado();
    final client = ClienteSimulado();
    final container = await openApp(tester, storage, client);

    await tester.tap(find.byTooltip('Mi cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Nombre'), findsOneWidget);
    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('admin@example.com'), findsOneWidget);
    expect(find.text('Rol'), findsOneWidget);
    expect(find.text('Administrador'), findsNWidgets(2));
    expect(
      find.widgetWithText(FilledButton, 'Cambiar contraseña'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Cerrar sesión'),
      findsOneWidget,
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Cambiar contraseña'));
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/change-password',
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(390, 844),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('Cerrar una sesión restaurada abre el login en $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final storage = AlmacenSimulado();
      final client = ClienteSimulado();
      final container = await openApp(tester, storage, client);
      expect(find.text('Panel de administración'), findsOneWidget);
      await logout(tester);
      expect(client.logouts, 1);
      expectLoggedOut(container, storage);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Entrar al panel'), findsOneWidget);
      container.read(routerProvider).go('/home');
      await tester.pumpAndSettle();
      expectLoggedOut(container, storage);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Un fallo de red al salir limpia la sesión y abre el login', (
    tester,
  ) async {
    final storage = AlmacenSimulado();
    final client = ClienteSimulado()..failLogout = true;
    final container = await openApp(tester, storage, client);
    await logout(tester);
    expect(client.logouts, 1);
    expectLoggedOut(container, storage);
  });

  testWidgets('El acceso nuevo también permite salir automáticamente', (
    tester,
  ) async {
    final storage = AlmacenSimulado()..token = null;
    final client = ClienteSimulado();
    final container = await openApp(tester, storage, client);
    expect(find.text('Entrar al panel'), findsOneWidget);
    await container
        .read(authControllerProvider.notifier)
        .login('admin@example.com', 'clave-simulada');
    await tester.pumpAndSettle();
    expect(find.text('Panel de administración'), findsOneWidget);
    await logout(tester);
    expectLoggedOut(container, storage);
  });

  testWidgets('Una sesión invalidada retira también una pantalla superpuesta', (
    tester,
  ) async {
    final storage = AlmacenSimulado();
    final container = await openApp(tester, storage, ClienteSimulado());
    Navigator.of(tester.element(find.byType(AdminHome))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Detalle protegido')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detalle protegido'), findsOneWidget);
    container.read(authControllerProvider.notifier).handleUnauthorized();
    await tester.pumpAndSettle();
    expectLoggedOut(container, storage);
    expect(find.text('Detalle protegido'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
