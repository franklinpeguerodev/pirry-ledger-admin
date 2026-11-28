import 'refreshable_body.dart';
import '../../features/notifications/notification_providers.dart';
import 'sales_card.dart';
import 'weekly_sales_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers.dart';
import 'admin_shell.dart';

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = [
      (label: 'Facturas', provider: _invoiceCount),
      (label: 'Productos', provider: _productCount),
      (label: 'Sucursales', provider: _branchCount),
    ];
    final theme = Theme.of(context);
    final amountStyle = theme.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return RefreshableBody(
      onRefresh: () async {
        ref.invalidate(currentWeekSalesProvider);
        ref.invalidate(openSalesProvider);
        ref.invalidate(_invoiceCount);
        ref.invalidate(_productCount);
        ref.invalidate(_branchCount);
        ref.invalidate(notificationInboxProvider);
        await Future.wait<void>([
          waitForRefresh(ref.read(currentWeekSalesProvider.future)),
          waitForRefresh(ref.read(openSalesProvider.future)),
          waitForRefresh(ref.read(_invoiceCount.future)),
          waitForRefresh(ref.read(_productCount.future)),
          waitForRefresh(ref.read(_branchCount.future)),
          waitForRefresh(ref.read(notificationInboxProvider.future)),
        ]);
      },
      child: LayoutBuilder(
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
                SalesCard(
                  title: 'Ventas en curso',
                  subtitle: 'Jornadas abiertas · todas las sucursales',
                  sales: ref.watch(openSalesProvider),
                  onRefresh: () => ref.invalidate(openSalesProvider),
                ),
                const SizedBox(height: 12),
                WeeklySalesCard(
                  report: ref.watch(currentWeekSalesProvider),
                  onRefresh: () => ref.invalidate(currentWeekSalesProvider),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final metric in metrics)
                      SizedBox(
                        width:
                            (width - 12 * (metricColumns - 1)) / metricColumns,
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
              ],
            ),
          );
        },
      ),
    );
  }
}
