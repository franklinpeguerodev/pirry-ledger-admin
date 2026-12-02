import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widget_previews.dart';

import '../../../providers.dart';
import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/admin_theme.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../../branches/presentation/widgets/branch_selector.dart';
import '../../notifications/notification_providers.dart';
import '../../notifications/presentation/notification_format.dart';
import '../../reports/data/report_result.dart';
import '../../reports/presentation/report_result_view.dart';
import '../data/business_days_repository.dart';

class BusinessDaysScreen extends ConsumerStatefulWidget {
  const BusinessDaysScreen({super.key});
  @override
  ConsumerState<BusinessDaysScreen> createState() => _BusinessDaysScreenState();
}

class _BusinessDaysScreenState extends ConsumerState<BusinessDaysScreen> {
  String? _branchId;
  Future<BusinessDay?>? _day;
  bool _saving = false;
  String? _error;
  List<BlockingInvoice> _blockingInvoices = const [];
  String? _blockedDayId;

  void _load({bool keepBlockers = false}) => setState(() {
    _error = null;
    if (!keepBlockers) {
      _blockingInvoices = const [];
      _blockedDayId = null;
    }
    _day = ref.read(businessDaysRepositoryProvider).current(_branchId!);
  });

  Future<void> _change(BusinessDay day) async {
    if (_saving) return;
    final confirmed = day.isOpen
        ? await showConfirmationDialog(
            context: context,
            title: 'Cerrar jornada',
            content: 'Se guardará el cierre de la jornada ${day.businessDate}.',
            cancelText: 'Cancelar',
            confirmText: 'Confirmar',
          )
        : await showModalBottomSheet<bool>(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            useSafeArea: true,
            isDismissible: false,
            enableDrag: false,
            showDragHandle: false,
            barrierColor: Theme.of(context).colorScheme.scrim
                .withValues(alpha: .64),
            backgroundColor: AppColors.surfaceHigh,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
            ),
            sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
                ? AnimationStyle.noAnimation
                : null,
            builder: (sheetContext) => _ReopenBusinessDayConfirmation(
              date: day.businessDate,
              onDecision: (decision) =>
                  Navigator.of(sheetContext).pop(decision),
            ),
          );
    if (!mounted || confirmed != true) return;
    setState(() {
      _saving = true;
      _error = null;
      _blockingInvoices = const [];
      _blockedDayId = null;
    });
    try {
      final repository = ref.read(businessDaysRepositoryProvider);
      final updated = day.isOpen
          ? await repository.close(day.branchId, day.id)
          : await repository.reopen(day.branchId, day.id);
      if (!mounted) return;
      setState(() {
        _day = Future.value(updated);
      });
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = notificationError(error);
          if (day.isOpen && error is ClosingBlockedException) {
            _blockingInvoices = error.invoices;
            _blockedDayId = day.id;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refresh() async {
    if (_saving) return;
    ref.invalidate(reportBranchesProvider);
    if (_branchId != null) _load();
    await Future.wait<void>([
      if (_branchId != null) waitForRefresh(_day!),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    return AdminShellPage(
      title: 'Jornadas',
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSize.screenContentMaxWidth,
          ),
          child: RefreshableBody(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.sm,
                AppSpace.screen,
                AppSpace.xl,
              ),
              children: [
                _JourneyHeading(
                  onBack:
                      AdminShellHeaderScope.backActionOf(context) ??
                      () => Navigator.of(context).maybePop(),
                  onRefresh: _branchId == null || _saving ? null : _load,
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  'SUCURSAL',
                  style: AppType.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                BranchSelector(
                  branches: branches,
                  branchId: _branchId,
                  emptyOptionLabel: 'Seleccionar sucursal',
                  pill: true,
                  pillTextStyle: AppType.body.copyWith(
                    color: AppColors.onSurface,
                  ),
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _branchId = value);
                          if (value == null) {
                            setState(() => _day = null);
                          } else {
                            _load();
                          }
                        },
                  onRetry: () => ref.invalidate(reportBranchesProvider),
                ),
                const SizedBox(height: AppSpace.lg),
                if (_day == null)
                  const _BranchSelectionPrompt()
                else
                  FutureBuilder<BusinessDay?>(
                    future: _day,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpace.md),
                          child: LinearProgressIndicator(
                            semanticsLabel: 'Cargando jornada',
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return _JourneyLoadError(
                          message: notificationError(snapshot.error!),
                          onRetry: _load,
                        );
                      }
                      final day = snapshot.data;
                      if (day == null) {
                        return const _NoBusinessDayNotice();
                      }
                      return _BusinessDayDetails(
                        day: day,
                        saving: _saving,
                        error: _error,
                        blockingInvoices: _blockingInvoices,
                        blockedDayId: _blockedDayId,
                        onChange: () => _change(day),
                        onViewInvoices: () async {
                          await context.push(
                            Uri(
                              path: '/invoices',
                              queryParameters: {
                                'businessDayId': day.id,
                                'branchId': day.branchId,
                              },
                            ).toString(),
                          );
                          if (mounted) _load();
                        },
                        onReviewInvoice: (invoice) async {
                          await context.push(
                            Uri(
                              pathSegments: ['', 'invoices', invoice.invoiceId],
                            ).toString(),
                          );
                          if (mounted) _load(keepBlockers: true);
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JourneyHeading extends StatelessWidget {
  const _JourneyHeading({required this.onBack, required this.onRefresh});

  final VoidCallback onBack;
  final VoidCallback? onRefresh;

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
          child: const Text('Jornadas', style: AppType.title),
        ),
      ),
      IconButton.filledTonal(
        tooltip: 'Actualizar jornada',
        onPressed: onRefresh,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.square(AppSize.touchTarget),
        ),
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );
}

class _BranchSelectionPrompt extends StatelessWidget {
  const _BranchSelectionPrompt();

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.md,
      children: [
        const _PromptIcon(Icons.calendar_month_outlined),
        const Text(
          'Elige una sucursal',
          textAlign: TextAlign.center,
          style: AppType.section,
        ),
        DefaultTextStyle(
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
          textAlign: TextAlign.center,
          child: const Text(
            'Selecciona una sucursal para consultar su jornada.',
          ),
        ),
      ],
    ),
  );
}

class _NoBusinessDayNotice extends StatelessWidget {
  const _NoBusinessDayNotice();

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.md,
      children: [
        const _PromptIcon(Icons.event_busy_outlined),
        const Text(
          'Sin jornada registrada',
          textAlign: TextAlign.center,
          style: AppType.section,
        ),
        DefaultTextStyle(
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
          textAlign: TextAlign.center,
          child: const Text(
            'Esta sucursal todavía no tiene una jornada. Se abrirá al emitir su primera factura desde caja.',
          ),
        ),
      ],
    ),
  );
}

class _PromptIcon extends StatelessWidget {
  const _PromptIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.primaryContainer,
      shape: BoxShape.circle,
    ),
    child: SizedBox.square(
      dimension: AppSize.touchTarget * 2,
      child: Icon(icon, color: AppColors.danger, size: AppSpace.xl),
    ),
  );
}

