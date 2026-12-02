import '../../notifications/notification_providers.dart';
import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/core/theme/app_tokens.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permission_models.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/confirmation_dialog.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell_header.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key, this.invoiceId});

  final String? invoiceId;

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  List<PermissionRequest> _pending = const [];
  List<PermissionRequest> _mine = const [];
  bool _loading = true;
  bool _resolving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _pending.isEmpty && _mine.isEmpty;
      _error = null;
    });
    try {
      final repo = ref.read(permissionsRepositoryProvider);
      final pending = await repo.pending();
      final mine = await repo.mine();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _pending = pending;
        _mine = mine;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  Future<void> _approve(PermissionRequest request) async {
    if (_resolving) return;
    setState(() => _resolving = true);
    try {
      if (request.cancellationInvoiceId != null) {
        final confirmed = await showConfirmationDialog(
          context: context,
          title: 'Aprobar anulación',
          content: 'Se anulará la factura ${request.cancellationInvoiceId}.',
          cancelText: 'Volver',
          confirmText: 'Aprobar y anular',
        );
        if (!mounted || confirmed != true) return;
      }
      await ref.read(permissionsRepositoryProvider).approve(request.id);
      if (mounted) {
        ref.invalidate(openSalesProvider);
        ref.invalidate(notificationInboxProvider);
        await _load();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : 'No se pudo aprobar la solicitud.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _reject(PermissionRequest r) async {
    if (_resolving) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController();
        return AlertDialog(
          title: const Text('Rechazar solicitud'),
          content: TextField(
            controller: c,
            decoration: const InputDecoration(labelText: 'Motivo'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Rechazar'),
            ),
          ],
        );
      },
    );
    if (reason == null) return;
    try {
      await ref.read(permissionsRepositoryProvider).reject(r.id, reason);
      if (!mounted) return;
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Widget _list(List<PermissionRequest> requests, {required bool showActions}) {
    final items = requests
        .where(
          (request) =>
              widget.invoiceId == null ||
              request.cancellationInvoiceId == widget.invoiceId,
        )
        .toList();
    if (items.isEmpty) {
      if (widget.invoiceId != null) {
        return const RefreshPlaceholder(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpace.md),
              child: Text(
                'No hay solicitudes para esta factura. El emisor solicita la anulación desde la app de caja.',
              ),
            ),
          ),
        );
      }
      return RefreshPlaceholder(
        child: _PermissionsEmptyState(pending: showActions),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final r = items[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.shield_outlined)),
          title: Text(
            r.cancellationInvoiceId == null
                ? r.requestedPermission
                : 'Anulación de factura',
          ),
          subtitle: Text(
            r.cancellationInvoiceId == null
                ? 'Estado: ${r.state}'
                : 'Factura: ${r.cancellationInvoiceId}\nEstado: ${r.state}',
          ),
          onTap: r.cancellationInvoiceId == null
              ? null
              : () async {
                  await context.push('/invoices/${r.cancellationInvoiceId}');
                  if (mounted) await _load();
                },
          trailing: showActions && r.isPending
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check),
                      tooltip: 'Aprobar solicitud',
                      onPressed: _resolving ? null : () => _approve(r),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      tooltip: 'Rechazar solicitud',
                      onPressed: _resolving ? null : () => _reject(r),
                    ),
                  ],
                )
              : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.invoiceId == null
        ? 'Permisos'
        : 'Anulación de factura';
    final onBack =
        AdminShellHeaderScope.backActionOf(context) ??
        () => Navigator.of(context).maybePop();
    return AdminShellPage(
      title: title,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSize.screenContentMaxWidth,
          ),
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
                child: _PermissionsHeading(title: title, onBack: onBack),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.screen,
                  0,
                  AppSpace.screen,
                  AppSpace.md,
                ),
                child: _PermissionsTabs(
                  controller: _tabs,
                  pendingCount: _pending.length,
                  mineCount: _mine.length,
                ),
              ),
              Expanded(
                child: RefreshableBody(
                  onRefresh: () async {
                    if (!_resolving) await _load();
                  },
                  child: _loading
                      ? const RefreshPlaceholder(
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : _error != null
                      ? RefreshPlaceholder(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!),
                                const SizedBox(height: AppSpace.sm),
                                FilledButton(
                                  onPressed: _load,
                                  child: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : TabBarView(
                          controller: _tabs,
                          children: [
                            _list(_pending, showActions: true),
                            _list(_mine, showActions: false),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionsHeading extends StatelessWidget {
  const _PermissionsHeading({required this.title, required this.onBack});

  final String title;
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
          child: Text(title, style: AppType.screenTitle),
        ),
      ),
    ],
  );
}

class _PermissionsTabs extends StatelessWidget {
  const _PermissionsTabs({
    required this.controller,
    required this.pendingCount,
    required this.mineCount,
  });

  final TabController controller;
  final int pendingCount;
  final int mineCount;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    ),
    padding: const EdgeInsets.all(AppSpace.xxs),
    child: AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Row(
        spacing: AppSpace.xxs,
        children: [
          Expanded(
            child: _PermissionTabButton(
              keyName: 'pending',
              label: 'Pendientes',
              count: pendingCount,
              selected: controller.index == 0,
              onPressed: () => controller.animateTo(0),
            ),
          ),
          Expanded(
            child: _PermissionTabButton(
              keyName: 'mine',
              label: 'Más',
              count: mineCount,
              selected: controller.index == 1,
              onPressed: () => controller.animateTo(1),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PermissionTabButton extends StatelessWidget {
  const _PermissionTabButton({
    required this.keyName,
    required this.label,
    required this.count,
    required this.selected,
    required this.onPressed,
  });

  final String keyName;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$label, $count',
    child: Material(
      key: Key('permission-tab-background-$keyName'),
      color: selected ? AppColors.brandPanel : AppColors.clear,
      shape: const StadiumBorder(),
      child: InkWell(
        key: Key('permission-tab-$keyName'),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        onTap: onPressed,
        child: SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.primaryButton),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.xs,
                vertical: AppSpace.xs,
              ),
              child: Center(
                child: _PermissionSegmentLabel(
                  label: label,
                  count: count,
                  selected: selected,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PermissionSegmentLabel extends StatelessWidget {
  const _PermissionSegmentLabel({
    required this.label,
    required this.count,
    required this.selected,
  });

  final String label;
  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: AppType.section.copyWith(
          color: selected ? AppColors.onSurface : AppColors.onSurfaceVariant,
        ),
      ),
      const SizedBox(width: AppSpace.xs),
      Container(
        constraints: const BoxConstraints(
          minWidth: AppSize.touchTarget / 2,
          minHeight: AppSize.touchTarget / 2,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.brandPanelInset
              : AppColors.surfaceHighest,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
        alignment: Alignment.center,
        child: Text(
          '$count',
          style: AppType.body.copyWith(
            color: selected ? AppColors.onSurface : AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _PermissionsEmptyState extends StatelessWidget {
  const _PermissionsEmptyState({required this.pending});

  final bool pending;

  @override
  Widget build(BuildContext context) => Center(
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
              width: AppSize.touchTarget + AppSpace.xl + AppSpace.xs,
              height: AppSize.touchTarget + AppSpace.xl + AppSpace.xs,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                pending ? Icons.schedule_rounded : Icons.near_me_outlined,
                color: AppColors.primary,
                size: AppSize.icon + AppSpace.xxs,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Semantics(
              header: true,
              child: Text(
                pending
                    ? 'Sin solicitudes pendientes'
                    : 'No has hecho solicitudes',
                textAlign: TextAlign.center,
                style: AppType.title,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              pending
                  ? 'Cuando alguien pida un permiso, aparecerá aquí para que lo revises.'
                  : 'Pide un permiso y podrás seguir aquí su estado.',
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
  );
}
