import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/branches/data/branches_repository.dart';
import 'package:pirry_ledger_admin/features/users/data/user_models.dart';
import 'package:pirry_ledger_admin/features/users/data/users_repository.dart';
import 'package:pirry_ledger_admin/features/users/presentation/users_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';

class _UsersRepository extends Fake implements UsersRepository {
  _UsersRepository({List<ListedUser>? users})
    : users =
          users ??
          [
            ListedUser(
              id: 'usuario',
              name: 'Ana Pérez',
              email: 'ana@example.com',
              role: 'Standard',
              active: true,
              createdAtUtc: DateTime.utc(2026, 11, 30),
            ),
          ];

  final List<ListedUser> users;
  int forceResetCalls = 0;
  int createUserCalls = 0;
  String? createdName;
  String? createdEmail;
  String? createdPassword;
  String? createdBranchId;
  bool rejectReset = false;

  @override
  Future<List<ListedUser>> list() async => users;

  @override
  Future<void> forceReset(String id) async {
    forceResetCalls++;
    expect(id, 'usuario');
    if (rejectReset) throw ApiException('No se pudo restablecer la cuenta.');
  }

  @override
  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required String branchId,
  }) async {
    createUserCalls++;
    createdName = name;
    createdEmail = email;
    createdPassword = password;
    createdBranchId = branchId;
  }
}

class _BranchesRepository extends Fake implements BranchesRepository {
  @override
  Future<List<Branch>> list() async => const [
    Branch(
      id: 'sucursal',
      name: 'Sucursal Centro',
      address: 'Calle Principal',
      isAll: false,
      active: true,
    ),
  ];
}

Future<void> _openResetDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Acciones de usuario'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Forzar restablecimiento'));
  await tester.pumpAndSettle();
}

Widget _app(_UsersRepository repository) => ProviderScope(
  overrides: [
    usersRepositoryProvider.overrideWithValue(repository),
    branchesRepositoryProvider.overrideWithValue(_BranchesRepository()),
  ],
  child: const MaterialApp(home: UsersScreen()),
);

void main() {
  testWidgets(
    'Crear usuario conserva los datos y permite seleccionar una sucursal',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _UsersRepository();
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nuevo usuario'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Nuevo usuario estándar'), findsOneWidget);
      expect(find.text('NOMBRE'), findsOneWidget);
      expect(find.text('EMAIL'), findsOneWidget);
      expect(find.text('CONTRASEÑA'), findsOneWidget);
      expect(find.text('SUCURSAL'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
      expect(find.byTooltip('Mostrar contraseña'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), '  María Pérez  ');
      await tester.enterText(
        find.byType(TextField).at(1),
        '  maria@example.com  ',
      );
      await tester.enterText(find.byType(TextField).at(2), 'secreta');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sucursal Centro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();

      expect(repository.createUserCalls, 1);
      expect(repository.createdName, 'María Pérez');
      expect(repository.createdEmail, 'maria@example.com');
      expect(repository.createdPassword, 'secreta');
      expect(repository.createdBranchId, 'sucursal');
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('La hoja muestra las acciones del usuario y permite elegir una', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_UsersRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Acciones de usuario'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Ana Pérez'), findsNWidgets(2));
    expect(find.text('Estándar'), findsNWidgets(2));
    expect(find.text('Cambiar rol'), findsOneWidget);
    expect(find.text('Forzar restablecimiento'), findsOneWidget);
    expect(find.text('Desbloquear'), findsOneWidget);
    expect(find.text('Asignar sucursal'), findsOneWidget);
    expect(find.text('Desactivar'), findsOneWidget);

    await tester.tap(find.text('Cambiar rol'));
    await tester.pumpAndSettle();
    expect(find.text('Cambiar rol'), findsOneWidget);
    await tester.tap(find.text('Standard'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets(
    'El resumen y las tarjetas muestran rol, estado y fecha con texto ampliado',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _UsersRepository(
        users: [
          ListedUser(
            id: 'admin',
            name: 'Ana Pérez',
            email: 'ana@example.com',
            role: 'Administrator',
            active: true,
            createdAtUtc: DateTime.utc(2026, 11, 30),
          ),
          ListedUser(
            id: 'standard',
            name: 'Luis Gómez',
            email: 'luis@example.com',
            role: 'Standard',
            active: false,
            createdAtUtc: DateTime.utc(2026, 11, 29),
          ),
        ],
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: _app(repository),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 usuarios · 1 activo'), findsOneWidget);
      expect(find.byKey(const Key('backToMainMenu')), findsOneWidget);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.text('Administrador'), findsOneWidget);
      expect(find.text('Estándar'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.text('Inactivo'), findsOneWidget);
      expect(find.textContaining('Creación'), findsNWidgets(2));
      expect(find.byTooltip('Acciones de usuario'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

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
