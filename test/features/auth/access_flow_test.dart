import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/auth/presentation/login_screen.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_admin/features/auth/presentation/account_access_screen.dart';
import 'package:pirry_ledger_admin/features/auth/presentation/access_components.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

class ClienteSimulado extends Fake implements ApiClient {
  final requests = <(String, Map<String, dynamic>?)>[];
  Object? error;
  Completer<void>? pending;
  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    requests.add((path, body));
    if (pending != null) await pending!.future;
    if (error != null) throw error!;
    return null;
  }
}

Widget app(
  ClienteSimulado client, {
  bool login = false,
  bool largeText = false,
}) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(client)],
  child: MaterialApp(
    theme: adminTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(largeText ? 1.4 : 1),
      ),
      child: child!,
    ),
    home: login
        ? const LoginScreen()
        : const AccountAccessScreen(email: 'admin@example.com'),
  ),
);

Future<void> tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  // Espera el ajuste de foco y teclado antes de desplazar hasta la acción.
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder field(String key) =>
    find
        .descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(TextFormField),
        )
        .evaluate()
        .isEmpty
    ? find.byKey(Key(key))
    : find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(TextFormField),
      );

Future<void> fillReset(
  WidgetTester tester, {
  String confirmation = 'Prueba123',
}) async {
  await tester.enterText(field('recoveryCode'), 'codigo-de-prueba');
  await tester.enterText(field('newPassword'), 'Prueba123');
  await tester.enterText(field('confirmPassword'), confirmation);
}

