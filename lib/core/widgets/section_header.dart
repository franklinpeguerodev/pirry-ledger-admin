import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.onViewAll, super.key});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: typography.titleMedium),
          ),
        ),
        if (onViewAll != null)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.onSurface,
              minimumSize: const Size.fromHeight(AppSize.touchTarget),
            ),
            onPressed: onViewAll,
            child: const Text('Ver todo'),
          ),
      ],
    );
  }
}
