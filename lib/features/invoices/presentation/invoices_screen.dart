import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  List<Invoice> _invoices = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(invoicesRepositoryProvider).list();
      if (!mounted) return;
      setState(() {
        _invoices = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Facturas')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            )
          : _invoices.isEmpty
          ? const Center(child: Text('Sin facturas.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemCount: _invoices.length,
              itemBuilder: (ctx, i) {
                final inv = _invoices[i];
                return _InvoiceCard(
                  invoice: inv,
                  onTap: () => context.push('/invoices/${inv.id}'),
                );
              },
            ),
    );
  }
}

@Preview(name: 'Tarjeta de factura', size: Size(320, 220))
Widget invoiceCardPreview() => Theme(
  data: adminTheme(),
  child: Material(
    child: _InvoiceCard(
      invoice: Invoice(
        id: 'preview',
        state: 'Pendiente',
        isDelivery: false,
        branchId: 'preview',
        branchName: 'Sucursal Centro',
        branchAddress: '',
        issuedAtUtc: DateTime.utc(2026, 4, 21, 14),
        total: 1250,
        paidAmount: 500,
        balance: 750,
        items: const [],
        payments: const [],
      ),
    ),
  ),
);

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, this.onTap});

  final Invoice invoice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final issuedAt = invoice.issuedAtUtc.toLocal();
    final date = localizations.formatCompactDate(issuedAt);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(issuedAt),
    );
    final amountStyle = theme.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    child: const Icon(Icons.request_quote_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(invoice.state, style: theme.textTheme.titleMedium),
                        Text(
                          '$date · $time',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const Divider(height: 24),
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  for (final (label, amount) in [
                    ('Total', invoice.total),
                    ('Saldo', invoice.balance),
                  ])
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.bodyMedium),
                        Text(
                          '\$${amount.toStringAsFixed(2)}',
                          style: amountStyle,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
