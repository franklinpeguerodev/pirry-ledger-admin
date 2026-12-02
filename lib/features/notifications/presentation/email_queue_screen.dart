import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../data/notifications_repository.dart';
import '../notification_providers.dart';
import 'notification_format.dart';

class EmailQueueScreen extends ConsumerStatefulWidget {
  const EmailQueueScreen({super.key});
  @override
  ConsumerState<EmailQueueScreen> createState() => _EmailQueueScreenState();
}

class _EmailQueueScreenState extends ConsumerState<EmailQueueScreen> {
  EmailQueueStatus? _status;
  DateTimeRange? _dates;
  int _offset = 0;
  int _limit = 50;
  late Future<EmailQueuePage> _page;

  @override
  void initState() {
    super.initState();
    _page = _fetch();
  }

  Future<EmailQueuePage> _fetch() {
    final dates = _dates;
    return ref
        .read(notificationsRepositoryProvider)
        .emailQueue(
          EmailQueueQuery(
            status: _status,
            offset: _offset,
            limit: _limit,
            fromUtc: dates == null
                ? null
                : DateTime.utc(
                    dates.start.year,
                    dates.start.month,
                    dates.start.day,
                    4,
                  ),
            toUtc: dates == null
                ? null
                : DateTime.utc(
                    dates.end.year,
                    dates.end.month,
                    dates.end.day + 1,
                    4,
                  ).subtract(const Duration(microseconds: 1)),
          ),
        );
  }

  void _apply(VoidCallback update) => setState(() {
    update();
    _offset = 0;
    _page = _fetch();
  });

  Future<void> _pickDates() async {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    final dates = await showDateRangePicker(
      context: context,
      initialDateRange: _dates,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Fecha de creación del correo',
      saveText: 'Aplicar',
      cancelText: 'Cancelar',
      confirmText: 'Aplicar',
      fieldStartLabelText: 'Desde',
      fieldEndLabelText: 'Hasta',
    );
    if (!mounted || dates == null) return;
    _apply(() => _dates = dates);
  }

  Future<void> _refresh() async {
    setState(() {
      _page = _fetch();
    });
    await waitForRefresh(_page);
  }

