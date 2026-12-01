import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';

class HeroMetricCard extends StatelessWidget {
  const HeroMetricCard({
    required this.title,
    this.amount,
    this.leading,
    this.details,
    this.trailing,
    this.variation,
    this.sparkline,
    super.key,
  });

  final String title;
  final String? amount;
  final Widget? leading;
  final Widget? details;
  final Widget? trailing;
  final Widget? variation;
  final Widget? sparkline;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.brandPanel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpace.xs),
              ],
              Expanded(child: Text(title, style: typography.titleMedium)),
              if (trailing != null) trailing!,
            ],
          ),
          if (amount != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(amount!, style: typography.displayLarge),
          ],
          if (variation != null) ...[
            const SizedBox(height: AppSpace.xxs),
            variation!,
          ],
          if (details != null) ...[
            const SizedBox(height: AppSpace.xs),
            details!,
          ],
          if (sparkline != null) ...[
            const SizedBox(height: AppSpace.md),
            sparkline!,
          ],
        ],
      ),
    );
  }
}