void main() {
  testWidgets('El acceso reúne la ayuda y permite elegir un camino', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: adminTheme(), home: const LoginScreen()),
      ),
    );
    expect(find.text('Reenviar activación'), findsNothing);
    expect(find.text('Ingresar código de recuperación'), findsNothing);
    final help = find.text('¿No puedes entrar?');
    expect(help, findsOneWidget);
    await tester.ensureVisible(help);
    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.text('Olvidé mi contraseña'), findsOneWidget);
    expect(find.text('No recibí la activación'), findsOneWidget);
    expect(find.text('Ya tengo un código'), findsOneWidget);
  });

  testWidgets('La recuperación conecta correo, código y regreso al acceso', (
    tester,
  ) async {
    final client = ClienteSimulado();
    await tester.pumpWidget(app(client, login: true));
    await tester.enterText(
      find.byKey(const Key('loginEmail')),
      'admin@example.com',
    );
    await tap(tester, '¿No puedes entrar?');
    await tap(tester, 'Olvidé mi contraseña');
    expect(find.text('admin@example.com'), findsOneWidget);
    await tap(tester, 'Solicitar código');
    expect(client.requests.single.$1, '/api/auth/recovery');
    expect(client.requests.single.$2, {'email': 'admin@example.com'});
    expect(find.text('Revisa tu correo'), findsOneWidget);
    await tap(tester, 'Ingresar código');
    await fillReset(tester);
    await tap(tester, 'Guardar contraseña');
    expect(client.requests.last.$1, '/api/auth/reset-password');
    expect(client.requests.last.$2, {
      'code': 'codigo-de-prueba',
      'password': 'Prueba123',
    });
    expect(find.text('Tu nueva contraseña está lista'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Entrar al panel'), findsOneWidget);
    expect(
      find.text('Contraseña actualizada. Inicia sesión para continuar.'),
      findsOneWidget,
    );
    expect(find.text('admin@example.com'), findsOneWidget);
    expect(client.requests.length, 2);
  });

  testWidgets('Un código rechazado conserva campos y permite corregirlo', (
    tester,
  ) async {
    final client = ClienteSimulado()
      ..error = ApiException('El código no es válido.');
    await tester.pumpWidget(app(client));
    await tap(tester, 'Ya tengo un código');
    await fillReset(tester, confirmation: 'Otra1234');
    await tap(tester, 'Guardar contraseña');
    expect(client.requests, isEmpty);
    expect(find.text('Las contraseñas deben coincidir.'), findsOneWidget);
    await tester.enterText(field('confirmPassword'), 'Prueba123');
    await tap(tester, 'Guardar contraseña');
    expect(find.text('El código no es válido.'), findsOneWidget);
    expect(find.text('Tu nueva contraseña está lista'), findsNothing);
    expect(
      tester.widget<TextFormField>(field('recoveryCode')).controller!.text,
      'codigo-de-prueba',
    );
    expect(
      tester.widget<TextFormField>(field('newPassword')).controller!.text,
      'Prueba123',
    );
    client.error = null;
    await tester.enterText(field('recoveryCode'), 'codigo-corregido');
    await tap(tester, 'Guardar contraseña');
    expect(client.requests.last.$2!['code'], 'codigo-corregido');
    expect(find.text('Tu nueva contraseña está lista'), findsOneWidget);
  });

  testWidgets(
    'La activación responde igual para cualquier correo y permite corregirlo',
    (tester) async {
      final client = ClienteSimulado();
      await tester.pumpWidget(app(client));
      await tap(tester, 'No recibí la activación');
      await tap(tester, 'Solicitar enlace');
      const message =
          'Si la cuenta puede activarse, recibirás un correo con el enlace de activación.';
      expect(find.text(message), findsOneWidget);
      expect(client.requests.single.$1, '/api/auth/resend-activation');
      await tap(tester, 'Cambiar correo');
      await tester.enterText(
        find.byKey(const Key('recoveryEmail')),
        'desconocida@example.com',
      );
      await tap(tester, 'Solicitar enlace');
      expect(find.text(message), findsOneWidget);
      expect(client.requests.last.$2, {'email': 'desconocida@example.com'});
    },
  );

  testWidgets(
    'Durante el envío no se repite la solicitud ni se abandona el paso',
    (tester) async {
      final client = ClienteSimulado()..pending = Completer<void>();
      await tester.pumpWidget(app(client));
      await tap(tester, 'Olvidé mi contraseña');
      final button = find.text('Solicitar código');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      await tester.tap(find.text('Procesando…'));
      await tester.pump();
      expect(client.requests.length, 1);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.arrow_back_rounded),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Recupera tu contraseña'), findsOneWidget);
      client.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Revisa tu correo'), findsOneWidget);
    },
  );

  testWidgets('Un error inesperado mantiene el correo y habilita reintento', (
    tester,
  ) async {
    final client = ClienteSimulado()..error = StateError('detalle interno');
    await tester.pumpWidget(app(client));
    await tap(tester, 'Olvidé mi contraseña');
    await tap(tester, 'Solicitar código');
    expect(
      find.text('No pudimos completar la solicitud. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('detalle interno'), findsNothing);
    expect(find.text('admin@example.com'), findsOneWidget);
    expect(find.text('Revisa tu correo'), findsNothing);
    client.error = null;
    await tap(tester, 'Solicitar código');
    expect(find.text('Revisa tu correo'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 640),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('El flujo admite teclado y texto grande en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        app(ClienteSimulado(), login: true, largeText: true),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byKey(const Key('loginEmail')));
      await tester.enterText(
        find.byKey(const Key('loginEmail')),
        'admin@example.com',
      );
      await tester.ensureVisible(find.text('Entrar al panel'));
      expect(find.text('Entrar al panel').hitTestable(), findsOneWidget);
      await tap(tester, '¿No puedes entrar?');
      await tap(tester, 'Ya tengo un código');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await fillReset(tester);
      await tap(tester, 'Guardar contraseña');
      expect(find.text('Tu nueva contraseña está lista'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('La guía de contraseña admite letras y dígitos Unicode', () {
    expect(validateAccessPassword('ñññññññ1'), isNull);
    expect(validateAccessPassword('abcdefgh'), isNotNull);
    expect(validateAccessPassword('12345678'), isNotNull);
    expect(validateAccessPassword('abc1'), isNotNull);
  });
}
