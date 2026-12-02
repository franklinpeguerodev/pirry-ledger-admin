import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../providers.dart';
import '../../../shared/widgets/pagination_controls.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../../users/data/user_models.dart';
import '../data/audit_models.dart';
import '../data/audit_repository.dart';
import 'audit_entry_card.dart';
import 'audit_user_picker.dart';

class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  static const AuditFilters _noFilters = (
    actorId: null,
    entity: null,
    from: null,
    to: null,
  );

  ListedUser? _actor;
  AuditEntity? _entity;
  DateTime? _from;
  DateTime? _to;
  AuditFilters _filters = _noFilters;
  int _offset = 0;
  late Future<AuditPage> _page;

  @override
  void initState() {
    super.initState();
    _page = _fetch();
  }

  Future<AuditPage> _fetch() => ref
      .read(auditRepositoryProvider)
      .list(filters: _filters, offset: _offset);

  void _goTo(int offset) => setState(() {
    _offset = offset;
    _page = _fetch();
  });

  void _apply() {
    FocusScope.of(context).unfocus();
    _filters = (actorId: _actor?.id, entity: _entity, from: _from, to: _to);
    _goTo(0);
  }

  void _clear() {
    FocusScope.of(context).unfocus();
    _actor = null;
    _entity = null;
    _from = null;
    _to = null;
    _filters = _noFilters;
    _goTo(0);
  }

  bool _shouldStackFilters(BuildContext context, double width) =>
      width < AppSize.auditFilterRowMinWidth ||
      MediaQuery.textScalerOf(context).scale(AppType.bodySize) >
          AppType.bodySize * 1.5;

  Future<void> _pickActor() async {
    final repository = ref.read(usersRepositoryProvider);
    final actor = await AppBottomSheet.show<ListedUser>(
      context,
      backgroundColor: AppColors.surfaceHigh,
      builder: (context) => AuditUserPicker(loadUsers: repository.list),
    );
    if (mounted && actor != null) setState(() => _actor = actor);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? (_from ?? _to) : (_to ?? _from),
      firstDate: isStart ? DateTime(1900) : (_from ?? DateTime(1900)),
      lastDate: isStart
          ? (_to ?? DateTime(9999, 12, 30))
          : DateTime(9999, 12, 30),
      helpText: isStart ? 'Fecha inicial' : 'Fecha final',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      fieldLabelText: isStart ? 'Desde' : 'Hasta',
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (isStart) {
        _from = selected;
      } else {
        _to = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final onBack =
        AdminShellHeaderScope.backActionOf(context) ??
        () => Navigator.of(context).maybePop();
    return AdminShellPage(
      title: 'Auditoría',
      body: _buildBody(context, onBack),
    );
  }

  Widget _buildBody(BuildContext context, VoidCallback onBack) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSize.auditContentMaxWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.sm,
              AppSpace.screen,
              AppSpace.md,
            ),
            child: _AuditHeading(onBack: onBack),
          ),
          Expanded(
            child: RefreshableBody(
              onRefresh: () {
                _goTo(0);
                return waitForRefresh(_page);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  0,
                  AppSpace.screen,
                  AppSpace.screen,
                ),
                children: [
                  _filtersPanel(context),
                  const SizedBox(height: AppSpace.lg),
                  FutureBuilder<AuditPage>(
                    future: _page,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Cargando auditoría',
                          ),
                        );
                      }
                      final next = snapshot.data?.nextOffset;
                      final error = snapshot.error;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_offset > 0 || next != null)
                            PaginationControls(
                              pageText:
                                  'Página ${_offset ~/ AuditRepository.pageSize + 1}',
                              onPrevious: _offset == 0
                                  ? null
                                  : () => _goTo(
                                      _offset - AuditRepository.pageSize,
                                    ),
                              onNext: next == null ? null : () => _goTo(next),
                            ),
                          if (error != null) ...[
                            _AuditErrorState(
                              message: error is ApiException
                                  ? error.message
                                  : 'No se pudo consultar el historial.',
                              onRetry: () => _goTo(_offset),
                            ),
                          ] else if (snapshot.requireData.entries.isEmpty)
                            const _AuditEmptyState()
                          else
                            for (final entry in snapshot.requireData.entries)
                              AuditEntryCard(
                                key: ValueKey(entry.id),
                                entry: entry,
                              ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _filtersPanel(BuildContext context) => Container(
    key: const Key('audit-filters-panel'),
    padding: const EdgeInsets.all(AppSpace.md),
    decoration: const BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _AuditFilterHeading('USUARIO'),
        const SizedBox(height: AppSpace.xs),
        _actorFilter(),
        const SizedBox(height: AppSpace.lg),
        const _AuditFilterHeading('ENTIDAD'),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            AppFilterChip(
              key: const Key('audit-entity-all'),
              label: 'Todas',
              selected: _entity == null,
              selectedForegroundColor: AppColors.onSurface,
              selectedBackgroundColor: AppColors.brandPanel,
              labelStyle: AppType.body,
              reserveSelectionIconSpace: true,
              onSelected: (_) => setState(() => _entity = null),
            ),
            for (final entity in AuditEntity.values)
              AppFilterChip(
                key: Key('audit-entity-${entity.code}'),
                label: entity.label,
                selected: _entity == entity,
                selectedForegroundColor: AppColors.onSurface,
                selectedBackgroundColor: AppColors.brandPanel,
                labelStyle: AppType.body,
                reserveSelectionIconSpace: true,
                onSelected: (_) => setState(() => _entity = entity),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        const _AuditFilterHeading('FECHAS'),
        const SizedBox(height: AppSpace.xs),
        _dateFilters(context),
        const SizedBox(height: AppSpace.md),
        _filterActions(context),
      ],
    ),
  );

  Widget _dateFilters(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final start = _dateField(
        context,
        isStart: true,
        date: _from,
        label: 'Desde',
      );
      final end = _dateField(
        context,
        isStart: false,
        date: _to,
        label: 'Hasta',
      );
      if (_shouldStackFilters(context, constraints.maxWidth)) {
        return Column(
          spacing: AppSpace.xs,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [start, end],
        );
      }
      return Row(
        spacing: AppSpace.xs,
        children: [
          Expanded(child: start),
          Expanded(child: end),
        ],
      );
    },
  );

  Widget _filterActions(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final consult = FilledButton(
        key: const Key('audit-submit-filters'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPanel,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.fromHeight(AppSize.touchTarget),
          shape: const StadiumBorder(),
          textStyle: AppType.section,
        ),
        onPressed: _apply,
        child: const Text('Consultar'),
      );
      final clear = TextButton(
        key: const Key('audit-clear-filters'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.danger,
          minimumSize: const Size(AppSize.touchTarget, AppSize.touchTarget),
          textStyle: AppType.section,
        ),
        onPressed: _clear,
        child: const Text('Limpiar filtros'),
      );
      if (_shouldStackFilters(context, constraints.maxWidth)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.center,
              child: SizedBox(
                width: constraints.maxWidth * 0.72,
                child: consult,
              ),
            ),
            Align(alignment: AlignmentDirectional.center, child: clear),
          ],
        );
      }
      return Row(
        spacing: AppSpace.sm,
        children: [
          SizedBox(width: constraints.maxWidth * 0.52, child: consult),
          Expanded(child: Center(child: clear)),
        ],
      );
    },
  );

  Widget _actorFilter() => Row(
    spacing: AppSpace.xs,
    children: [
      Expanded(
        child: Material(
          color: AppColors.surfaceHighest,
          shape: const StadiumBorder(),
          child: InkWell(
            key: const Key('audit-actor-picker'),
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.pill),
            ),
            onTap: _pickActor,
            child: SizedBox(
              height: AppSize.primaryButton,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppColors.primary),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Text(
                        switch (_actor) {
                          null => 'Buscar usuario',
                          final user =>
                            user.name.isEmpty ? user.email : user.name,
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.section.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      if (_actor != null)
        IconButton.filledTonal(
          key: const Key('audit-clear-actor'),
          onPressed: () => setState(() => _actor = null),
          tooltip: 'Quitar filtro de usuario',
          icon: const Icon(Icons.clear_rounded),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(AppSize.touchTarget),
          ),
        ),
    ],
  );

  Widget _dateField(
    BuildContext context, {
    required bool isStart,
    required DateTime? date,
    required String label,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpace.md),
        child: Text(
          label,
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ),
      const SizedBox(height: AppSpace.xxs),
      _dateFilter(context, isStart: isStart, date: date, label: label),
    ],
  );

  Widget _dateFilter(
    BuildContext context, {
    required bool isStart,
    required DateTime? date,
    required String label,
  }) => Semantics(
    button: true,
    label: date == null ? label : '$label, ${_displayDate(date)}',
    child: Material(
      color: AppColors.surfaceHighest,
      shape: const StadiumBorder(),
      child: InkWell(
        key: Key('audit-date-${isStart ? 'from' : 'to'}'),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        onTap: () => _pickDate(isStart: isStart),
        child: SizedBox(
          height: AppSize.primaryButton,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.primary,
                  size: AppSize.icon,
                ),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Text(
                    date == null ? 'Elegir fecha' : _displayDate(date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String _displayDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/'
    '${date.year.toString().padLeft(4, '0')}';

class _AuditHeading extends StatelessWidget {
  const _AuditHeading({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.sm,
    children: [
      IconButton.filledTonal(
        key: const Key('backToMainMenu'),
        tooltip: 'Volver',
        onPressed: onBack,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.square(AppSize.touchTarget),
        ),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      Expanded(
        child: Semantics(
          header: true,
          child: const Text('Auditoría', style: AppType.screenTitle),
        ),
      ),
    ],
  );
}

class _AuditFilterHeading extends StatelessWidget {
  const _AuditFilterHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AppType.filter.copyWith(color: AppColors.onSurfaceVariant),
  );
}

class _AuditErrorState extends StatelessWidget {
  const _AuditErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: AppSpace.sm),
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    ),
  );
}

class _AuditEmptyState extends StatelessWidget {
  const _AuditEmptyState();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minHeight: AppSize.auditEmptyStateMinHeight,
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSize.emptyStateTextMaxWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSize.auditEmptyIconContainer,
                height: AppSize.auditEmptyIconContainer,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.history_rounded,
                  color: AppColors.primary,
                  size: AppSize.auditEmptyIcon,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Semantics(
                header: true,
                child: const Text(
                  'No hay registros para esta consulta',
                  textAlign: TextAlign.center,
                  style: AppType.title,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'Prueba con otra entidad o amplía el rango de fechas.',
                textAlign: TextAlign.center,
                style: AppType.section.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