class _JourneyLoadError extends StatelessWidget {
  const _JourneyLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: AppType.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    ),
  );
}

class _BusinessDayDetails extends StatelessWidget {
  const _BusinessDayDetails({
    required this.day,
    required this.saving,
    required this.error,
    required this.blockingInvoices,
    required this.blockedDayId,
    required this.onChange,
    required this.onViewInvoices,
    required this.onReviewInvoice,
  });

  final BusinessDay day;
  final bool saving;
  final String? error;
  final List<BlockingInvoice> blockingInvoices;
  final String? blockedDayId;
  final Future<void> Function() onChange;
  final Future<void> Function() onViewInvoices;
  final Future<void> Function(BlockingInvoice invoice) onReviewInvoice;

  String get _status => day.isReopened
      ? 'Jornada reabierta'
      : day.isOpen
      ? 'Jornada abierta'
      : 'Jornada cerrada';

  AppStatusTone get _statusTone =>
      day.isReopened ? AppStatusTone.warning : AppStatusTone.success;

  IconData get _statusIcon => day.isReopened
      ? Icons.restart_alt_rounded
      : day.isOpen
      ? Icons.lock_open_rounded
      : Icons.lock_outline_rounded;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.md,
    children: [
      AppCard(
        color: AppColors.brandPanel,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.lg,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xxs,
              children: [
                Text(
                  'Jornada',
                  style: AppType.body.copyWith(color: AppColors.onSurface),
                ),
                Text(
                  day.businessDate,
                  style: AppType.dateTitle.copyWith(color: AppColors.onSurface),
                ),
              ],
            ),
            if (day.isOpen || day.isReopened)
              StatusChip(label: _status, tone: _statusTone, icon: _statusIcon)
            else
              const _ClosedStatusBadge(),
          ],
        ),
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            _JourneyInfoRow(
              icon: Icons.schedule_outlined,
              label: 'Abierta',
              value: notificationDate(day.openedAtUtc),
            ),
            _JourneyInfoRow(
              icon: Icons.flag_outlined,
              label: 'Límite de emisión',
              value: notificationDate(day.issueDeadlineUtc),
            ),
            if (day.lastClosedAtUtc != null)
              _JourneyInfoRow(
                icon: Icons.lock_outline_rounded,
                label: 'Último cierre',
                value: notificationDate(day.lastClosedAtUtc!),
              ),
            if (day.lastClosedByUserId != null)
              _JourneyInfoRow(
                icon: Icons.account_circle_outlined,
                label: 'Cerrada por',
                value: day.lastClosedByUserId!,
                selectable: true,
              ),
          ],
        ),
      ),
      if (saving)
        const LinearProgressIndicator(semanticsLabel: 'Actualizando jornada'),
      if (error != null)
        AppCard(
          color: AppColors.surfaceHigh,
          child: Semantics(
            liveRegion: true,
            child: Row(
              spacing: AppSpace.sm,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                Expanded(child: Text(error!)),
              ],
            ),
          ),
        ),
      _JourneyActions(
        saving: saving,
        isOpen: day.isOpen,
        onChange: onChange,
        onViewInvoices: onViewInvoices,
      ),
      if (day.isOpen && blockedDayId == day.id && blockingInvoices.isNotEmpty)
        _BlockingInvoices(
          invoices: blockingInvoices,
          saving: saving,
          onReviewInvoice: onReviewInvoice,
        ),
      if (day.closing != null) _ClosingSnapshot(day: day),
    ],
  );
}

