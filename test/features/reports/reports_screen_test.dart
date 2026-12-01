import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/reports/data/reports_repository.dart';
import 'package:pirry_ledger_admin/features/reports/data/sales_repository.dart';
import 'package:pirry_ledger_admin/features/reports/presentation/reports_screen.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'report_fixtures.dart';

class ReportsStub extends Fake implements ReportsRepository {
  ReportsStub({this.emptyOffset, this.pendingProducts});

  final int? emptyOffset;
  final Future<void>? pendingProducts;
  final queries = <ReportQuery>[];

  @override
  Future<Map<String, dynamic>> fetch(ReportQuery query) async {
    queries.add(query);
    if (query.kind == ReportKind.products) await pendingProducts;
    final result = fixture(query.kind);
    if (query.kind == ReportKind.sales) {
      final period = switch (query.grouping) {
        'Month' => DateTime(query.from.year, query.from.month),
        'Week' => DateTime(
          query.from.year,
          query.from.month,
          query.from.day - query.from.weekday + 1,
        ),
        _ => query.from,
      };
      result['periods'][0]['period'] = reportDate(period);
      result['branches'][0]['rows'][0]['period'] = reportDate(period);
    }
    if (query.kind.hasPages) {
      result['page']['offset'] = query.offset;
      result['page']['limit'] = query.limit;
      if (query.offset == emptyOffset) result['page']['items'] = [];
    }
    return result;
  }
}

TextButton _paginationButton(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(TextButton, label));

void main() {
  testWidgets('Ventas presenta el total y las gráficas del reporte', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final products = Completer<void>();
    addTearDown(() {
      if (!products.isCompleted) products.complete();
    });
    final repository = ReportsStub(pendingProducts: products.future);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportsRepositoryProvider.overrideWithValue(repository),
          reportBranchesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: ReportsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Ventas semanales por sucursal'), findsOneWidget);
    expect(find.text('Ventas diarias acumuladas'), findsOneWidget);
    expect(find.text('Mes vs. mes anterior'), findsOneWidget);
    expect(find.byTooltip('Ver valores'), findsWidgets);
    products.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('sales-hero')), findsOneWidget);
    expect(find.text('RD\$ 190.00'), findsWidgets);
    expect(find.text('Ventas mensuales'), findsOneWidget);
    expect(find.text('Ventas semanales por sucursal'), findsOneWidget);
    expect(find.text('Ventas diarias acumuladas'), findsOneWidget);
    expect(find.text('Cobros por método y sucursal'), findsOneWidget);
    expect(find.text('Productos más vendidos'), findsOneWidget);
    final productsCard = find.ancestor(
      of: find.text('Productos más vendidos'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: productsCard, matching: find.text('RD\$ 190.00')),
      findsNWidgets(2),
    );
    final current = repository.queries.first;
    final productQuery = repository.queries.singleWhere(
      (query) => query.kind == ReportKind.products,
    );
    expect((productQuery.from, productQuery.to), (current.from, current.to));
    final chartValues = find.byTooltip('Ver valores').first;
    await tester.ensureVisible(chartValues);
    await tester.tap(chartValues);
    await tester.pumpAndSettle();
    expect(find.text('Valores de la gráfica'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText && widget.data == 'Centro · RD\$ 190.00',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('El selector consulta cada uno de los diez reportes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = ReportsStub();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportsRepositoryProvider.overrideWithValue(repository),
          reportBranchesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: ReportsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    for (final kind in ReportKind.values) {
      await tester.ensureVisible(find.byKey(const ValueKey('report-kind')));
      await tester.tap(find.byKey(const ValueKey('report-kind')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(kind.label).last);
      final queryIndex = repository.queries.length;
      await tester.tap(find.text(kind.label).last);
      await tester.pumpAndSettle();
      expect(repository.queries[queryIndex].kind, kind);
      expect(tester.takeException(), isNull);
    }
    expect(
      repository.queries.map((query) => query.kind).toSet(),
      ReportKind.values.toSet(),
    );
  });

  testWidgets(
    'Cambiar de reporte reinicia la página y las fechas desaparecen en jornadas abiertas',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 5000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = ReportsStub();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportsRepositoryProvider.overrideWithValue(repository),
            reportBranchesProvider.overrideWith((ref) async => []),
          ],
          child: const MaterialApp(home: ReportsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('report-kind')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deudas pendientes').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Siguiente'));
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(repository.queries.last.offset, 50);
      await tester.ensureVisible(find.byKey(const ValueKey('report-kind')));
      await tester.tap(find.byKey(const ValueKey('report-kind')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jornadas abiertas').last);
      await tester.pumpAndSettle();
      expect(repository.queries.last.offset, 0);
      expect(find.byIcon(Icons.date_range_outlined), findsNothing);
      expect(find.text('Siguiente'), findsNothing);
    },
  );

  testWidgets('La página vacía conserva la navegación anterior disponible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = ReportsStub(emptyOffset: 50);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportsRepositoryProvider.overrideWithValue(repository),
          reportBranchesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: ReportsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deudas pendientes').last);
    await tester.pumpAndSettle();
    expect(find.text('Página 1 · 51 registros'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNotNull);
    await tester.ensureVisible(find.text('Siguiente'));
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(repository.queries.last.offset, 50);
    expect(find.text('Sin registros en esta página.'), findsOneWidget);
    expect(find.text('Página 2 · 51 registros'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNotNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ventas filtra el mes anterior, el mes actual y el año', (
    tester,
  ) async {
    final repository = ReportsStub();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportsRepositoryProvider.overrideWithValue(repository),
          reportBranchesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: ReportsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final today = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    var queryIndex = repository.queries.length;
    await tester.tap(find.text('Mes anterior'));
    await tester.pumpAndSettle();
    expect(
      repository.queries[queryIndex].from,
      DateTime(today.year, today.month - 1),
    );
    expect(
      repository.queries[queryIndex].to,
      DateTime(today.year, today.month, 0),
    );
    queryIndex = repository.queries.length;
    await tester.tap(find.text('Este mes'));
    await tester.pumpAndSettle();
    expect(
      repository.queries[queryIndex].from,
      DateTime(today.year, today.month),
    );
    expect(
      repository.queries[queryIndex].to,
      DateTime(today.year, today.month, today.day),
    );
    await tester.ensureVisible(find.text('Este año'));
    queryIndex = repository.queries.length;
    await tester.tap(find.text('Este año'));
    await tester.pumpAndSettle();
    expect(repository.queries[queryIndex].from, DateTime(today.year));
    expect(
      repository.queries[queryIndex].to,
      DateTime(today.year, today.month, today.day),
    );
  });
}
