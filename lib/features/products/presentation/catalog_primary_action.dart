import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

class CatalogPrimaryAction extends StatelessWidget {
  const CatalogPrimaryAction({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.xs,
      AppSpace.screen,
      AppSpace.md,
    ),
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPanel,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size(AppSize.touchTarget, AppSize.primaryButton),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.sm,
          ),
          textStyle: AppType.section,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.xs,
          children: [
            const Icon(Icons.add_circle_outline_rounded),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    ),
  );
}
