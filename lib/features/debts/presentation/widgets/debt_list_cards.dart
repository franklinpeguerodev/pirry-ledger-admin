import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../../core/theme/app_formatters.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../shared/widgets/admin_theme.dart';
import '../../../invoices/data/invoice_models.dart';

class DebtBalanceCard extends StatelessWidget {
  const DebtBalanceCard({required this.debts, super.key});

  final List<DebtSummary> debts;

  @override
  Widget build(BuildContext context) {
    var balance = 0.0;
    var count = 0;
    for (final debt in debts) {
      if (debt.isSettled) continue;
      balance += debt.outstandingAmount;
      count++;
    }

    const labelStyle = AppType.section;
    return AppCard(
      color: AppColors.brandPanel,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppColors.onSurface),
        child: OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.start,
          spacing: AppSpace.md,
          overflowSpacing: AppSpace.sm,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xxs,
              children: [
                const Text('Saldo pendiente', style: labelStyle),
                Text(formatMoney(balance), style: AppType.hero),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$count', style: AppType.hero),
                Text(count == 1 ? 'Deuda' : 'Deudas', style: labelStyle),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DebtListCard extends StatelessWidget {
  const DebtListCard({
    required this.debt,
    required this.branchName,
    required this.onTap,
    super.key,
  });

  final DebtSummary debt;
  final String branchName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.xxs,
      children: [
        Text(
          debt.debtorName ?? 'Deuda',
          style: AppType.section.copyWith(color: AppColors.onSurface),
        ),
        Text(
          branchName,
          style: AppType.body.copyWith(color: AppColors.onSurfaceVariant),
        ),
        Wrap(
          spacing: AppSpace.xxs,
          runSpacing: AppSpace.xxs,
          children: [
            StatusChip(
              label: debt.isSettled ? 'Saldada' : 'Pendiente',
              tone: debt.isSettled
                  ? AppStatusTone.success
                  : AppStatusTone.warning,
              tinted: true,
            ),
            if (debt.hasPendingTransfer)
              const StatusChip(
                label: 'Transferencia pendiente',
                tone: AppStatusTone.info,
                tinted: true,
              ),
          ],
        ),
      ],
    );
    final amount = Text(
      formatMoney(debt.outstandingAmount),
      textAlign: TextAlign.end,
      style: AppType.amount.copyWith(
        color: AppColors.onSurface,
        fontSize: AppType.section.fontSize,
      ),
    );
    const arrow = Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant);

    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              const CircleAvatar(
                radius: AppSize.shortcutIconBackground / 2,
                backgroundColor: AppColors.surfaceHigh,
                foregroundColor: AppColors.danger,
                child: Icon(Icons.account_balance_wallet_outlined),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scaled = MediaQuery.textScalerOf(context)
                        .scale(AppType.bodySize);
                    if (constraints.maxWidth < scaled * 16) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.xs,
                        children: [
                          details,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(child: amount),
                              arrow,
                            ],
                          ),
                        ],
                      );
                    }
                    return Row(
                      spacing: AppSpace.xs,
                      children: [
                        Expanded(flex: 3, child: details),
                        Flexible(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            spacing: AppSpace.xs,
                            children: [
                              SizedBox(width: double.infinity, child: amount),
                              arrow,
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@Preview(name: 'Tarjetas de Deudas', size: Size(390, 456))
Widget debtListCardsPreview() {
  const debt = DebtSummary(
    invoiceId: 'ejemplo',
    debtorName: 'Roberto',
    outstandingAmount: 100,
    hasPendingTransfer: true,
    isSettled: false,
  );
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: adminTheme(),
    home: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.screen),
        children: [
          const DebtBalanceCard(debts: [debt]),
          const SizedBox(height: AppSpace.md),
          DebtListCard(debt: debt, branchName: 'Pirry – Duarte', onTap: () {}),
        ],
      ),
    ),
  );
}
