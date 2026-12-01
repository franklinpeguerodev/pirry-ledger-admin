import 'package:flutter/material.dart';

Duration adminModalTransitionDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 180);

Widget adminModalTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
  return FadeTransition(
    opacity: curve,
    child: ScaleTransition(
      scale: Tween<double>(begin: .96, end: 1).animate(curve),
      child: child,
    ),
  );
}
