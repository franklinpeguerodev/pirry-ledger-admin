import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../core/theme/app_formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/hero_metric_card.dart';
import '../../core/widgets/section_header.dart';
import '../../features/notifications/notification_providers.dart';
import '../../features/reports/data/sales_repository.dart';
import '../../providers.dart';
import 'shell/admin_shell_header.dart';
import 'shell/admin_shell.dart';
import 'refreshable_body.dart';

final _invoiceCount = FutureProvider.autoDispose((ref) async {
  return (await ref.watch(invoicesRepositoryProvider).list()).length;
});
final _productCount = FutureProvider.autoDispose((ref) async {
  return (await ref.watch(productsRepositoryProvider).list()).length;
});

typedef _Metric = ({
  String title,
  String? amount,
  String? description,
  AsyncValue<Object> state,
  VoidCallback retry,
  String fallback,
});
typedef _Count = ({AsyncValue<int> value, VoidCallback retry});

class AdminHome extends ConsumerWidget {
  const AdminHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminShellPage(
    title: 'Inicio',
    body: RefreshableBody(
      onRefresh: () async {
        ref.invalidate(currentWeekSalesProvider);
        ref.invalidate(openSalesProvider);
        ref.invalidate(_invoiceCount);
        ref.invalidate(_productCount);
        ref.invalidate(notificationInboxProvider);
        await Future.wait<void>([
          waitForRefresh(ref.read(currentWeekSalesProvider.future)),
          waitForRefresh(ref.read(openSalesProvider.future)),
          waitForRefresh(ref.read(_invoiceCount.future)),
          waitForRefresh(ref.read(_productCount.future)),
          waitForRefresh(ref.read(notificationInboxProvider.future)),
        ]);
      },
      child: _Dashboard(
        open: ref.watch(openSalesProvider),
        week: ref.watch(currentWeekSalesProvider),
        invoices: ref.watch(_invoiceCount),
        products: (
          value: ref.watch(_productCount),
          retry: () => ref.invalidate(_productCount),
        ),
        refreshOpen: () => ref.invalidate(openSalesProvider),
        refreshWeek: () => ref.invalidate(currentWeekSalesProvider),
        refreshInvoices: () => ref.invalidate(_invoiceCount),
        navigate: (path) => context.go(path),
      ),
    ),
  );
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({
    required this.open,
    required this.week,
    required this.invoices,
    required this.products,
    required this.refreshOpen,
    required this.refreshWeek,
    required this.refreshInvoices,
    required this.navigate,
  });

  final AsyncValue<SalesOverview> open;
  final AsyncValue<WeeklySalesOverview> week;
  final AsyncValue<int> invoices;
  final _Count products;
  final VoidCallback refreshOpen;
  final VoidCallback refreshWeek;
  final VoidCallback refreshInvoices;
  final ValueChanged<String> navigate;

