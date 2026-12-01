import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedForegroundColor = AppColors.primary,
    this.selectedBackgroundColor = AppColors.primaryContainer,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Color selectedForegroundColor;
  final Color selectedBackgroundColor;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    backgroundColor: AppColors.surfaceHigh,
    selectedColor: selectedBackgroundColor,
    checkmarkColor: selectedForegroundColor,
    showCheckmark: true,
    labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
      color: selected ? selectedForegroundColor : AppColors.onSurface,
    ),
    shape: const StadiumBorder(),
    side: BorderSide.none,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
