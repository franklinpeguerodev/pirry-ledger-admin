import 'package:flutter/material.dart';

/// Espera la recarga; cada pantalla conserva su propio estado de error.
Future<void> waitForRefresh<T>(Future<T> request) async {
  try {
    await request;
  } catch (_) {
    // El error se presenta en el listado, FutureBuilder o proveedor original.
  }
}

class RefreshableBody extends StatelessWidget {
  const RefreshableBody({
    required this.onRefresh,
    required this.child,
    super.key,
  });
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return RefreshIndicator(
      notificationPredicate: (notification) =>
          notification.metrics.axis == Axis.vertical,
      onRefresh: () async {
        try {
          await onRefresh();
        } catch (_) {
          // La pantalla conserva el mensaje de su operación de carga.
        }
      },
      child: ScrollConfiguration(
        behavior: behavior.copyWith(
          physics: AlwaysScrollableScrollPhysics(
            parent: behavior.getScrollPhysics(context),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Mantiene disponible el gesto también con listados vacíos, carga o error.
class RefreshPlaceholder extends StatelessWidget {
  const RefreshPlaceholder({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: AlwaysScrollableScrollPhysics(
        parent: ScrollConfiguration.of(context).getScrollPhysics(context),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0,
        ),
        child: child,
      ),
    ),
  );
}
