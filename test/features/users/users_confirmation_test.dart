import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/users/data/user_models.dart';
import 'package:pirry_ledger_admin/features/users/data/users_repository.dart';
import 'package:pirry_ledger_admin/features/users/presentation/users_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';

class _UsersRepository extends Fake implements UsersRepository {
  int forceResetCalls = 0;
  bool rejectReset = false;

  @override
  Future<List<ListedUser>> list() async => [
    ListedUser(
      id: 'usuario',
      name: 'Ana Pérez',
      email: 'ana@example.com',
      role: 'Standard',
      active: true,
      createdAtUtc: DateTime.utc(2026, 11, 30),
    ),
  ];

  @override
  Future<void> forceReset(String id) async {
    forceResetCalls++;
    expect(id, 'usuario');
    if (rejectReset) throw ApiException('No se pudo restablecer la cuenta.');
  }
}

Future<void> _openResetDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Acciones de usuario'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Forzar restablecimiento'));
  await tester.pumpAndSettle();
}

Widget _app(_UsersRepository repository) => ProviderScope(
  overrides: [usersRepositoryProvider.overrideWithValue(repository)],
  child: const MaterialApp(home: UsersScreen()),
);

void main() {
  testWidgets(
    'Cancelar no fuerza el restablecimiento y confirmar lo envía una vez',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _UsersRepository();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: _app(repository),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(StatusChip), findsNWidgets(2));
      expect(find.text('Estándar'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.byTooltip('Acciones de usuario'), findsOneWidget);

      await _openResetDialog(tester);
      expect(
        find.text('Forzar restablecimiento de contrasena para Ana Pérez?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repository.forceResetCalls, 0);

      await _openResetDialog(tester);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(repository.forceResetCalls, 1);
      expect(find.text('Restablecimiento forzado.'), findsOneWidget);
      expect(find.text('Ana Pérez'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
    },
  );

  testWidgets(
    'El rechazo de restablecimiento conserva el usuario y muestra el error',
    (tester) async {
      final repository = _UsersRepository()..rejectReset = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await _openResetDialog(tester);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(repository.forceResetCalls, 1);
      expect(find.text('No se pudo restablecer la cuenta.'), findsOneWidget);
      expect(find.text('Ana Pérez'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
    },
  );
}