  @override
  Widget build(BuildContext context) => RefreshableBody(
    onRefresh: _refresh,
    child: FutureBuilder<EmailQueuePage>(
      future: _page,
      builder: (context, snapshot) => CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _filters()),
          SliverToBoxAdapter(child: _pageSummary(snapshot)),
          if (snapshot.connectionState != ConnectionState.done)
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => const _QueueLoadingCard(),
                childCount: 3,
              ),
            )
          else if (snapshot.hasError)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.xs,
                  AppSpace.screen,
                  AppSpace.md,
                ),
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
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notificationError(snapshot.error!),
                          style: AppType.body,
                        ),
                        const SizedBox(height: AppSpace.sm),
                        TextButton(
                          onPressed: () => setState(() {
                            _page = _fetch();
                          }),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else ...[
            if (snapshot.requireData.items.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    AppSpace.xs,
                    AppSpace.screen,
                    AppSpace.md,
                  ),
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
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.sm),
                      child: Text(
                        'Sin correos para estos filtros.',
                        style: AppType.body.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screen,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _QueueEmailCard(
                      email: snapshot.requireData.items[index],
                    ),
                    childCount: snapshot.requireData.items.length,
                  ),
                ),
              ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _paginationControls(snapshot.requireData.total),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _filters() => LayoutBuilder(
    builder: (context, constraints) {
      final statusFilter = _statusFilter();
      final dateFilter = _dateFilter();
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.md,
          AppSpace.screen,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxWidth < AppSize.screenContentMaxWidth / 2)
              Column(
                children: [
                  statusFilter,
                  const SizedBox(height: AppSpace.sm),
                  dateFilter,
                ],
              )
            else
              Row(
                children: [
                  Expanded(child: statusFilter),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(child: dateFilter),
                ],
              ),
            if (_dates != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _apply(() => _dates = null),
                  child: const Text('Quitar filtro de fechas'),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _statusFilter() => Container(
    height: AppSize.primaryButton,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
    decoration: const BoxDecoration(
      color: AppColors.surfaceHighest,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<EmailQueueStatus?>(
        value: _status,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        iconEnabledColor: AppColors.onSurfaceVariant,
        style: AppType.section.copyWith(color: AppColors.onSurface),
        selectedItemBuilder: (context) => [
          for (var index = 0; index <= EmailQueueStatus.values.length; index++)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                index == 0
                    ? 'Todos los estados'
                    : EmailQueueStatus.values[index - 1].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        items: [
          const DropdownMenuItem(value: null, child: Text('Todos los estados')),
          for (final status in EmailQueueStatus.values)
            DropdownMenuItem(value: status, child: Text(status.label)),
        ],
        onChanged: (value) => _apply(() => _status = value),
      ),
    ),
  );

  Widget _dateFilter() => TextButton.icon(
    style: TextButton.styleFrom(
      backgroundColor: AppColors.surfaceHighest,
      foregroundColor: AppColors.onSurface,
      minimumSize: const Size.fromHeight(AppSize.primaryButton),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
      shape: const StadiumBorder(),
    ),
    onPressed: _pickDates,
    icon: const Icon(
      Icons.calendar_today_outlined,
      color: AppColors.primary,
      size: AppSize.icon,
    ),
    label: Text(
      _dates == null
          ? 'Todas las fechas'
          : '${_dates!.start.toString().substring(0, 10)} — ${_dates!.end.toString().substring(0, 10)} (RD)',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppType.section,
    ),
  );

  Widget _pageSummary(AsyncSnapshot<EmailQueuePage> snapshot) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.md,
      AppSpace.sm,
      AppSpace.xs,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            snapshot.hasData
                ? 'Página ${_offset ~/ _limit + 1} · ${snapshot.requireData.total} ${snapshot.requireData.total == 1 ? 'correo' : 'correos'}'
                : 'Página ${_offset ~/ _limit + 1}',
            style: AppType.section.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
        IconButton(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceHighest,
            foregroundColor: AppColors.onSurface,
            minimumSize: const Size.square(AppSize.touchTarget),
            shape: const CircleBorder(),
          ),
          tooltip: 'Actualizar envíos',
          onPressed: () => setState(() {
            _page = _fetch();
          }),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
  );

  Widget _paginationControls(int total) {
    final previousEnabled = _offset > 0;
    final nextEnabled = _offset + _limit < total;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.sm,
          AppSpace.md,
          AppSpace.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSize.touchTarget),
                  padding: EdgeInsets.zero,
                  foregroundColor: AppColors.onSurfaceVariant,
                ),
                onPressed: previousEnabled
                    ? () => setState(() {
                        _offset = (_offset - _limit).clamp(0, _offset);
                        _page = _fetch();
                      })
                    : null,
                child: const Text('Anterior', maxLines: 1),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              flex: 2,
              child: Container(
                height: AppSize.primaryButton,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceHighest,
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _limit,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    iconEnabledColor: AppColors.onSurfaceVariant,
                    style: AppType.section.copyWith(color: AppColors.onSurface),
                    items: [
                      for (final limit in [25, 50, 100])
                        DropdownMenuItem(
                          value: limit,
                          child: Text('$limit por página'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) _apply(() => _limit = value);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSize.touchTarget),
                  padding: EdgeInsets.zero,
                  foregroundColor: AppColors.onSurfaceVariant,
                ),
                onPressed: nextEnabled
                    ? () => setState(() {
                        _offset += _limit;
                        _page = _fetch();
                      })
                    : null,
                child: const Text('Siguiente', maxLines: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueEmailCard extends StatelessWidget {
  const _QueueEmailCard({required this.email});

  final QueuedEmail email;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.md),
    child: Card(
      color: AppColors.surfaceHigh,
      surfaceTintColor: AppColors.clear,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
      ),
      child: ExpansionTile(
        key: ValueKey(email.id),
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        leading: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(
            dimension: AppSize.shortcutIconBackground,
            child: Icon(
              Icons.send_outlined,
              color: AppColors.primary,
              size: AppSize.icon,
            ),
          ),
        ),
        title: LayoutBuilder(
          builder: (context, constraints) {
            final status = StatusChip(
              label: EmailQueueStatus.labelFor(email.status),
              tone: _statusTone(email.status),
              tinted: true,
            );
            final subject = Text(email.subject, style: AppType.filter);
            return constraints.maxWidth < AppSize.screenContentMaxWidth / 3
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      subject,
                      const SizedBox(height: AppSpace.xs),
                      Align(alignment: Alignment.centerRight, child: status),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: subject),
                      const SizedBox(width: AppSpace.xs),
                      status,
                    ],
                  );
          },
        ),
        subtitle: Text(
          email.recipient,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        collapsedIconColor: AppColors.onSurfaceVariant,
        iconColor: AppColors.onSurfaceVariant,
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpace.sm,
          0,
          AppSpace.sm,
          AppSpace.sm,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Intentos: ${email.attempts}', style: AppType.body),
          Text(
            'Creado: ${notificationDate(email.createdAtUtc)}',
            style: AppType.body,
          ),
          if (email.lastAttemptAtUtc != null)
            Text(
              'Último intento: ${notificationDate(email.lastAttemptAtUtc!)}',
              style: AppType.body,
            ),
          if (email.statusChangedAtUtc != null)
            Text(
              'Cambio de estado: ${notificationDate(email.statusChangedAtUtc!)}',
              style: AppType.body,
            ),
          if (email.sentAtUtc != null)
            Text(
              'Enviado: ${notificationDate(email.sentAtUtc!)}',
              style: AppType.body,
            ),
          if (email.lastError != null)
            Text('Último error: ${email.lastError}', style: AppType.body),
        ],
      ),
    ),
  );

  AppStatusTone _statusTone(String status) => switch (status) {
    'Pending' => AppStatusTone.warning,
    'Processing' => AppStatusTone.info,
    'Sent' => AppStatusTone.success,
    'Failed' || 'Cancelled' => AppStatusTone.danger,
    _ => AppStatusTone.warning,
  };
}

class _QueueLoadingCard extends StatelessWidget {
  const _QueueLoadingCard();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        0,
        AppSpace.screen,
        AppSpace.md,
      ),
      child: Container(
        height: AppSize.touchTarget + 2 * AppSpace.xl,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
    ),
  );
}
