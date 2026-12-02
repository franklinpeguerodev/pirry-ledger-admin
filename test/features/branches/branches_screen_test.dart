import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/branches/presentation/branches_screen.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

const _path = '/api/admin/branches';

class _ClienteSucursales extends Fake implements ApiClient {
  final branches = <Map<String, dynamic>>[
    {
      'id': 'global',
      'name': 'Todas',
      'address': 'Alcance global',
      'isAll': true,
      'active': true,
    },
    {
      'id': 'duarte',
      'name': 'Pirry – Duarte',
      'address': 'La Duarte',
      'isAll': false,
      'active': true,
    },
    {
      'id': 'centro',
      'name': 'Pirry – Centro',
      'address': 'El Centro',
      'isAll': false,
      'active': false,
    },
  ];
  final updates = <Map<String, dynamic>>[];
  bool rejectUpdate = false;
  bool rejectList = false;

  @override
  Future<dynamic> get(String path) async {
    expect(path, _path);
    if (rejectList) throw ApiException('No se pudo actualizar.');
    return branches;
  }

  @override
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    expect(path, '$_path/duarte');
    updates.add(body!);
    if (rejectUpdate) throw ApiException('La sucursal tiene usuarios activos.');
    final saved = {...branches[1], ...body};
    branches[1] = saved;
    return saved;
  }

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    expect(path, _path);
    final saved = {'id': 'norte', ...?body, 'isAll': false, 'active': true};
    branches.add(saved);
    return saved;
  }
}

Future<void> _openScreen(
  WidgetTester tester,
  _ClienteSucursales client, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(client)],
      child: MaterialApp(
        theme: adminTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const BranchesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Filtra sucursales físicas y conserva el conteo de activas', (
    tester,
  ) async {
    final client = _ClienteSucursales();
    await _openScreen(tester, client);

    expect(find.text('1 sucursal activa'), findsOneWidget);
    expect(find.text('Alcance global'), findsNothing);
    expect(find.text('La Duarte'), findsOneWidget);
    expect(find.text('El Centro'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Pirry – Centro'));
    await tester.pumpAndSettle();
    expect(find.text('La Duarte'), findsNothing);
    expect(find.text('El Centro'), findsOneWidget);
    expect(find.text('1 sucursal activa'), findsOneWidget);

    client.rejectList = true;
    final refresh = tester.state<RefreshIndicatorState>(
      find.byType(RefreshIndicator),
    );
    final result = refresh.show();
    await tester.pumpAndSettle();
    await result;
    expect(find.text('No se pudo actualizar.'), findsOneWidget);
    expect(find.text('El Centro'), findsOneWidget);
    expect(find.text('La Duarte'), findsNothing);
  });

  testWidgets('Conserva los datos y el estado si el servidor rechaza editar', (
    tester,
  ) async {
    final client = _ClienteSucursales()..rejectUpdate = true;
    await _openScreen(tester, client);

    await tester.tap(find.text('La Duarte'));
    await tester.pumpAndSettle();
    expect(client.updates, isEmpty);

    await tester.tap(find.byTooltip('Editar sucursal Pirry – Duarte'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'Nueva dirección');
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('La sucursal tiene usuarios activos.'), findsOneWidget);
    expect(find.text('Nueva dirección'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      false,
    );
    expect(client.branches[1]['active'], true);
    expect(client.branches[1]['address'], 'La Duarte');

    client.rejectUpdate = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(client.updates.last, {
      'name': 'Pirry – Duarte',
      'address': 'Nueva dirección',
      'active': false,
    });
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Nueva dirección'), findsOneWidget);
    expect(find.text('0 sucursales activas'), findsOneWidget);
  });

  testWidgets('Crea una sucursal y actualiza el conteo de activas', (
    tester,
  ) async {
    final client = _ClienteSucursales();
    await _openScreen(tester, client);

    await tester.tap(find.widgetWithText(FilledButton, 'Nueva sucursal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Pirry – Norte');
    await tester.enterText(find.byType(TextFormField).last, 'El Norte');
    await tester.tap(find.widgetWithText(FilledButton, 'Crear'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('2 sucursales activas'), findsOneWidget);
    expect(find.byTooltip('Editar sucursal Pirry – Norte'), findsOneWidget);
  });

  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('Mantiene las acciones con texto al 200 % en $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await _openScreen(tester, _ClienteSucursales(), textScale: 2);

      expect(tester.takeException(), isNull);
      expect(
        find.byTooltip('Editar sucursal Pirry – Duarte').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Nueva sucursal').hitTestable(),
        findsOneWidget,
      );
    });
  }
}
