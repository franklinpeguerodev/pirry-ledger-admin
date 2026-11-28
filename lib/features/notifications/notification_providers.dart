import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import 'data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});

final notificationInboxProvider =
    FutureProvider.autoDispose<List<InboxNotification>>((ref) {
      final identity = ref.watch(
        authControllerProvider.select((auth) => (auth.email, auth.role)),
      );
      if (identity.$2 != 'Administrator') return [];
      return ref.watch(notificationsRepositoryProvider).inbox();
    });

final notificationEmailPreferenceProvider = FutureProvider.autoDispose<bool>((
  ref,
) {
  ref.watch(authControllerProvider.select((auth) => (auth.email, auth.role)));
  return ref.watch(notificationsRepositoryProvider).emailPreference();
});
