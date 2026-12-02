import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/admin_theme.dart';
import '../../data/branch_models.dart';

class BranchSelector extends StatelessWidget {
  const BranchSelector({
    required this.branches,
    required this.branchId,
    required this.emptyOptionLabel,
    required this.onChanged,
    required this.onRetry,
    this.pill = false,
    this.pillTextStyle,
    super.key,
  });

  final AsyncValue<List<Branch>> branches;
  final String? branchId;
  final String emptyOptionLabel;
  final ValueChanged<String?>? onChanged;
  final VoidCallback onRetry;
  final bool pill;
  final TextStyle? pillTextStyle;

  static const _pillBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    borderSide: BorderSide.none,
  );

  @override
  Widget build(BuildContext context) => branches.when(
    data: (items) => DropdownButtonFormField<String>(
      initialValue: branchId,
      isExpanded: true,
      isDense: !pill,
      icon: pill ? const Icon(Icons.keyboard_arrow_down_rounded) : null,
      style: pill
          ? pillTextStyle ??
                AppType.section.copyWith(color: AppColors.onSurface)
          : null,
      decoration: pill
          ? const InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: Icon(Icons.storefront_outlined),
              prefixIconColor: AppColors.danger,
              constraints: BoxConstraints(minHeight: AppSize.touchTarget),
              contentPadding: EdgeInsetsDirectional.only(end: AppSpace.md),
              border: _pillBorder,
              enabledBorder: _pillBorder,
              disabledBorder: _pillBorder,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
                borderSide: BorderSide(color: AppColors.danger),
              ),
            )
          : const InputDecoration(labelText: 'Sucursal'),
      items: [
        DropdownMenuItem(value: null, child: Text(emptyOptionLabel)),
        for (final branch in items.where((branch) => !branch.isAll))
          DropdownMenuItem(value: branch.id, child: Text(branch.name)),
      ],
      onChanged: onChanged,
    ),
    loading: () =>
        const LinearProgressIndicator(semanticsLabel: 'Cargando sucursales'),
    error: (_, _) => TextButton(
      onPressed: onRetry,
      child: const Text('Reintentar carga de sucursales'),
    ),
  );
}

@Preview(name: 'Selector de sucursales', size: Size(360, 160))
Widget branchSelectorPreview() => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: adminTheme(),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(AppSpace.screen),
      child: BranchSelector(
        branches: const AsyncData([
          Branch(
            id: 'centro',
            name: 'Sucursal Centro',
            address: '',
            isAll: false,
            active: true,
          ),
        ]),
        branchId: null,
        emptyOptionLabel: 'Todas las sucursales',
        onChanged: (_) {},
        onRetry: () {},
      ),
    ),
  ),
);
