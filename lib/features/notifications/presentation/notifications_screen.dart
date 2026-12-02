import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../shared/widgets/modal_transition.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../notification_providers.dart';
import 'email_queue_screen.dart';
import 'notification_format.dart';

Future<void> showNotificationsModal(BuildContext context) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.background.withValues(alpha: .72),
      transitionDuration: adminModalTransitionDuration(context),
      pageBuilder: (context, animation, secondaryAnimation) => Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Dialog(
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.lg,
                ),
                backgroundColor: AppColors.surface,
                surfaceTintColor: AppColors.clear,
                clipBehavior: Clip.antiAlias,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.sheet),
                  ),
                ),
                child: SizedBox(
                  width: math.min(520, constraints.maxWidth - 2 * AppSpace.md),
                  height: math.min(
                    828,
                    math.max(0, constraints.maxHeight - 3 * AppSpace.xl),
                  ),
                  child: const NotificationsScreen(isModal: true),
                ),
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: adminModalTransition,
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
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: AppSpace.screen,
        title: const Text('Notificaciones'),
        titleTextStyle: AppType.screenTitle.copyWith(
          color: AppColors.onSurface,
        ),
        actions: [
          if (isModal)
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.sm),
              child: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceHighest,
                  foregroundColor: AppColors.onSurface,
                  minimumSize: const Size.square(AppSize.touchTarget),
                  shape: const CircleBorder(),
                ),
                tooltip: 'Cerrar notificaciones',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppSpace.xl * 2),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.xs,
              AppSpace.screen,
              AppSpace.md,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
              ),
              child: Padding(
                padding: EdgeInsets.all(AppSpace.xxs),
                child: TabBar(
                  dividerColor: AppColors.clear,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.pill),
                    ),
                  ),
                  labelColor: AppColors.onSurface,
                  unselectedLabelColor: AppColors.onSurfaceVariant,
                  labelStyle: AppType.section,
                  unselectedLabelStyle: AppType.section,
                  tabs: [
                    Tab(text: 'Bandeja'),
                    Tab(text: 'Correo'),
                    Tab(text: 'Envíos'),
                  ],
                ),
              ),
            ),
          ),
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
        loading: () =>
            const RefreshPlaceholder(child: _InboxLoadingPlaceholder()),
        error: (error, stack) => RefreshPlaceholder(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.screen),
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
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.md,
              AppSpace.screen,
              AppSpace.screen,
            ),
            children: [
              Row(
                children: [
                  AppFilterChip(
                    label: 'Sin leer ($unread)',
                    selected: _onlyUnread,
                    onSelected: (value) => setState(() => _onlyUnread = value),
                  ),
                  const Spacer(),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceHighest,
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.square(AppSize.touchTarget),
                      shape: const CircleBorder(),
                    ),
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
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(AppSize.touchTarget),
                    ),
                    onPressed: _saving ? null : () => _markRead(),
                    icon: const Icon(Icons.done_all),
                    label: const Text('Marcar todas como leídas'),
                  ),
                ),
              if (_saving)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpace.sm),
                  child: LinearProgressIndicator(
                    semanticsLabel: 'Guardando lectura',
                  ),
                ),
              if (visible.isEmpty)
                Card(
                  color: AppColors.surfaceHigh,
                  surfaceTintColor: AppColors.clear,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.sheet),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.screen),
                    child: Text(
                      _onlyUnread
                          ? 'No tienes notificaciones sin leer.'
                          : 'No tienes notificaciones.',
                      style: AppType.body.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              for (final item in visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.md),
                  child: Card(
                    color: AppColors.surfaceHigh,
                    surfaceTintColor: AppColors.clear,
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.sheet),
                      ),
                    ),
                    child: ExpansionTile(
                      key: ValueKey(item.id),
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.sm,
                      ),
                      leading: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: AppSize.shortcutIconBackground,
                          child: Icon(
                            item.isRead
                                ? Icons.mark_email_read_outlined
                                : Icons.mark_email_unread_outlined,
                            color: AppColors.primary,
                            size: AppSize.icon,
                          ),
                        ),
                      ),
                      title: Text(
                        item.subject,
                        style: AppType.filter.copyWith(
                          fontWeight: item.isRead
                              ? FontWeight.w600
                              : FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${item.isRead ? 'Leída' : 'Sin leer'} · ${notificationDate(item.createdAtUtc)}',
                        style: AppType.body.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      collapsedIconColor: AppColors.onSurfaceVariant,
                      iconColor: AppColors.onSurfaceVariant,
                      childrenPadding: const EdgeInsets.fromLTRB(
                        AppSpace.sm,
                        0,
                        AppSpace.sm,
                        AppSpace.sm,
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SelectableText(item.body, style: AppType.body),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        if (item.readAtUtc != null)
                          Text(
                            'Leída el ${notificationDate(item.readAtUtc!)}',
                            style: AppType.caption,
                          ),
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
            child: _EmailPreferenceLoadingPlaceholder(),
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
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpace.screen),
            children: [
              Card(
                color: AppColors.surfaceHigh,
                surfaceTintColor: AppColors.clear,
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.sheet),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: AppSize.shortcutIconBackground,
                          child: Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.primary,
                            size: AppSize.icon,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpace.xxs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Correo de notificaciones',
                                style: AppType.section,
                              ),
                              const SizedBox(height: AppSpace.xs),
                              Text(
                                'Recibir avisos por correo. La bandeja interna sigue disponible al desactivarlo.',
                                style: AppType.body.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Switch(
                        value: enabled,
                        onChanged: _saving ? null : _save,
                        activeTrackColor: AppColors.primary,
                        activeThumbColor: AppColors.primaryContainer,
                        inactiveTrackColor: AppColors.surfaceHighest,
                        inactiveThumbColor: AppColors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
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

class _InboxLoadingPlaceholder extends StatelessWidget {
  const _InboxLoadingPlaceholder();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.md,
        AppSpace.screen,
        AppSpace.screen,
      ),
      child: Column(
        children: [
          for (var index = 0; index < 3; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: Container(
                height: AppSize.touchTarget + 2 * AppSpace.xl,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppRadius.sheet),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _EmailPreferenceLoadingPlaceholder extends StatelessWidget {
  const _EmailPreferenceLoadingPlaceholder();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.screen),
      child: Container(
        height: AppSpace.xl * 5,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
    ),
  );
}
