import 'report_result.dart';
import 'reports_repository.dart';

class SalesDashboard {
  const SalesDashboard({
    required this.monthly,
    required this.weekly,
    required this.daily,
    required this.previous,
    required this.products,
    required this.previousEnd,
  });

  final Future<ReportResult?>? monthly;
  final Future<ReportResult?> weekly;
  final Future<ReportResult?>? daily;
  final Future<ReportResult?>? previous;
  final Future<ReportResult?> products;
  final DateTime? previousEnd;

  Future<void> get done async {
    await Future.wait([
      if (monthly case final request?) request,
      weekly,
      if (daily case final request?) request,
      if (previous case final request?) request,
      products,
    ]);
  }

  static bool isMonth(ReportQuery query, DateTime today) {
    final endOfMonth = DateTime(query.from.year, query.from.month + 1, 0);
    return query.from.day == 1 &&
        query.from.month == query.to.month &&
        query.from.year == query.to.year &&
        (query.to == endOfMonth || query.to == today);
  }

  static SalesDashboard load({
    required ReportQuery query,
    required DateTime today,
    required ReportsRepository repository,
    required Future<ReportResult> current,
  }) {
    Future<ReportResult?> fetch({
      ReportKind kind = ReportKind.sales,
      String grouping = 'Day',
      DateTime? from,
      DateTime? to,
    }) async {
      try {
        if (kind == query.kind &&
            grouping == query.grouping &&
            from == null &&
            to == null) {
          return await current;
        }
        final payload = await repository.fetch(
          ReportQuery(
            kind: kind,
            from: from ?? query.from,
            to: to ?? query.to,
            branchIds: query.branchIds,
            productNames: query.productNames,
            grouping: grouping,
          ),
        );
        return ReportResult.fromJson(kind, payload);
      } catch (_) {
        // Un fallo de una consulta complementaria conserva el reporte principal.
        return null;
      }
    }

    final monthlyRange = isMonth(query, today);
    final previousLastDay = DateTime(query.from.year, query.from.month, 0);
    final currentLastDay = DateTime(query.from.year, query.from.month + 1, 0);
    final previousEnd = monthlyRange
        ? query.to == currentLastDay || query.to.day >= previousLastDay.day
              ? previousLastDay
              : DateTime(
                  previousLastDay.year,
                  previousLastDay.month,
                  query.to.day,
                )
        : null;
    return SalesDashboard(
      monthly: monthlyRange
          ? fetch(
              grouping: 'Month',
              from: DateTime(query.from.year, query.from.month - 5),
            )
          : null,
      weekly: fetch(grouping: 'Week'),
      daily: showsDaily(query) ? fetch() : null,
      previous: previousEnd == null
          ? null
          : fetch(
              from: DateTime(previousEnd.year, previousEnd.month),
              to: previousEnd,
            ),
      products: fetch(kind: ReportKind.products),
      previousEnd: previousEnd,
    );
  }

  static bool showsDaily(ReportQuery query) =>
      query.to.difference(query.from).inDays < 62;
}
