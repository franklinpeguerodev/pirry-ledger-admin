import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/shared/widgets/modal_transition.dart';

void main() {
  testWidgets('La transición usa opacidad y escala con movimiento normal', (
    tester,
  ) async {
    Widget? transition;
    Duration? duration;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            transition = adminModalTransition(
              context,
              const AlwaysStoppedAnimation<double>(0.5),
              const AlwaysStoppedAnimation<double>(0),
              const Text('Contenido modal'),
            );
            duration = adminModalTransitionDuration(context);
            return transition!;
          },
        ),
      ),
    );

    expect(transition, isA<FadeTransition>());
    expect((transition! as FadeTransition).child, isA<ScaleTransition>());
    expect(duration, const Duration(milliseconds: 180));
    expect(find.text('Contenido modal'), findsOneWidget);
  });

  testWidgets('El movimiento reducido muestra el contenido sin transición', (
    tester,
  ) async {
    const child = Text('Contenido modal');
    Widget? transition;
    Duration? duration;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              transition = adminModalTransition(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0),
                child,
              );
              duration = adminModalTransitionDuration(context);
              return transition!;
            },
          ),
        ),
      ),
    );

    expect(identical(transition, child), isTrue);
    expect(find.text('Contenido modal'), findsOneWidget);
    expect(duration, Duration.zero);
  });
}
