import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../shared/widgets/admin_theme.dart';
import '../../../../shared/widgets/refreshable_body.dart';
import '../../data/branch_models.dart';

class BranchesView extends StatefulWidget {
  const BranchesView({
    required this.branches,
    required this.hasLoaded,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onBack,
    required this.onCreate,
    required this.onEdit,
    super.key,
  });

  final List<Branch> branches;
  final bool hasLoaded;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final VoidCallback onBack;
  final VoidCallback onCreate;
  final ValueChanged<Branch> onEdit;

  @override
  State<BranchesView> createState() => _BranchesViewState();
}

class _BranchesViewState extends State<BranchesView> {
  String? _selectedId;

  @override
  void didUpdateWidget(BranchesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.branches.any((branch) => branch.id == _selectedId)) {
      _selectedId = null;
    }
  }

  Widget _chip(String label, String? id) => AppFilterChip(
    label: label,
    selected: id == _selectedId,
    selectedForegroundColor: AppColors.onSurface,
    selectedBackgroundColor: AppColors.brandPanel,
    onSelected: (_) => setState(() => _selectedId = id),
  );

  @override
  Widget build(BuildContext context) {
    final activeCount = widget.branches.where((branch) => branch.active).length;
    final visibleBranches = _selectedId == null
        ? widget.branches
        : widget.branches.where((branch) => branch.id == _selectedId).toList();
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: RefreshableBody(
                    onRefresh: widget.onRefresh,
                    child: CustomScrollView(
                      slivers: [
                        _section(
                          _BranchHeading(
                            onBack: widget.onBack,
                            activeCount: widget.hasLoaded ? activeCount : null,
                          ),
                        ),
                        if (widget.loading)
                          const SliverToBoxAdapter(
                            child: LinearProgressIndicator(
                              semanticsLabel: 'Cargando sucursales',
                            ),
                          ),
                        if (widget.error case final message?)
                          _section(
                            AppCard(
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(message),
                                  ),
                                  TextButton(
                                    onPressed: widget.onRefresh,
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (widget.hasLoaded && widget.branches.isEmpty)
                          _section(const _BranchNotice('Sin sucursales.')),
                        if (widget.branches.isNotEmpty) ...[
                          _section(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'VER SUCURSAL',
                                  style: AppType.body.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    spacing: AppSpace.xs,
                                    children: [
                                      _chip('Todas', null),
                                      for (final branch in widget.branches)
                                        _chip(branch.name, branch.id),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            bottom: AppSpace.xs,
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.screen,
                            ),
                            sliver: SliverList.separated(
                              itemCount: visibleBranches.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: AppSpace.sm),
                              itemBuilder: (context, index) {
                                final branch = visibleBranches[index];
                                return _BranchCard(
                                  branch: branch,
                                  onEdit: () => widget.onEdit(branch),
                                );
                              },
                            ),
                          ),
                          if (widget.branches.length == 1)
                            _section(
                              const _BranchNotice(
                                'Agrega otra sucursal para comparar sus ventas en Reportes.',
                              ),
                              top: AppSpace.md,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.screen),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton(
                      onPressed: widget.onCreate,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandPanel,
                        foregroundColor: AppColors.onSurface,
                        minimumSize: const Size(
                          AppSize.touchTarget,
                          AppSize.primaryButton,
                        ),
                        shape: const StadiumBorder(),
                        textStyle: AppType.section,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.sm,
                        children: [
                          Icon(Icons.add_business_outlined),
                          Flexible(child: Text('Nueva sucursal')),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(
    Widget child, {
    double top = 0,
    double bottom = AppSpace.md,
  }) => SliverPadding(
    padding: EdgeInsets.fromLTRB(AppSpace.screen, top, AppSpace.screen, bottom),
    sliver: SliverToBoxAdapter(child: child),
  );
}

class _BranchHeading extends StatelessWidget {
  const _BranchHeading({required this.onBack, required this.activeCount});

  final VoidCallback onBack;
  final int? activeCount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.sm),
    child: Row(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xxs,
            children: [
              Semantics(
                header: true,
                child: const Text('Sucursales', style: AppType.screenTitle),
              ),
              if (activeCount case final count?)
                Text(
                  count == 1
                      ? '1 sucursal activa'
                      : '$count sucursales activas',
                  style: AppType.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch, required this.onEdit});

  final Branch branch;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final details = Row(
      spacing: AppSpace.sm,
      children: [
        const CircleAvatar(
          radius: AppRadius.lg,
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.danger,
          child: Icon(Icons.storefront_outlined),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xxs,
            children: [
              Text(branch.name, style: AppType.section),
              Row(
                spacing: AppSpace.xxs,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: AppSpace.md,
                    color: AppColors.onSurfaceVariant,
                  ),
                  Expanded(
                    child: Text(
                      branch.address,
                      style: AppType.body.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
    final status = StatusChip(
      label: branch.active ? 'Activa' : 'Inactiva',
      tone: branch.active ? AppStatusTone.success : AppStatusTone.danger,
      icon: branch.active ? Icons.check_rounded : Icons.remove_circle_outline,
    );
    final edit = IconButton.filledTonal(
      tooltip: 'Editar sucursal ${branch.name}',
      onPressed: onEdit,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceHighest,
        foregroundColor: AppColors.onSurface,
        minimumSize: const Size.square(AppSize.touchTarget),
      ),
      icon: const Icon(Icons.edit_outlined),
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelSize = MediaQuery.textScalerOf(context)
              .scale(AppType.bodySize);
          if (constraints.maxWidth < 264 || labelSize > 20) {
            return Column(
              spacing: AppSpace.xs,
              children: [
                details,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: AppSpace.xs,
                  children: [
                    Flexible(child: status),
                    edit,
                  ],
                ),
              ],
            );
          }
          return Row(
            spacing: AppSpace.sm,
            children: [
              Expanded(child: details),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.xs,
                children: [status, edit],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BranchNotice extends StatelessWidget {
  const _BranchNotice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Row(
      spacing: AppSpace.sm,
      children: [
        const CircleAvatar(
          backgroundColor: AppColors.surfaceHighest,
          foregroundColor: AppColors.onSurfaceVariant,
          child: Icon(Icons.storefront_outlined),
        ),
        Expanded(
          child: Text(
            message,
            style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}

@Preview(name: 'Teléfono', group: 'Sucursales', size: Size(390, 800))
@Preview(name: 'Tablet vertical', group: 'Sucursales', size: Size(800, 1280))
@Preview(name: 'Tablet horizontal', group: 'Sucursales', size: Size(1280, 800))
@Preview(
  name: 'Texto al 200 %',
  group: 'Sucursales',
  size: Size(360, 800),
  textScaleFactor: 2,
)
Widget branchesPreview() => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: adminTheme(),
  home: BranchesView(
    branches: const [
      Branch(
        id: 'duarte',
        name: 'Pirry – Duarte',
        address: 'La Duarte',
        isAll: false,
        active: true,
      ),
    ],
    hasLoaded: true,
    loading: false,
    error: null,
    onRefresh: () async {},
    onBack: () {},
    onCreate: () {},
    onEdit: (_) {},
  ),
);