class _ReopenBusinessDayConfirmation extends StatelessWidget {
  const _ReopenBusinessDayConfirmation({
    required this.date,
    required this.onDecision,
  });

  final String date;
  final ValueChanged<bool> onDecision;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bodyStyle = Theme.of(context).textTheme.bodyLarge ?? AppType.body;
    return SingleChildScrollView(
      child: AppBottomSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            Center(
              child: Container(
                width: AppSpace.xl + AppSpace.xs,
                height: AppSpace.xxs,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ),
            Row(
              spacing: AppSpace.sm,
              children: [
                const CircleAvatar(
                  radius: AppSize.touchTarget / 2,
                  backgroundColor: AppColors.surfaceHighest,
                  foregroundColor: AppColors.danger,
                  child: Icon(Icons.restart_alt_rounded),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text('Reabrir jornada', style: AppType.title),
                  ),
                ),
              ],
            ),
            Text.rich(
              key: const Key('reopenBusinessDayConfirmationCopy'),
              TextSpan(
                style: bodyStyle,
                children: [
                  const TextSpan(text: 'Se reabrirá la jornada '),
                  TextSpan(
                    text: date,
                    style: bodyStyle.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(
                    text: '. Su cierre anterior seguirá visible como copia informativa.',
                  ),
                ],
              ),
            ),
            Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () => onDecision(false),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.surfaceHighest,
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.fromHeight(AppSize.primaryButton),
                      shape: const StadiumBorder(),
                      textStyle: AppType.section,
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onDecision(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandPanel,
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.fromHeight(AppSize.primaryButton),
                      shape: const StadiumBorder(),
                      textStyle: AppType.section,
                    ),
                    child: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClosedStatusBadge extends StatelessWidget {
  const _ClosedStatusBadge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('closedBusinessDayStatus'),
    decoration: const BoxDecoration(
      color: AppColors.brandPanelControl,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xs,
        vertical: AppSpace.xxs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.xxs,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.onSurface,
            size: AppSpace.md,
          ),
          Text(
            'Jornada cerrada',
            style: AppType.body.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _JourneyInfoRow extends StatelessWidget {
  const _JourneyInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.sm,
    children: [
      CircleAvatar(
        radius: AppRadius.lg,
        backgroundColor: AppColors.surfaceHigh,
        foregroundColor: AppColors.danger,
        child: Icon(icon),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xxs,
          children: [
            Text(
              label,
              style: AppType.body.copyWith(
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (selectable)
              SelectableText(
                value,
                style: AppType.body.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              )
            else
              Text(
                value,
                style: AppType.body.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _JourneyActions extends StatelessWidget {
  const _JourneyActions({
    required this.saving,
    required this.isOpen,
    required this.onChange,
    required this.onViewInvoices,
  });

  final bool saving;
  final bool isOpen;
  final Future<void> Function() onChange;
  final Future<void> Function() onViewInvoices;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      FilledButton(
        onPressed: saving ? null : onChange,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPanel,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.fromHeight(AppSize.primaryButton),
          shape: const StadiumBorder(),
          textStyle: AppType.body.copyWith(fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.sm,
          children: [
            Icon(isOpen ? Icons.lock_outline_rounded : Icons.lock_open_rounded),
            Flexible(
              child: Text(
                isOpen ? 'Cerrar jornada' : 'Reabrir jornada',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
      OutlinedButton(
        onPressed: saving ? null : onViewInvoices,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceHigh,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.fromHeight(AppSize.primaryButton),
          shape: const StadiumBorder(),
          side: BorderSide.none,
          textStyle: AppType.body.copyWith(fontWeight: FontWeight.w700),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.sm,
          children: [
            Icon(Icons.receipt_long_outlined),
            Flexible(
              child: Text(
                'Ver facturas de la jornada',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _BlockingInvoices extends StatelessWidget {
  const _BlockingInvoices({
    required this.invoices,
    required this.saving,
    required this.onReviewInvoice,
  });

  final List<BlockingInvoice> invoices;
  final bool saving;
  final Future<void> Function(BlockingInvoice invoice) onReviewInvoice;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      const Text('Facturas que impiden el cierre', style: AppType.section),
      Text(
        'La lista corresponde al último intento. Revisa las facturas y vuelve a intentar el cierre.',
        style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
      ),
      for (final invoice in invoices)
        AppCard(
          color: AppColors.surfaceHigh,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              SelectableText('Factura: ${invoice.invoiceId}'),
              Text(
                'Emisor: ${invoice.issuerName.trim().isEmpty ? invoice.issuerId : invoice.issuerName}',
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: ValueKey('review-${invoice.invoiceId}'),
                  onPressed: saving ? null : () => onReviewInvoice(invoice),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Revisar factura'),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _ClosingSnapshot extends StatelessWidget {
  const _ClosingSnapshot({required this.day});

  final BusinessDay day;

  @override
  Widget build(BuildContext context) {
    final values = reportValues(day.closing!);
    final sales = values.where((value) => value.key == 'sold').toList();
    final details = values.where((value) => value.key != 'sold').toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        const Text('Copia guardada del último cierre', style: AppType.section),
        if (day.isReopened)
          Text(
            'Copia informativa de jornada reabierta.',
            style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xs,
            children: [
              if (sales.isNotEmpty)
                _ClosingFigure(value: sales.first, emphasized: true),
              if (sales.isNotEmpty && details.isNotEmpty)
                const Divider(
                  color: AppColors.surfaceHighest,
                  height: AppSpace.md,
                  thickness: 1,
                ),
              if (details.isNotEmpty)
                ReportFigures(values: details, emphasizeValues: true),
              if (sales.isEmpty && details.isEmpty)
                const Text('Sin datos del cierre.'),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClosingFigure extends StatelessWidget {
  const _ClosingFigure({required this.value, this.emphasized = false});

  final ReportValue value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpace.md,
    runSpacing: AppSpace.xs,
    children: [
      Text(
        value.label,
        style: emphasized
            ? AppType.body.copyWith(
                color: AppColors.onSurface,
                fontWeight: FontWeight.w700,
              )
            : AppType.body.copyWith(color: AppColors.onSurfaceVariant),
      ),
      SelectableText(
        formatMoney(value.value as num),
        style: emphasized
            ? AppType.section.copyWith(
                color: AppColors.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              )
            : AppType.section.copyWith(
                color: AppColors.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
      ),
    ],
  );
}

@Preview(name: 'Teléfono', group: 'Jornadas', size: Size(390, 800))
@Preview(name: 'Tablet vertical', group: 'Jornadas', size: Size(800, 1280))
@Preview(name: 'Tablet horizontal', group: 'Jornadas', size: Size(1280, 800))
@Preview(
  name: 'Texto al 200 %',
  group: 'Jornadas',
  size: Size(360, 800),
  textScaleFactor: 2,
)
Widget closedBusinessDayPreview() => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: adminTheme(),
  home: Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppSize.screenContentMaxWidth,
        ),
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.screen),
          children: [
            _BusinessDayDetails(
              day: BusinessDay(
                id: 'preview-day',
                branchId: 'preview-branch',
                businessDate: '2026-11-27',
                isOpen: false,
                isReopened: false,
                openedAtUtc: DateTime.utc(2026, 11, 27, 3, 8),
                issueDeadlineUtc: DateTime.utc(2026, 11, 28, 16),
                lastClosedAtUtc: DateTime.utc(2026, 11, 30, 9, 44),
                lastClosedByUserId: 'usuario-demo',
                closing: const {
                  'sold': 3300,
                  'cash': 2600,
                  'confirmedTransfers': 600,
                  'pendingTransfers': 0,
                  'debt': 100,
                  'pendingCancellation': 0,
                  'cancelled': 2100,
                  'notDelivered': 1500,
                },
              ),
              saving: false,
              error: null,
              blockingInvoices: const [],
              blockedDayId: null,
              onChange: _previewNoop,
              onViewInvoices: _previewNoop,
              onReviewInvoice: _previewReviewInvoice,
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<void> _previewNoop() async {}

Future<void> _previewReviewInvoice(BlockingInvoice invoice) async {}
