import 'features/audit/data/audit_repository.dart';
import 'features/debts/data/debts_repository.dart';
import 'features/business_days/data/business_days_repository.dart';
import 'features/reports/data/reports_repository.dart';
import 'features/reports/data/sales_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_admin/features/users/data/users_repository.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permissions_repository.dart';
import 'package:pirry_ledger_admin/features/products/data/products_repository.dart';
import 'package:pirry_ledger_admin/features/branches/data/branches_repository.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoices_repository.dart';

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepository(ref.read(apiClientProvider));
});

final branchesRepositoryProvider = Provider<BranchesRepository>((ref) {
  return BranchesRepository(ref.read(apiClientProvider));
});

final permissionsRepositoryProvider = Provider<PermissionsRepository>((ref) {
  return PermissionsRepository(ref.read(apiClientProvider));
});

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  return ProductsRepository(ref.read(apiClientProvider));
});

final invoicesRepositoryProvider = Provider<InvoicesRepository>((ref) {
  return InvoicesRepository(ref.read(apiClientProvider));
});
final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(apiClientProvider));
});

final openSalesProvider = FutureProvider.autoDispose((ref) {
  ref.watch(authControllerProvider.select((auth) => auth.isAdmin));
  return ref.watch(salesRepositoryProvider).openSales();
});

final currentWeekSalesProvider = FutureProvider.autoDispose((ref) {
  ref.watch(authControllerProvider.select((auth) => auth.isAdmin));
  return ref.watch(salesRepositoryProvider).currentWeekSales();
});

final reportBranchesProvider = FutureProvider.autoDispose((ref) {
  ref.watch(authControllerProvider.select((auth) => auth.isAdmin));
  return ref.watch(branchesRepositoryProvider).list();
});

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(apiClientProvider));
});

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  return AuditRepository(ref.watch(apiClientProvider));
});

final debtsRepositoryProvider = Provider<DebtsRepository>((ref) {
  return DebtsRepository(ref.watch(apiClientProvider));
});
final businessDaysRepositoryProvider = Provider<BusinessDaysRepository>((ref) {
  return BusinessDaysRepository(ref.watch(apiClientProvider));
});
