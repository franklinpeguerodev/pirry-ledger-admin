import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/shared/widgets/pagination_controls.dart';

TextButton _paginationButton(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(TextButton, label));

void main() {
  testWidgets('Muestra la página y permite avanzar cuando hay más resultados', (
    tester,
  ) async {
    var nextCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaginationControls(
            pageText: 'Página 1 · 51 registros',
            onNext: () => nextCalls++,
          ),
        ),
      ),
    );

    expect(find.text('Página 1 · 51 registros'), findsOneWidget);
    expect(_paginationButton(tester, 'Anterior').onPressed, isNull);
    expect(_paginationButton(tester, 'Siguiente').onPressed, isNotNull);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(nextCalls, 1);
  });

  testWidgets(
    'Se adapta a texto grande y desactiva avanzar en la última página',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var previousCalls = 0;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: PaginationControls(
                    pageText: 'Página 2 · 1,234 registros',
                    onPrevious: () => previousCalls++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Página 2 · 1,234 registros'), findsOneWidget);
      expect(_paginationButton(tester, 'Anterior').onPressed, isNotNull);
      expect(_paginationButton(tester, 'Siguiente').onPressed, isNull);
      expect(
        tester.getSize(find.widgetWithText(TextButton, 'Anterior')).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Anterior'));
      await tester.pump();
      expect(previousCalls, 1);
    },
  );
}
