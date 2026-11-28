import '../../../shared/widgets/refreshable_body.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'notification_format.dart';

import '../notification_providers.dart';
import 'email_queue_screen.dart';

Future<void> showNotificationsModal(
  BuildContext context,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black.withValues(alpha: .55),
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180),
  pageBuilder: (context, animation, secondaryAnimation) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: SizedBox(
          width: 440,
          height: math.min(440, constraints.maxHeight * .60),
          child: const NotificationsScreen(isModal: true),
        ),
      ),
    ),
  ),
  transitionBuilder: (context, animation, secondaryAnimation, child) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curve,
      child: ScaleTransition(
        scale: Tween<double>(begin: .96, end: 1).animate(curve),
        child: child,
      ),
    );
  },
);

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.isModal = false});

  final bool isModal;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        primary: !isModal,
        automaticallyImplyLeading: !isModal,
        title: const Text('Notificaciones'),
        actions: [
          if (isModal)
            IconButton(
              tooltip: 'Cerrar notificaciones',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Bandeja'),
            Tab(text: 'Correo'),
            Tab(text: 'Envíos'),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          NotificationInbox(),
          NotificationEmailPreference(),
          EmailQueueScreen(),
        ],
      ),
    ),
  );
}

class NotificationInbox extends ConsumerStatefulWidget {
  const NotificationInbox({super.key});
  @override
  ConsumerState<NotificationInbox> createState() => _NotificationInboxState();
}

class _NotificationInboxState extends ConsumerState<NotificationInbox> {
  bool _saving = false;
  bool _onlyUnread = false;

  Future<void> _markRead([String? id]) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final repository = ref.read(notificationsRepositoryProvider);
      if (id == null) {
        await repository.markAllRead();
      } else {
        await repository.markRead(id);
      }
      if (mounted) ref.invalidate(notificationInboxProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(notificationError(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refresh() async {
    if (_saving) return;
    await waitForRefresh(ref.refresh(notificationInboxProvider.future));
  }

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(notificationInboxProvider);
    return RefreshableBody(
      onRefresh: _refresh,
      child: inbox.when(
        skipLoadingOnRefresh: false,
        loading: () => const RefreshPlaceholder(
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Cargando notificaciones',
            ),
          ),
        ),
        error: (error, stack) => RefreshPlaceholder(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(notificationError(error)),
                  TextButton(
                    onPressed: () => ref.invalidate(notificationInboxProvider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (items) {
          final visible = items
              .where((item) => !_onlyUnread || !item.isRead)
              .toList();
          final unread = items.where((item) => !item.isRead).length;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  FilterChip(
                    label: Text('Sin leer ($unread)'),
                    selected: _onlyUnread,
                    onSelected: (value) => setState(() => _onlyUnread = value),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Actualizar bandeja',
                    onPressed: _saving
                        ? null
                        : () => ref.invalidate(notificationInboxProvider),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (unread > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saving ? null : () => _markRead(),
                    icon: const Icon(Icons.done_all),
                    label: const Text('Marcar todas como leídas'),
                  ),
                ),
              if (_saving)
                const LinearProgressIndicator(
                  semanticsLabel: 'Guardando lectura',
                ),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    _onlyUnread
                        ? 'No tienes notificaciones sin leer.'
                        : 'No tienes notificaciones.',
                  ),
                ),
              for (final item in visible)
                Card(
                  child: ExpansionTile(
                    key: ValueKey(item.id),
                    leading: Icon(
                      item.isRead
                          ? Icons.drafts_outlined
                          : Icons.mark_email_unread_outlined,
                    ),
                    title: Text(
                      item.subject,
                      style: TextStyle(
                        fontWeight: item.isRead
                            ? FontWeight.normal
                            : FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${item.isRead ? 'Leída' : 'Sin leer'} · ${notificationDate(item.createdAtUtc)}',
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SelectableText(item.body),
                      ),
                      const SizedBox(height: 12),
                      if (item.readAtUtc != null)
                        Text('Leída el ${notificationDate(item.readAtUtc!)}'),
                      if (!item.isRead)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _markRead(item.id),
                            icon: const Icon(Icons.done),
                            label: const Text('Marcar como leída'),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class NotificationEmailPreference extends ConsumerStatefulWidget {
  const NotificationEmailPreference({super.key});
  @override
  ConsumerState<NotificationEmailPreference> createState() =>
      _NotificationEmailPreferenceState();
}

class _NotificationEmailPreferenceState
    extends ConsumerState<NotificationEmailPreference> {
  bool _saving = false;
  Future<void> _save(bool enabled) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(notificationsRepositoryProvider)
          .setEmailPreference(enabled);
      if (mounted) {
        await waitForRefresh(
          ref.refresh(notificationEmailPreferenceProvider.future),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(notificationError(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refresh() async {
    if (_saving) return;
    await waitForRefresh(
      ref.refresh(notificationEmailPreferenceProvider.future),
    );
  }

  @override
  Widget build(BuildContext context) => RefreshableBody(
    onRefresh: _refresh,
    child: ref
        .watch(notificationEmailPreferenceProvider)
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const RefreshPlaceholder(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stack) => RefreshPlaceholder(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(notificationError(error)),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(notificationEmailPreferenceProvider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
          data: (enabled) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                title: const Text('Correo de notificaciones'),
                subtitle: const Text(
                  'Recibir avisos por correo. La bandeja interna sigue disponible al desactivarlo.',
                ),
                value: enabled,
                onChanged: _saving ? null : _save,
              ),
              if (_saving)
                const LinearProgressIndicator(
                  semanticsLabel: 'Guardando preferencia',
                ),
            ],
          ),
        ),
  );
}
