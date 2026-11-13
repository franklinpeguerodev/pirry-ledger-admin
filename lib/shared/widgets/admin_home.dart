import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers.dart';
import 'admin_shell.dart';
import 'admin_theme.dart';

final _invoiceCount = FutureProvider.autoDispose((ref) async {
  return (await ref.watch(invoicesRepositoryProvider).list()).length;
});
final _productCount = FutureProvider.autoDispose((ref) async {
  return (await ref.watch(productsRepositoryProvider).list()).length;
});
final _branchCount = FutureProvider.autoDispose((ref) async {
  return (await ref.watch(branchesRepositoryProvider).list()).length;
});

class AdminHome extends ConsumerWidget {
  const AdminHome({super.key});

  static const _branches = [
    (name: 'Sucursal Centro', amount: 'RD\$ 30,382.00', share: .42),
    (name: 'Sucursal Norte', amount: 'RD\$ 24,590.00', share: .34),
    (name: 'Sucursal Sur', amount: 'RD\$ 17,368.00', share: .24),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = [
      (label: 'Facturas', provider: _invoiceCount),
      (label: 'Productos', provider: _productCount),
      (label: 'Sucursales', provider: _branchCount),
    ];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final amountStyle = theme.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth >= 640 ? 28.0 : 16.0;
        final width = constraints.maxWidth - padding * 2;
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final metricColumns = width >= 318 * textScale ? 3 : 1;
        final shortcutColumns = width >= 330 * textScale ? 3 : 2;

        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Panel de administración',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              const _SalesCard(),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final metric in metrics)
                    SizedBox(
                      width: (width - 12 * (metricColumns - 1)) / metricColumns,
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                metric.label,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 4),
                              ref
                                  .watch(metric.provider)
                                  .when(
                                    data: (count) =>
                                        Text('$count', style: amountStyle),
                                    loading: () => const Text('Cargando…'),
                                    error: (error, stack) => TextButton(
                                      onPressed: () =>
                                          ref.invalidate(metric.provider),
                                      child: const Text('Reintentar'),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Accesos rápidos', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final item in AdminShell.destinations.skip(1))
                    SizedBox(
                      width:
                          (width - 12 * (shortcutColumns - 1)) /
                          shortcutColumns,
                      child: Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.go(item.path),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                AdminMenuIcon(
                                  icon: item.icon,
                                  detail: item.detail,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.label,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Reportes de ejemplo', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ventas por sucursal',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text('Total · RD\$ 72,340.00', style: amountStyle),
                      for (final branch in _branches) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(branch.name),
                            Text(branch.amount, style: amountStyle),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: branch.share,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(8),
                          color: colors.secondaryContainer,
                          backgroundColor: colors.surfaceContainerHigh,
                          semanticsLabel:
                              'Proporción de ventas de ${branch.name}',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

@Preview(name: 'Ventas hoy', size: Size(360, 160))
Widget salesCardPreview() => Theme(
  data: adminTheme(),
  child: const Material(child: _SalesCard()),
);

class _SalesCard extends StatelessWidget {
  const _SalesCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.primaryContainer, colors.secondaryContainer],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.onPrimary.withValues(alpha: .45),
                    foregroundColor: colors.onSecondaryContainer,
                    child: const Icon(Icons.bar_chart_rounded),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Ventas hoy',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'RD\$ 24,680.00',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: colors.onSecondaryContainer,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Dato de ejemplo',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
