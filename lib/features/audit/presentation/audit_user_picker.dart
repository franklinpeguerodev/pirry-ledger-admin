import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/admin_theme.dart';
import '../../users/data/user_models.dart';

class AuditUserPicker extends StatefulWidget {
  const AuditUserPicker({required this.loadUsers, super.key});

  final Future<List<ListedUser>> Function() loadUsers;

  @override
  State<AuditUserPicker> createState() => _AuditUserPickerState();
}

class _AuditUserPickerState extends State<AuditUserPicker> {
  late Future<List<ListedUser>> _users;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _users = widget.loadUsers();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = math
          .min(constraints.maxHeight, AppSize.auditUserPickerMaxHeight)
          .toDouble();
      return Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSize.auditUserPickerMaxWidth,
          ),
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: AppSpace.sm,
                  children: [
                    const Expanded(
                      child: Text('Filtrar por usuario', style: AppType.title),
                    ),
                    IconButton.filledTonal(
                      key: const Key('audit-user-picker-close'),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Cerrar',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.onSurface,
                        minimumSize: const Size.square(AppSize.touchTarget),
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Material(
                  color: AppColors.surfaceHighest,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    height: AppSize.auditUserSearchFieldHeight,
                    child: TextField(
                      key: const Key('audit-user-search-field'),
                      onChanged: (text) =>
                          setState(() => _query = text.trim().toLowerCase()),
                      textInputAction: TextInputAction.search,
                      style: AppType.section,
                      decoration: InputDecoration(
                        filled: false,
                        hintText: 'Nombre o correo',
                        hintStyle: AppType.section.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: AppSpace.screen,
                            end: AppSpace.xs,
                          ),
                          child: Icon(
                            Icons.search_rounded,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth:
                              AppSpace.screen + AppSize.icon + AppSpace.xs,
                          minHeight: AppSize.touchTarget,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: AppSpace.md,
                        ),
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Expanded(
                  child: FutureBuilder<List<ListedUser>>(
                    future: _users,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Cargando usuarios',
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return ListView(
                          children: [
                            const Text(
                              'No se pudo cargar la lista de usuarios.',
                              textAlign: TextAlign.center,
                            ),
                            Align(
                              alignment: Alignment.center,
                              child: TextButton(
                                onPressed: () =>
                                    setState(() => _users = widget.loadUsers()),
                                child: const Text('Reintentar'),
                              ),
                            ),
                          ],
                        );
                      }
                      final matches = snapshot.requireData
                          .where(
                            (user) =>
                                user.name.toLowerCase().contains(_query) ||
                                user.email.toLowerCase().contains(_query),
                          )
                          .toList();
                      if (matches.isEmpty) {
                        return const Center(
                          child: Text(
                            'No hay usuarios que coincidan.',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      return ListView.separated(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.zero,
                        itemCount: matches.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpace.xs),
                        itemBuilder: (context, index) =>
                            _userTile(context, matches[index]),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _userTile(BuildContext context, ListedUser user) {
    final name = user.name.isEmpty ? user.email : user.name;
    final isAdministrator = user.role == 'Administrator';
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
      ),
      child: InkWell(
        key: ValueKey('audit-user-${user.id}'),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        onTap: () => Navigator.of(context).pop(user),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.sm,
          ),
          child: Row(
            spacing: AppSpace.md,
            children: [
              Container(
                width: AppSize.touchTarget,
                height: AppSize.touchTarget,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceHighest,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  isAdministrator
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline_rounded,
                  color: AppColors.primary,
                  size: AppSize.icon,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.section.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (user.name.isNotEmpty)
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@Preview(name: 'Búsqueda de usuarios en auditoría', size: Size(390, 844))
Widget auditUserPickerPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: AuditUserPicker(
      loadUsers: () async => [
        ListedUser(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Ana Pérez',
          email: 'ana@example.com',
          role: 'Standard',
          active: true,
          createdAtUtc: DateTime.utc(2026, 11, 30),
        ),
      ],
    ),
  ),
);
