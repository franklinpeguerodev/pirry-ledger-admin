import '../../notifications/notification_providers.dart';
import '../../../shared/widgets/refreshable_body.dart';

import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widget_previews.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/hero_metric_card.dart';
import '../../../core/widgets/status_chip.dart';
import 'invoice_action_dialog.dart';
import 'invoice_status.dart';
import 'payment_record_card.dart';
import '../../../shared/widgets/user_reference.dart';
import '../../notifications/presentation/notification_format.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<InvoiceDetailScreen> createState() =>
      _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  Invoice? _invoice;
  List<InvoiceEdit> _edits = const [];
  bool _loading = true;
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _invoice == null;
      _error = null;
    });
    try {
      final inv = await ref.read(invoicesRepositoryProvider).get(widget.id);
      final edits = await ref.read(invoicesRepositoryProvider).edits(widget.id);
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _invoice = inv;
        _edits = edits;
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

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() => _confirming = true);
    try {
      final inv = await ref
          .read(invoicesRepositoryProvider)
          .confirmTransfer(widget.id);
      if (!mounted) return;
      setState(() => _invoice = inv);
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  Future<void> _reject() => _openAction(isPayment: false);

  Future<void> _debtPayment() => _openAction(isPayment: true);

  Future<void> _openAction({required bool isPayment}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => InvoiceActionDialog(
        repository: ref.read(invoicesRepositoryProvider),
        invoiceId: widget.id,
        isPayment: isPayment,
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPayment ? 'Abono registrado.' : 'Transferencia rechazada.',
        ),
      ),
    );
    ref.invalidate(openSalesProvider);
    ref.invalidate(notificationInboxProvider);
    await _load();
  }

  Future<void> _reviewCancellation() async {
    await context.push(
      Uri(
        path: '/permissions',
        queryParameters: {'invoiceId': widget.id},
      ).toString(),
    );
    if (mounted) await _load();
  }

  void _showEdits() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Historial de ediciones'),
        content: SizedBox(
          width: double.maxFinite,
          height: _edits.isEmpty
              ? null
              : MediaQuery.sizeOf(context).height * .45,
          child: _edits.isEmpty
              ? const Text('Sin ediciones registradas.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _edits.length,
                  itemBuilder: (ctx, i) {
                    final e = _edits[i];
                    return ListTile(
                      leading: const Icon(Icons.edit_note_rounded),
                      title: Text(notificationDate(e.editedAtUtc)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserReference(
                            label: 'Editada por',
                            userId: e.editedByUserId,
                          ),
                          Text('Productos: ${e.itemCount}'),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoice = _invoice;
    final router = GoRouter.maybeOf(context);
    return Theme(
      data: pirryDesignTheme,
      child: Scaffold(
        body: SafeArea(
          child: _InvoiceDetailLayout(
            id: invoice?.id,
            onBack: () {
              if (router == null) {
                Navigator.maybePop(context);
              } else if (router.canPop()) {
                router.pop();
              } else {
                router.go('/invoices');
              }
            },
            onRefresh: _load,
            child: _buildContent(invoice),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Invoice? invoice) {
    if (_loading) {
      return Semantics(
        label: 'Cargando factura',
        liveRegion: true,
        child: const ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              AppCard(child: SizedBox(height: 128)),
              AppCard(child: SizedBox(height: 100)),
              AppCard(child: SizedBox(height: 32)),
            ],
          ),
        ),
      );
    }
    final error = _error;
    final retry = error == null
        ? null
        : AppCard(
            child: Column(
              spacing: AppSpace.xs,
              children: [
                Semantics(liveRegion: true, child: Text(error)),
                OutlinedButton(
                  onPressed: _load,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
    if (invoice == null) return retry ?? const SizedBox.shrink();

    return _InvoiceDetailContent(
      invoice: invoice,
      retry: retry,
      onShowEdits: _showEdits,
      actions: [
        if (invoice.state == 'PendingVerification') ...[
          FilledButton(
            onPressed: _confirming ? null : _confirm,
            child: Semantics(
              liveRegion: _confirming,
              child: IndexedStack(
                alignment: Alignment.center,
                index: _confirming ? 1 : 0,
                children: const [
                  Text('Confirmar transferencia'),
                  Text('Confirmando…'),
                ],
              ),
            ),
          ),
          OutlinedButton(
            onPressed: _confirming ? null : _reject,
            child: const Text('Rechazar transferencia'),
          ),
        ],
        if (invoice.state == 'InDebt')
          FilledButton(
            onPressed: _debtPayment,
            child: const Text('Registrar abono'),
          ),
        if (invoice.state == 'Paid' || invoice.state == 'InDebt')
          OutlinedButton(
            onPressed: _reviewCancellation,
            child: const Text('Revisar anulación'),
          ),
      ],
    );
  }
}

class _InvoiceDetailLayout extends StatelessWidget {
  const _InvoiceDetailLayout({
    required this.id,
    required this.onBack,
    required this.onRefresh,
    required this.child,
  });

  final String? id;
  final VoidCallback onBack;
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final invoiceId = id;
    final title = invoiceId == null || invoiceId.isEmpty
        ? 'Factura'
        : 'Factura ${invoiceId.length > 8 ? invoiceId.substring(0, 8) : invoiceId}';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.sm,
                AppSpace.screen,
                AppSpace.sm,
              ),
              child: Row(
                spacing: AppSpace.sm,
                children: [
                  IconButton.filled(
                    tooltip: 'Volver',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.onSurface,
                      minimumSize: const Size.square(AppSize.touchTarget),
                    ),
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshableBody(
                onRefresh: onRefresh,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    0,
                    AppSpace.screen,
                    AppSpace.lg,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceDetailContent extends StatelessWidget {
  const _InvoiceDetailContent({
    required this.invoice,
    required this.onShowEdits,
    this.actions = const [],
    this.retry,
  });

  final Invoice invoice;
  final VoidCallback onShowEdits;
  final List<Widget> actions;
  final Widget? retry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = InvoiceStatus.fromState(invoice.state);
    final issuer = invoice.issuedByUserName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        if (retry case final retry?) retry,
        HeroMetricCard(
          title: 'Total de la factura',
          amount: formatMoney(invoice.total),
          details: LayoutBuilder(
            builder: (context, constraints) {
              final scale =
                  MediaQuery.textScalerOf(context).scale(AppType.bodySize) /
                  AppType.bodySize;
              final stacked = constraints.maxWidth < 224 * scale;
              return Flex(
                direction: stacked ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: stacked
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.start,
                spacing: AppSpace.xs,
                children: [
                  for (final (label, amount) in [
                    ('Pagado', invoice.paidAmount),
                    ('Saldo', invoice.balance),
                  ])
                    if (stacked)
                      _InvoiceAmount(label: label, amount: amount)
                    else
                      Expanded(
                        child: _InvoiceAmount(label: label, amount: amount),
                      ),
                ],
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? AppMotion.disabled
                : AppMotion.stateChange,
            switchInCurve: AppMotion.easing,
            child: StatusChip(
              key: ValueKey(invoice.state),
              label: status?.label ?? 'Estado no disponible',
              tone: status == InvoiceStatus.notDelivered
                  ? AppStatusTone.warning
                  : status?.tone ?? AppStatusTone.info,
              icon: Icons.description_outlined,
            ),
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              _InvoiceField(
                label: 'Emisor',
                value: issuer != null && issuer.trim().isNotEmpty
                    ? issuer
                    : invoice.issuedByUserId ?? 'No disponible',
              ),
              if (invoice.issuedByUserId case final id?)
                _InvoiceField(label: 'Identificador del emisor', value: id),
              _InvoiceField(
                label: 'Jornada asociada',
                value: invoice.businessDayId ?? 'Sin jornada asociada',
              ),
              if (invoice.debtorName case final debtor?)
                _InvoiceField(label: 'Deudor', value: debtor),
            ],
          ),
        ),
        _InvoiceSection(
          title: 'Productos',
          children: [
            for (final item in invoice.items) _InvoiceProduct(item: item),
            if (invoice.items.isEmpty)
              const AppCard(child: Text('Sin productos registrados.')),
          ],
        ),
        _InvoiceSection(
          title: 'Pagos',
          children: [
            for (final payment in invoice.payments)
              PaymentRecordCard(payment: payment),
            if (invoice.payments.isEmpty)
              AppCard(
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    const _InvoiceIcon(Icons.account_balance_wallet_outlined),
                    Expanded(
                      child: Text(
                        'Sin pagos registrados.',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: actions,
          ),
        FilledButton.tonalIcon(
          onPressed: onShowEdits,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.danger,
            minimumSize: const Size(AppSize.touchTarget, AppSize.primaryButton),
            textStyle: text.titleMedium,
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.history_rounded),
          label: const Text('Historial de ediciones'),
        ),
      ],
    );
  }
}

class _InvoiceAmount extends StatelessWidget {
  const _InvoiceAmount({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.brandPanelInset,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.bodyMedium),
            Text(
              formatMoney(amount),
              style: text.titleMedium?.copyWith(
                fontFeatures: AppType.amount.fontFeatures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceField extends StatelessWidget {
  const _InvoiceField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.xxs,
      children: [
        Text(
          label,
          style: text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
        ),
        SelectableText(value, style: text.titleMedium),
      ],
    );
  }
}

class _InvoiceSection extends StatelessWidget {
  const _InvoiceSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      ...children,
    ],
  );
}

class _InvoiceProduct extends StatelessWidget {
  const _InvoiceProduct({required this.item});

  final InvoiceItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final amount = Text(
      formatMoney(item.lineTotal),
      style: text.titleMedium?.copyWith(
        fontFeatures: AppType.amount.fontFeatures,
      ),
    );
    return AppCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale =
              MediaQuery.textScalerOf(context).scale(AppType.bodySize) /
              AppType.bodySize;
          final inline = constraints.maxWidth >= 252 * scale;
          return Row(
            spacing: AppSpace.sm,
            children: [
              const _InvoiceIcon(Icons.lunch_dining_outlined),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.xxs,
                  children: [
                    Text(item.name, style: text.titleMedium),
                    Text(
                      'Cantidad: ${item.quantity}',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    if (!inline) amount,
                  ],
                ),
              ),
              if (inline) Flexible(child: amount),
            ],
          );
        },
      ),
    );
  }
}

class _InvoiceIcon extends StatelessWidget {
  const _InvoiceIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: AppSize.touchTarget / 2,
    backgroundColor: AppColors.surfaceHighest,
    foregroundColor: AppColors.danger,
    child: Icon(icon),
  );
}

@Preview(group: 'Facturas', name: 'Detalle', size: Size(390, 860))
@Preview(group: 'Facturas', name: 'Detalle en tablet', size: Size(800, 1080))
Widget invoiceDetailPreview() => MaterialApp(
  theme: pirryDesignTheme,
  home: Scaffold(
    body: _InvoiceDetailLayout(
      id: '0a7cdfc2',
      onBack: () {},
      onRefresh: () async {},
      child: _InvoiceDetailContent(
        invoice: Invoice(
          id: '0a7cdfc2',
          issuedByUserName: 'standard',
          issuedByUserId: '270eba6f-8905-4e13-b909-4e45dfcf9abd',
          businessDayId: '11d4aeb5-f8a5-4b4e-b227-c63170d9653c',
          state: 'NotDelivered',
          isDelivery: true,
          branchId: 'sucursal',
          branchName: 'Sucursal',
          branchAddress: '',
          issuedAtUtc: DateTime.utc(2026, 12, 1),
          total: 1500,
          paidAmount: 0,
          balance: 1500,
          items: const [
            InvoiceItem(
              id: 'producto',
              name: 'La Pirry burger',
              unitPrice: 300,
              quantity: 5,
              lineTotal: 1500,
            ),
          ],
          payments: const [],
        ),
        onShowEdits: () {},
      ),
    ),
  ),
);
