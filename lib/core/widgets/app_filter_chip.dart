import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    backgroundColor: AppColors.surfaceHigh,
    selectedColor: AppColors.primaryContainer,
    checkmarkColor: AppColors.primary,
    showCheckmark: true,
    labelStyle: Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: selected ? AppColors.primary : AppColors.onSurface),
    shape: const StadiumBorder(),
    side: BorderSide.none,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
