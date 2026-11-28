import 'package:pirry_ledger_core/core/http/api_client.dart';

class BranchSales {
  const BranchSales({required this.name, required this.sold});
  final String name;
  final double sold;
}

class SalesOverview {
  const SalesOverview({required this.sold, required this.branches});
  final double sold;
  final List<BranchSales> branches;

  factory SalesOverview.open(Map<String, dynamic> json) => SalesOverview(
    sold: (json['sold'] as num).toDouble(),
    branches: [
      for (final branch in json['branches'] as List<dynamic>)
        BranchSales(
          name: branch['branchName'] as String,
          sold: (branch['totals'] as num).toDouble(),
        ),
    ],
  );

  factory SalesOverview.closed(Map<String, dynamic> json) => SalesOverview(
    sold: (json['totals']['sold'] as num).toDouble(),
    branches: [
      for (final branch in json['branches'] as List<dynamic>)
        BranchSales(
          name: branch['branchName'] as String,
          sold: (branch['totals']['sold'] as num).toDouble(),
        ),
    ],
  );
}

String reportDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class WeeklySalesOverview {
  const WeeklySalesOverview({
    required this.from,
    required this.to,
    required this.sales,
  });

  final DateTime from;
  final DateTime to;
  final SalesOverview sales;
}

class SalesRepository {
  SalesRepository(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final ApiClient _client;
  final DateTime Function() _clock;

  Future<WeeklySalesOverview> currentWeekSales() async {
    // La fecha del negocio usa horario dominicano (UTC-4).
    final local = _clock().toUtc().subtract(const Duration(hours: 4));
    final today = DateTime.utc(local.year, local.month, local.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final sales = await closedSales(monday, today, grouping: 'Week');
    return WeeklySalesOverview(from: monday, to: today, sales: sales);
  }

  Future<SalesOverview> openSales() async {
    final data = await _client.get('/api/reports/business/open-sales');
    return SalesOverview.open(data as Map<String, dynamic>);
  }

  Future<SalesOverview> closedSales(
    DateTime from,
    DateTime to, {
    String? branchId,
    String grouping = 'Day',
  }) async {
    final path = Uri(
      path: '/api/reports/business/sales',
      queryParameters: {
        'from': reportDate(from),
        'to': reportDate(to),
        'grouping': grouping,
        if (branchId != null) 'branchIds': branchId,
      },
    );
    final data = await _client.get(path.toString());
    return SalesOverview.closed(data as Map<String, dynamic>);
  }
}
