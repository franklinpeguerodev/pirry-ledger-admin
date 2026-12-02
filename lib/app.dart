import 'features/audit/presentation/audit_screen.dart';
import 'features/debts/presentation/debts_screen.dart';
import 'features/debts/presentation/debt_detail_screen.dart';
import 'features/business_days/presentation/business_days_screen.dart';
import 'features/notifications/presentation/notifications_screen.dart';
import 'features/products/presentation/product_categories_screen.dart';
import 'features/reports/presentation/reports_screen.dart';
import 'providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_admin/features/auth/presentation/login_screen.dart';
import 'package:pirry_ledger_admin/features/users/presentation/users_screen.dart';
import 'package:pirry_ledger_admin/features/products/presentation/products_screen.dart';
import 'package:pirry_ledger_admin/features/branches/presentation/branches_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoices_screen.dart';
import 'package:pirry_ledger_admin/features/invoices/presentation/invoice_detail_screen.dart';
import 'package:pirry_ledger_admin/features/permissions/presentation/permissions_screen.dart';
import 'package:pirry_ledger_admin/features/auth/presentation/change_password_screen.dart';
import 'package:pirry_ledger_admin/shared/widgets/blocked_screen.dart';

import 'shared/widgets/admin_home.dart';
import 'shared/widgets/shell/admin_shell.dart';
import 'shared/widgets/admin_theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // La sesión puede estar restaurada antes de crear el router.
  final refresh = ValueNotifier<bool>(
    ref.read(authControllerProvider).isAdmin,
  );
  ref.listen(authControllerProvider.select((auth) => auth.isAdmin), (
    _,
    isAdmin,
  ) {
    refresh.value = isAdmin;
  });

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loggedIn = ref.read(authControllerProvider).isAdmin;
      final loggingIn = state.matchedLocation == '/login';
      if (!loggedIn && !loggingIn) return '/login';
      if (loggedIn && loggingIn) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) =>
                adminPage(state, const AdminHome()),
          ),
          GoRoute(
            path: '/users',
            pageBuilder: (context, state) =>
                adminPage(state, const UsersScreen()),
          ),
          GoRoute(
            path: '/products',
            pageBuilder: (context, state) =>
                adminPage(state, const ProductsScreen()),
            routes: [
              GoRoute(
                path: 'categories',
                pageBuilder: (context, state) => adminPage<String>(
                  state,
                  ProductCategoriesScreen(
                    repository: ref.read(productsRepositoryProvider),
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/branches',
            pageBuilder: (context, state) =>
                adminPage(state, const BranchesScreen()),
          ),
          GoRoute(
            path: '/invoices',
            pageBuilder: (context, state) => adminPage(
              state,
              InvoicesScreen(
                businessDayId: state.uri.queryParameters['businessDayId'],
                branchId: state.uri.queryParameters['branchId'],
              ),
            ),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (context, state) => adminPage(
                  state,
                  InvoiceDetailScreen(id: state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/debts',
            pageBuilder: (context, state) =>
                adminPage(state, const DebtsScreen()),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (context, state) => adminPage(
                  state,
                  DebtDetailScreen(id: state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/business-days',
            pageBuilder: (context, state) =>
                adminPage(state, const BusinessDaysScreen()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) =>
                adminPage(state, const ReportsScreen()),
          ),
          GoRoute(
            path: '/audit',
            pageBuilder: (context, state) => adminPage(state, const AuditScreen()),
          ),
          GoRoute(
            path: '/permissions',
            pageBuilder: (context, state) => adminPage(
              state,
              PermissionsScreen(
                invoiceId: state.uri.queryParameters['invoiceId'],
              ),
            ),
          ),
          GoRoute(
            path: '/change-password',
            pageBuilder: (context, state) =>
                adminPage(state, const ChangePasswordScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/blocked',
        builder: (context, state) => const BlockedScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class PirryLedgerAdminApp extends ConsumerStatefulWidget {
  const PirryLedgerAdminApp({super.key});

  @override
  ConsumerState<PirryLedgerAdminApp> createState() =>
      _PirryLedgerAdminAppState();
}

class _PirryLedgerAdminAppState extends ConsumerState<PirryLedgerAdminApp> {
  bool _restoring = true;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    Future.microtask(_restore);
  }

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _restoreError = null;
    });
    await ref.read(authControllerProvider.notifier).init();
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _restoreError = ref.read(authControllerProvider).error;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring || _restoreError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: adminTheme(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: _restoring
                  ? const CircularProgressIndicator(
                      semanticsLabel: 'Restaurando sesión',
                    )
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AdminBrand(),
                          const SizedBox(height: 24),
                          Text(_restoreError!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _restore,
                            child: const Text('Reintentar'),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _restoreError = null),
                            child: const Text('Ir al inicio de sesión'),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      );
    }
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Pirry Ledger Admin',
      theme: adminTheme(),
      routerConfig: router,
    );
  }
}
