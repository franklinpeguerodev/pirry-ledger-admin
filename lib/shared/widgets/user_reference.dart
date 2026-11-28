import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import '../../providers.dart';

final userDisplayNamesProvider =
    FutureProvider.autoDispose<Map<String, String>>((ref) async {
      ref.watch(authControllerProvider.select((auth) => auth.isAdmin));
      final users = await ref.watch(usersRepositoryProvider).list();
      return {
        for (final user in users)
          if (user.name.trim().isNotEmpty) user.id: user.name,
      };
    });

class UserReference extends ConsumerWidget {
  const UserReference({required this.label, required this.userId, super.key});
  final String label;
  final String userId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(userDisplayNamesProvider).asData?.value[userId];
    return SelectableText('$label: ${name ?? userId}');
  }
}
