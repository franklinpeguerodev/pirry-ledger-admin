import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/shared/widgets/confirmation_dialog.dart';

void main() {
  testWidgets('Cancelar devuelve false sin confirmar', (tester) async {
    bool? decision;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              decision = await showConfirmationDialog(
                context: context,
                title: 'Cerrar jornada',
                content: 'Se guardará el cierre.',
                cancelText: 'Cancelar',
                confirmText: 'Confirmar',
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Se guardará el cierre.'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(decision, false);
  });

  testWidgets('Confirmar devuelve true una sola vez', (tester) async {
    bool? decision;
    var decisions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              decisions++;
              decision = await showConfirmationDialog(
                context: context,
                title: 'Aprobar anulación',
                content: 'Se anulará la factura.',
                cancelText: 'Volver',
                confirmText: 'Aprobar y anular',
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar y anular'));
    await tester.pumpAndSettle();
    expect(decision, true);
    expect(decisions, 1);
  });

  for (final size in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('El diálogo admite texto grande y accesibilidad en $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showConfirmationDialog(
                  context: context,
                  title: 'Forzar restablecimiento',
                  content: 'Se solicitará restablecer la cuenta de María Fernanda Rodríguez.',
                  cancelText: 'Cancelar',
                  confirmText: 'Confirmar restablecimiento',
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Forzar restablecimiento'), findsOneWidget);
      expect(find.textContaining('María Fernanda Rodríguez'), findsOneWidget);
      expect(
        tester.getSize(find.widgetWithText(TextButton, 'Cancelar')).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      expect(
        tester
            .getSize(
              find.widgetWithText(FilledButton, 'Confirmar restablecimiento'),
            )
            .height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