  @override
  Widget build(BuildContext context) {
    final openResult = open.valueOrNull;
    final weekResult = week.valueOrNull;
    final period = weekResult == null
        ? 'Lunes hasta hoy'
        : '${reportDate(weekResult.from)} — ${reportDate(weekResult.to)}';
    final _Metric current = (
      title: 'Ventas en curso',
      amount: openResult == null ? null : formatMoney(openResult.sold),
      description: 'Jornadas abiertas · todas las sucursales',
      state: open,
      retry: refreshOpen,
      fallback: 'No se pudieron cargar las ventas.',
    );
    final _Metric weekly = (
      title: 'Ventas de esta semana',
      amount: weekResult == null ? null : formatMoney(weekResult.sales.sold),
      description: '$period\nJornadas cerradas · todas las sucursales',
      state: week,
      retry: refreshWeek,
      fallback: 'No se pudieron cargar las ventas.',
    );
    final _Metric invoiceTotal = (
      title: 'Facturas',
      amount: invoices.valueOrNull?.toString(),
      description: null,
      state: invoices,
      retry: refreshInvoices,
      fallback: 'No se pudieron cargar las facturas.',
    );
    final _Metric productTotal = (
      title: 'Productos',
      amount: products.value.valueOrNull?.toString(),
      description: null,
      state: products.value,
      retry: products.retry,
      fallback: 'No se pudieron cargar los productos.',
    );

    return Theme(
      data: pirryDesignTheme,
      child: Material(
        color: AppColors.background,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screen,
              vertical: AppSpace.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final text = Theme.of(context).textTheme;
                final scale =
                    MediaQuery.textScalerOf(context).scale(AppType.bodySize) /
                    AppType.bodySize;
                final width = constraints.maxWidth;
                final shortcutWidth = AppSize.shortcutMinWidth * scale;
                final columns = width >= shortcutWidth * 3 + AppSpace.xs * 2
                    ? 3
                    : width >= shortcutWidth * 2 + AppSpace.xs
                    ? 2
                    : 1;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Panel de administración',
                        style: text.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    HeroMetricCard(
                      title: current.title,
                      amount: current.amount,
                      leading: const CircleAvatar(
                        radius: AppRadius.md,
                        backgroundColor: AppColors.brandPanelControl,
                        foregroundColor: AppColors.onSurface,
                        child: Icon(
                          Icons.bar_chart_rounded,
                          size: AppSize.icon,
                        ),
                      ),
                      trailing: _RefreshMetric(
                        metric: current,
                        tooltip: 'Actualizar ventas en curso',
                        onAccent: true,
                      ),
                      details: _MetricDetails(
                        metric: current,
                        loadingStyle: text.displayLarge,
                        onAccent: true,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    _SecondaryMetrics(
                      width: width,
                      scale: scale,
                      weekly: weekly,
                      invoices: invoiceTotal,
                      products: productTotal,
                    ),
                    const SizedBox(height: AppSpace.lg),
                    const SectionHeader(title: 'Accesos rápidos'),
                    const SizedBox(height: AppSpace.xs),
                    _DashboardGrid(
                      width: width,
                      columns: columns,
                      gap: AppSpace.xs,
                      children: [
                        for (final item in AdminShell.destinations.skip(1))
                          _ShortcutTile(
                            label: item.label,
                            icon: item.icon,
                            onTap: () => navigate(item.path),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardGrid extends StatelessWidget {
  const _DashboardGrid({
    required this.width,
    required this.columns,
    required this.gap,
    required this.children,
  });
  final double width;
  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final itemWidth = (width - gap * (columns - 1)) / columns;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final child in children) SizedBox(width: itemWidth, child: child),
      ],
    );
  }
}

class _SecondaryMetrics extends StatelessWidget {
  const _SecondaryMetrics({
    required this.width,
    required this.scale,
    required this.weekly,
    required this.invoices,
    required this.products,
  });

  final double width;
  final double scale;
  final _Metric weekly;
  final _Metric invoices;
  final _Metric products;

  @override
  Widget build(BuildContext context) {
    const gap = AppSpace.sm;
    final weeklyCard = _SecondaryMetric(
      metric: weekly,
      refreshTooltip: 'Actualizar ventas de esta semana',
    );
    final invoiceCard = _CountCard(
      metric: invoices,
      icon: Icons.description_outlined,
    );
    final productCard = _CountCard(
      metric: products,
      icon: Icons.lunch_dining_outlined,
    );
    final requiredWidth =
        (AppSize.weeklyMetricMinWidth + AppSize.invoiceMetricMinWidth) * scale +
        gap;
    if (width < requiredWidth) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          weeklyCard,
          const SizedBox(height: gap),
          invoiceCard,
          const SizedBox(height: gap),
          productCard,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: weeklyCard),
          const SizedBox(width: gap),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: invoiceCard),
                const SizedBox(height: gap),
                Expanded(child: productCard),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.metric, required this.icon});
  final _Metric metric;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.xs),
      child: Row(
        children: [
          _MetricIcon(icon: icon),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (metric.amount != null)
                  Text(metric.amount!, style: text.titleLarge),
                Text(metric.title, style: text.bodyMedium),
                _MetricDetails(metric: metric, loadingStyle: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricIcon extends StatelessWidget {
  const _MetricIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: AppRadius.md,
    backgroundColor: AppColors.surfaceHighest,
    foregroundColor: AppColors.primary,
    child: Icon(icon, size: AppSize.icon),
  );
}

class _SecondaryMetric extends StatelessWidget {
  const _SecondaryMetric({required this.metric, this.refreshTooltip});
  final _Metric metric;
  final String? refreshTooltip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(metric.title, style: text.titleMedium)),
              if (refreshTooltip != null)
                _RefreshMetric(metric: metric, tooltip: refreshTooltip!),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          if (metric.amount != null)
            Text(metric.amount!, style: text.titleLarge),
          const SizedBox(height: AppSpace.xxs),
          _MetricDetails(metric: metric, loadingStyle: text.titleLarge),
        ],
      ),
    );
  }
}

