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

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final loggedIn = auth.isAuthenticated;
      final loggingIn = state.matchedLocation == '/login';
      if (!loggedIn && !loggingIn) return '/login';
      if (loggedIn && loggingIn) return '/users';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/users',
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) => const ProductsScreen(),
      ),
      GoRoute(
        path: '/branches',
        builder: (context, state) => const BranchesScreen(),
      ),
      GoRoute(
        path: '/invoices',
        builder: (context, state) => const InvoicesScreen(),
      ),
      GoRoute(
        path: '/invoices/:id',
        builder: (context, state) => InvoiceDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/permissions',
        builder: (context, state) => const PermissionsScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/blocked',
        builder: (context, state) => const BlockedScreen(),
      ),
    ],
  );
});

class PirryLedgerAdminApp extends ConsumerWidget {
  const PirryLedgerAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Pirry Ledger Admin',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}