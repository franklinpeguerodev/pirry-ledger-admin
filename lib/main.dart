import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_admin/app.dart';
import 'package:pirry_ledger_core/config/env.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Env.validate();
  final container = ProviderContainer();
  container.read(authControllerProvider.notifier).init();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const PirryLedgerAdminApp(),
    ),
  );
}