class _RefreshMetric extends StatelessWidget {
  const _RefreshMetric({
    required this.metric,
    required this.tooltip,
    this.onAccent = false,
  });
  final _Metric metric;
  final String tooltip;
  final bool onAccent;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    style: IconButton.styleFrom(
      backgroundColor: onAccent
          ? AppColors.brandPanelControl
          : AppColors.surfaceHighest,
      foregroundColor: onAccent
          ? AppColors.onSurface
          : AppColors.onSurfaceVariant,
    ),
    constraints: const BoxConstraints(
      minWidth: AppSize.touchTarget,
      minHeight: AppSize.touchTarget,
    ),
    onPressed: metric.state.isLoading ? null : metric.retry,
    icon: const Icon(Icons.refresh_rounded, size: AppSize.icon),
  );
}

class _MetricDetails extends StatelessWidget {
  const _MetricDetails({
    required this.metric,
    required this.loadingStyle,
    this.onAccent = false,
  });
  final _Metric metric;
  final TextStyle? loadingStyle;
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final state = metric.state;
    final error = state.error;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (metric.description != null)
          Text(
            metric.description!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: onAccent
                  ? AppColors.onSurface
                  : AppColors.onSurfaceVariant,
            ),
          ),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: reducedMotion
                ? AppMotion.disabled
                : AppMotion.stateChange,
            switchInCurve: AppMotion.easing,
            switchOutCurve: AppMotion.easing,
            child: switch ((
              state.isLoading,
              metric.amount != null,
              error != null,
            )) {
              (true, false, _) => Semantics(
                key: const ValueKey('loading'),
                label: 'Cargando…',
                child: ExcludeSemantics(
                  child: Skeletonizer.zone(
                    effect: reducedMotion
                        ? const SolidColorEffect(
                            color: AppColors.surfaceHighest,
                          )
                        : const ShimmerEffect(
                            baseColor: AppColors.surfaceHigh,
                            highlightColor: AppColors.surfaceHighest,
                          ),
                    child: Bone.text(words: 2, style: loadingStyle),
                  ),
                ),
              ),
              (true, true, _) => const Text(
                'Actualizando…',
                key: ValueKey('refresh'),
              ),
              (false, _, true) => Column(
                key: const ValueKey('error'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(error is ApiException ? error.message : metric.fallback),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.fromHeight(AppSize.touchTarget),
                    ),
                    onPressed: metric.retry,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
              _ => const SizedBox.shrink(key: ValueKey('ready')),
            },
          ),
        ),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpace.sm,
          horizontal: AppSpace.xxs,
        ),
        child: Column(
          children: [
            Ink(
              width: AppSize.shortcutIconBackground,
              height: AppSize.shortcutIconBackground,
              decoration: const BoxDecoration(
                color: AppColors.surfaceHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: AppSize.icon),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

@Preview(name: 'Inicio · teléfono', size: Size(360, 800))
@Preview(name: 'Inicio · tablet vertical', size: Size(800, 1280))
@Preview(name: 'Inicio · tablet horizontal', size: Size(1280, 800))
@Preview(
  name: 'Inicio · texto al 200 %',
  size: Size(360, 800),
  textScaleFactor: 2,
)
Widget dashboardPreview() => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    body: _Dashboard(
      open: const AsyncData(SalesOverview(sold: 12500, branches: [])),
      week: AsyncData(
        WeeklySalesOverview(
          from: DateTime.utc(2026, 11, 23),
          to: DateTime.utc(2026, 11, 27),
          sales: const SalesOverview(sold: 98000, branches: []),
        ),
      ),
      invoices: const AsyncData(36),
      products: (value: const AsyncData(48), retry: () {}),
      refreshOpen: () {},
      refreshWeek: () {},
      refreshInvoices: () {},
      navigate: (_) {},
    ),
  ),
);
