import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppStatusTone { success, warning, danger, info }

class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.tone,
    this.icon,
    this.tinted = false,
    super.key,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final foreground = switch (tone) {
      AppStatusTone.success => AppColors.success,
      AppStatusTone.warning => AppColors.warning,
      AppStatusTone.danger => AppColors.danger,
      AppStatusTone.info => AppColors.info,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tinted || icon != null
            ? Color.alphaBlend(
                foreground.withValues(alpha: .16),
                AppColors.background,
              )
            : AppColors.surfaceHigh,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xxs,
        ),
        child: icon == null
            ? Text(
                label,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: foreground),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.xs,
                children: [
                  Icon(icon, size: AppSize.icon, color: foreground),
                  Flexible(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
