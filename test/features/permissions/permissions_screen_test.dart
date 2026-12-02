import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/core/theme/app_tokens.dart';
import 'package:pirry_ledger_admin/features/notifications/notification_providers.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permission_models.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permissions_repository.dart';
import 'package:pirry_ledger_admin/features/permissions/presentation/permissions_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell.dart';

class EmptyPermissionRequests extends Fake implements PermissionsRepository {
  @override
  Future<List<PermissionRequest>> pending() async => [];

  @override
  Future<List<PermissionRequest>> mine() async => [];
}

GoRouter permissionsRouter() => GoRouter(
  initialLocation: '/permissions',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AdminShell(path: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Inicio')),
        ),
        GoRoute(
          path: '/permissions',
          builder: (_, _) => const PermissionsScreen(),
        ),
        GoRoute(
          path: '/reports',
          builder: (_, _) => const Scaffold(body: Text('Reportes')),
        ),
      ],
    ),
  ],
);

Widget permissionsApp(GoRouter router) => ProviderScope(
  overrides: [
    permissionsRepositoryProvider.overrideWithValue(EmptyPermissionRequests()),
    notificationInboxProvider.overrideWith((ref) async => []),
  ],
  child: MaterialApp.router(theme: adminTheme(), routerConfig: router),
);

void main() {
  testWidgets('Permisos presenta los estados vacíos de Pendientes y Más', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final navigation = permissionsRouter();
    addTearDown(navigation.dispose);
    await tester.pumpWidget(permissionsApp(navigation));
    await tester.pumpAndSettle();

    final pendingTab = find.byKey(const Key('permission-tab-pending'));
    final mineTab = find.byKey(const Key('permission-tab-mine'));
    final pendingBackground = find.byKey(
      const Key('permission-tab-background-pending'),
    );
    final mineBackground = find.byKey(
      const Key('permission-tab-background-mine'),
    );
    expect(pendingTab, findsOneWidget);
    expect(mineTab, findsOneWidget);
    expect(
      tester.getSize(pendingTab).width,
      closeTo(tester.getSize(mineTab).width, 0.5),
    );
    expect(
      tester.widget<Material>(pendingBackground).color,
      AppColors.brandPanel,
    );
    expect(tester.widget<Material>(mineBackground).color, AppColors.clear);
    expect(find.text('Sin solicitudes pendientes'), findsOneWidget);
    expect(
      find.descendant(of: pendingTab, matching: find.text('0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: mineTab, matching: find.text('0')),
      findsOneWidget,
    );
    expect(find.text('Pirry Ledger'), findsOneWidget);
    expect(find.byKey(const Key('backToMainMenu')), findsOneWidget);

    await tester.tap(mineTab);
    await tester.pumpAndSettle();
    expect(find.text('No has hecho solicitudes'), findsOneWidget);
    expect(tester.widget<Material>(mineBackground).color, AppColors.brandPanel);
    expect(find.text('Nueva solicitud'), findsNothing);

    await tester.tap(pendingTab);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Material>(pendingBackground).color,
      AppColors.brandPanel,
    );
    await tester.tap(find.byKey(const Key('backToMainMenu')));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
