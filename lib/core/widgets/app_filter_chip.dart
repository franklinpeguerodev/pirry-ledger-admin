import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedForegroundColor = AppColors.primary,
    this.selectedBackgroundColor = AppColors.primaryContainer,
    this.labelStyle,
    this.reserveSelectionIconSpace = false,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Color selectedForegroundColor;
  final Color selectedBackgroundColor;
  final TextStyle? labelStyle;
  final bool reserveSelectionIconSpace;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    avatar: reserveSelectionIconSpace
        ? SizedBox.square(
            dimension: AppSize.selectionIndicator,
            child: selected
                ? Icon(
                    Icons.check_rounded,
                    color: selectedForegroundColor,
                    size: AppSize.selectionIndicator,
                  )
                : null,
          )
        : null,
    backgroundColor: AppColors.surfaceHigh,
    selectedColor: selectedBackgroundColor,
    checkmarkColor: selectedForegroundColor,
    showCheckmark: !reserveSelectionIconSpace,
    labelStyle: (labelStyle ?? Theme.of(context).textTheme.labelMedium)
        ?.copyWith(
          color: selected ? selectedForegroundColor : AppColors.onSurface,
        ),
    shape: const StadiumBorder(),
    side: BorderSide.none,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
