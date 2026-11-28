import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/reports/data/sales_repository.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_home.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

class ClienteSimulado extends Fake implements ApiClient {
  final requests = <Uri>[];
  double sold = 1200.5;
  bool failWeekly = false;

  @override
  Future<dynamic> get(String path) async {
    final uri = Uri.parse(path);
    requests.add(uri);
    if (uri.path == '/api/reports/business/sales') {
      if (failWeekly) throw ApiException('No se pudo consultar la semana.');
      return {
        'totals': {'sold': sold},
        'branches': [],
      };
    }
    if (uri.path == '/api/reports/business/open-sales') {
      return {'sold': 99, 'branches': []};
    }
    return [];
  }
}

Widget app(ClienteSimulado client, {DateTime Function()? clock}) =>
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(client),
        salesRepositoryProvider.overrideWithValue(
          SalesRepository(
            client,
            clock: clock ?? () => DateTime.utc(2026, 11, 27, 18),
          ),
        ),
      ],
      child: MaterialApp(
        theme: adminTheme(),
        home: const Scaffold(body: AdminHome()),
      ),
    );

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('Inicio muestra ventas semanales y abiertas en $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = ClienteSimulado();
      await tester.pumpWidget(app(client));
      await tester.pumpAndSettle();
      expect(find.text('Ventas de esta semana'), findsOneWidget);
      expect(find.text('RD\$ 1,200.50'), findsOneWidget);
      expect(find.text('Ventas en curso'), findsOneWidget);
      expect(find.text('RD\$ 99.00'), findsOneWidget);
      expect(find.textContaining('2026-11-23 — 2026-11-27'), findsOneWidget);
      expect(
        find.textContaining('Jornadas cerradas · todas las sucursales'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Refrescar Inicio recalcula el período al cambiar de semana', (
    tester,
  ) async {
    var instant = DateTime.utc(2026, 11, 30, 3, 59);
    final client = ClienteSimulado();
    await tester.pumpWidget(app(client, clock: () => instant));
    await tester.pumpAndSettle();
    expect(find.textContaining('2026-11-23 — 2026-11-29'), findsOneWidget);
    instant = DateTime.utc(2026, 11, 30, 4);
    client.sold = 0;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 450));
    await tester.pumpAndSettle();
    expect(find.textContaining('2026-11-30 — 2026-11-30'), findsOneWidget);
    expect(find.text('RD\$ 0.00'), findsOneWidget);
    final requests = client.requests.where(
      (uri) => uri.path == '/api/reports/business/sales',
    );
    expect(requests.length, 2);
    expect(requests.last.queryParameters['from'], '2026-11-30');
  });

  testWidgets(
    'Un fallo muestra el error y permite reintentar la venta semanal',
    (tester) async {
      final client = ClienteSimulado()..failWeekly = true;
      await tester.pumpWidget(app(client));
      await tester.pumpAndSettle();
      expect(find.text('No se pudo consultar la semana.'), findsOneWidget);
      expect(find.text('RD\$ 0.00'), findsNothing);
      expect(find.text('RD\$ 99.00'), findsOneWidget);
      client.failWeekly = false;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('RD\$ 1,200.50'), findsOneWidget);
      expect(find.text('No se pudo consultar la semana.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
