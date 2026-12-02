import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_admin/shared/widgets/confirmation_dialog.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell_header.dart';

import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/features/users/data/user_models.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/core/widgets/app_card.dart';
import 'package:pirry_ledger_admin/core/widgets/status_chip.dart';
import 'package:pirry_ledger_admin/core/theme/app_tokens.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  List<ListedUser> _users = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _users.isEmpty;
      _error = null;
    });
    try {
      final list = await ref.read(usersRepositoryProvider).list();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar la lista.';
        _loading = false;
      });
    }
  }

  Future<void> _changeRole(ListedUser user) async {
    final newRole = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Cambiar rol'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'Administrator'),
            child: const Text('Administrator'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'Standard'),
            child: const Text('Standard'),
          ),
        ],
      ),
    );
    if (newRole == null || newRole == user.role) return;
    try {
      await ref.read(usersRepositoryProvider).changeRole(user.id, newRole);
      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (user.email == auth.email) {
        await ref.read(authControllerProvider.notifier).logout();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tu rol cambio. Inicia sesion de nuevo.'),
            ),
          );
        }
        return;
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _toggleActive(ListedUser user) async {
    try {
      if (user.active) {
        await ref.read(usersRepositoryProvider).deactivate(user.id);
      } else {
        await ref.read(usersRepositoryProvider).reactivate(user.id);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _showUserActions(ListedUser user) async {
    final action = await showModalBottomSheet<_UserAction>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: true,
      enableDrag: true,
      showDragHandle: false,
      barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .64),
      backgroundColor: AppColors.surfaceHigh,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (sheetContext) => _UserActionsSheet(
        user: user,
        onSelected: (value) => Navigator.of(sheetContext).pop(value),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _UserAction.changeRole:
        await _changeRole(user);
      case _UserAction.forceReset:
        await _forceReset(user);
      case _UserAction.unlock:
        await _unlock(user);
      case _UserAction.assignBranch:
        await _assignBranch(user);
      case _UserAction.toggleActive:
        await _toggleActive(user);
    }
  }

  Future<List<Branch>> _loadBranchOptions() async {
    try {
      return await ref.read(branchesRepositoryProvider).list();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _createUser() async {
    final branches = await _loadBranchOptions();
    if (!mounted) return;
    final form = await showModalBottomSheet<_NewUserFormData>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: true,
      enableDrag: true,
      showDragHandle: false,
      barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .64),
      backgroundColor: AppColors.surfaceHigh,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (sheetContext) => _CreateUserSheet(
        branches: branches,
        onCancel: () => Navigator.of(sheetContext).pop(),
        onCreate: (form) => Navigator.of(sheetContext).pop(form),
      ),
    );
    if (!mounted || form == null) return;
    final branchId = form.branchId;
    if (branchId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selecciona una sucursal.')));
      return;
    }
    try {
      await ref
          .read(usersRepositoryProvider)
          .createUser(
            name: form.name.trim(),
            email: form.email.trim(),
            password: form.password,
            branchId: branchId,
          );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _unlock(ListedUser user) async {
    try {
      await ref.read(usersRepositoryProvider).unlock(user.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Usuario desbloqueado.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _assignBranch(ListedUser user) async {
    final branches = await _loadBranchOptions();
    if (!mounted) return;
    String? selected;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Asignar sucursal'),
          content: DropdownButton<String>(
            value: selected,
            items: branches
                .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                .toList(),
            onChanged: (v) => setSt(() => selected = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || selected == null) return;
    try {
      await ref.read(usersRepositoryProvider).assignBranch(user.id, selected!);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sucursal asignada.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _forceReset(ListedUser user) async {
    final confirm = await showConfirmationDialog(
      context: context,
      title: 'Forzar restablecimiento',
      content: 'Forzar restablecimiento de contrasena para ${user.name}?',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (confirm != true) return;
    try {
      await ref.read(usersRepositoryProvider).forceReset(user.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restablecimiento forzado.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = !_loading && _error == null
        ? _usersSummaryLabel(_users)
        : null;
    final onBack =
        AdminShellHeaderScope.backActionOf(context) ??
        () => Navigator.of(context).maybePop();
    return AdminShellPage(
      title: 'Usuarios',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createUser,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo usuario'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSize.screenContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.sm,
                  AppSpace.screen,
                  AppSpace.md,
                ),
                child: _UsersHeading(summary: summary, onBack: onBack),
              ),
              Expanded(
                child: RefreshableBody(
                  onRefresh: _load,
                  child: _loading
                      ? const RefreshPlaceholder(
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : _error != null
                      ? RefreshPlaceholder(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!),
                                const SizedBox(height: AppSpace.sm),
                                FilledButton(
                                  onPressed: _load,
                                  child: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _users.isEmpty
                      ? const RefreshPlaceholder(
                          child: Center(child: Text('Sin usuarios.')),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.screen,
                            AppSpace.xs,
                            AppSpace.screen,
                            88,
                          ),
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpace.sm),
                          itemCount: _users.length,
                          itemBuilder: (ctx, i) {
                            final user = _users[i];
                            return _UserCard(
                              user: user,
                              actions: IconButton(
                                tooltip: 'Acciones de usuario',
                                onPressed: () => _showUserActions(user),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.surfaceHigh,
                                  minimumSize: const Size.square(
                                    AppSize.touchTarget,
                                  ),
                                  shape: const CircleBorder(),
                                ),
                                icon: const Icon(Icons.more_vert_rounded),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UsersHeading extends StatelessWidget {
  const _UsersHeading({required this.summary, required this.onBack});

  final String? summary;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.sm,
    children: [
      IconButton.filledTonal(
        key: const Key('backToMainMenu'),
        tooltip: 'Volver',
        onPressed: onBack,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size.square(AppSize.touchTarget),
        ),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: const Text('Usuarios', style: AppType.screenTitle),
            ),
            if (summary case final value?)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.xxs),
                child: Text(
                  value,
                  style: AppType.body.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

String _usersSummaryLabel(List<ListedUser> users) {
  final activeCount = users.where((user) => user.active).length;
  final totalLabel = users.length == 1 ? 'usuario' : 'usuarios';
  final activeLabel = activeCount == 1 ? 'activo' : 'activos';
  return '${users.length} $totalLabel · $activeCount $activeLabel';
}

class _NewUserFormData {
  const _NewUserFormData({
    required this.name,
    required this.email,
    required this.password,
    required this.branchId,
  });

  final String name;
  final String email;
  final String password;
  final String? branchId;
}

class _CreateUserSheet extends StatefulWidget {
  const _CreateUserSheet({
    required this.branches,
    required this.onCancel,
    required this.onCreate,
  });

  final List<Branch> branches;
  final VoidCallback onCancel;
  final ValueChanged<_NewUserFormData> onCreate;

  @override
  State<_CreateUserSheet> createState() => _CreateUserSheetState();
}

class _CreateUserSheetState extends State<_CreateUserSheet> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _branchId;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() => widget.onCreate(
    _NewUserFormData(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      branchId: _branchId,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        duration: reduceMotion
            ? AppMotion.disabled
            : const Duration(milliseconds: 180),
        curve: AppMotion.easing,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              0,
              AppSpace.screen,
              AppSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.xs,
              children: [
                Center(
                  child: Container(
                    width: AppSpace.xl + AppSpace.xs,
                    height: AppSpace.xxs,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceHighest,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
                Row(
                  spacing: AppSpace.sm,
                  children: [
                    const CircleAvatar(
                      radius: AppSize.touchTarget / 2,
                      backgroundColor: AppColors.surfaceHighest,
                      foregroundColor: AppColors.primary,
                      child: Icon(Icons.person_add_alt_1_rounded),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Nuevo usuario estándar',
                          style: AppType.title.copyWith(
                            fontSize:
                                (AppType.section.fontSize ?? AppType.bodySize) +
                                AppSpace.xxs,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.sm,
                  children: [
                    _LabeledUserInput(
                      label: 'NOMBRE',
                      child: TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        style: AppType.body,
                        decoration: _newUserInputDecoration('Nombre'),
                      ),
                    ),
                    _LabeledUserInput(
                      label: 'EMAIL',
                      child: TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        style: AppType.body,
                        decoration: _newUserInputDecoration('Email'),
                      ),
                    ),
                    _LabeledUserInput(
                      label: 'CONTRASEÑA',
                      child: TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        style: AppType.body,
                        decoration: _newUserInputDecoration('Contraseña')
                            .copyWith(
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Mostrar contraseña'
                                    : 'Ocultar contraseña',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                      ),
                    ),
                    _LabeledUserInput(
                      label: 'SUCURSAL',
                      child: DropdownButtonFormField<String>(
                        initialValue: _branchId,
                        isExpanded: true,
                        hint: const Text('Seleccionar sucursal'),
                        style: AppType.body.copyWith(
                          color: AppColors.onSurface,
                        ),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        decoration: _newUserInputDecoration('').copyWith(
                          prefixIcon: const Icon(
                            Icons.store_outlined,
                            color: AppColors.primary,
                          ),
                          contentPadding: const EdgeInsetsDirectional.only(
                            end: AppSpace.md,
                          ),
                        ),
                        items: widget.branches
                            .map(
                              (branch) => DropdownMenuItem(
                                value: branch.id,
                                child: Text(branch.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _branchId = value),
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: AppSpace.sm,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextButton(
                        onPressed: widget.onCancel,
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.surfaceHighest,
                          foregroundColor: AppColors.onSurface,
                          minimumSize: const Size(
                            AppSize.touchTarget,
                            AppSize.primaryButton,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: AppType.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            AppSize.touchTarget,
                            AppSize.primaryButton,
                          ),
                          textStyle: AppType.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Crear'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LabeledUserInput extends StatelessWidget {
  const _LabeledUserInput({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.xxs,
    children: [
      Text(
        label,
        style: AppType.body.copyWith(
          color: AppColors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
      child,
    ],
  );
}

InputDecoration _newUserInputDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: AppType.body.copyWith(
    color: AppColors.onSurfaceVariant,
    fontWeight: FontWeight.w500,
  ),
  filled: true,
  fillColor: AppColors.surfaceHighest,
  constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
  contentPadding: const EdgeInsets.symmetric(
    horizontal: AppSpace.lg,
    vertical: AppSpace.xs,
  ),
  border: const OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    borderSide: BorderSide.none,
  ),
  enabledBorder: const OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    borderSide: BorderSide.none,
  ),
  focusedBorder: const OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
    borderSide: BorderSide(color: AppColors.primary, width: 2),
  ),
);

@Preview(name: 'Crear usuario estándar', size: Size(390, 900))
Widget createUserSheetPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    backgroundColor: AppColors.surfaceHigh,
    body: _CreateUserSheet(
      branches: const [
        Branch(
          id: 'preview',
          name: 'Sucursal principal',
          address: '',
          isAll: false,
          active: true,
        ),
      ],
      onCancel: () {},
      onCreate: (_) {},
    ),
  ),
);

enum _UserAction { changeRole, forceReset, unlock, assignBranch, toggleActive }

class _UserActionsSheet extends StatelessWidget {
  const _UserActionsSheet({required this.user, required this.onSelected});

  final ListedUser user;
  final ValueChanged<_UserAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = user.name.isEmpty ? 'Sin nombre' : user.name;
    final isAdministrator = user.isAdministrator;
    final toggleColor = user.active ? AppColors.danger : AppColors.success;
    final toggleBackground = Color.alphaBlend(
      toggleColor.withValues(alpha: .16),
      AppColors.surfaceHigh,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.sm,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppSpace.xl + AppSpace.xs,
                  height: AppSpace.xxs,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceHighest,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  CircleAvatar(
                    radius: AppSize.touchTarget / 2,
                    backgroundColor: AppColors.surfaceHighest,
                    foregroundColor: AppColors.primary,
                    child: Icon(
                      isAdministrator
                          ? Icons.admin_panel_settings_outlined
                          : Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.title,
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          _userRoleLabel(user.role),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              _UserActionTile(
                icon: Icons.swap_horiz_rounded,
                label: 'Cambiar rol',
                action: _UserAction.changeRole,
                onSelected: onSelected,
              ),
              const SizedBox(height: AppSpace.xxs),
              _UserActionTile(
                icon: Icons.key_rounded,
                label: 'Forzar restablecimiento',
                action: _UserAction.forceReset,
                onSelected: onSelected,
              ),
              const SizedBox(height: AppSpace.xxs),
              _UserActionTile(
                icon: Icons.lock_open_rounded,
                label: 'Desbloquear',
                action: _UserAction.unlock,
                onSelected: onSelected,
              ),
              const SizedBox(height: AppSpace.xxs),
              _UserActionTile(
                icon: Icons.store_outlined,
                label: 'Asignar sucursal',
                action: _UserAction.assignBranch,
                onSelected: onSelected,
              ),
              const SizedBox(height: AppSpace.xxs),
              _UserActionTile(
                icon: Icons.power_settings_new_rounded,
                label: user.active ? 'Desactivar' : 'Reactivar',
                action: _UserAction.toggleActive,
                foregroundColor: toggleColor,
                labelColor: toggleColor,
                iconBackgroundColor: toggleBackground,
                onSelected: onSelected,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserActionTile extends StatelessWidget {
  const _UserActionTile({
    required this.icon,
    required this.label,
    required this.action,
    required this.onSelected,
    this.foregroundColor = AppColors.primary,
    this.labelColor = AppColors.onSurface,
    this.iconBackgroundColor = AppColors.surfaceHighest,
  });

  final IconData icon;
  final String label;
  final _UserAction action;
  final ValueChanged<_UserAction> onSelected;
  final Color foregroundColor;
  final Color labelColor;
  final Color iconBackgroundColor;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.clear,
    child: InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
      onTap: () => onSelected(action),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSize.touchTarget + AppSpace.xs,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.xxs),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: AppSize.touchTarget,
                  child: Icon(icon, color: foregroundColor),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: labelColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

@Preview(name: 'Acciones de usuario', size: Size(360, 640))
Widget userActionsPreview() => Theme(
  data: adminTheme(),
  child: Material(
    color: AppColors.surfaceHigh,
    child: _UserActionsSheet(
      user: ListedUser(
        id: 'preview',
        name: 'Junior Pujol',
        email: 'junior@example.com',
        role: 'Standard',
        active: true,
        createdAtUtc: DateTime.utc(2026, 11, 30),
      ),
      onSelected: (_) {},
    ),
  ),
);

@Preview(name: 'Tarjeta de usuario', size: Size(320, 245))
Widget userCardPreview() => Theme(
  data: adminTheme(),
  child: Material(
    child: _UserCard(
      user: ListedUser(
        id: 'preview',
        name: 'María Fernanda Rodríguez',
        email: 'maria.fernanda.rodriguez@example.com',
        role: 'Administrator',
        active: true,
        createdAtUtc: DateTime.utc(2025, 4, 21, 12),
      ),
      actions: const Icon(Icons.more_vert),
    ),
  ),
);

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.actions});

  final ListedUser user;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isAdministrator = user.isAdministrator;
    final role = _userRoleLabel(user.role);
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(user.createdAtUtc.toLocal());

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: AppSize.shortcutIconBackground / 2,
                backgroundColor: isAdministrator
                    ? AppColors.primaryContainer
                    : colors.surfaceContainerHigh,
                foregroundColor: isAdministrator
                    ? AppColors.primary
                    : colors.onSurface,
                child: Icon(
                  isAdministrator
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name.isEmpty ? 'Sin nombre' : user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      user.email.isEmpty
                          ? 'Sin correo electrónico'
                          : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              actions,
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              _UserRoleBadge(label: role, administrator: isAdministrator),
              StatusChip(
                label: user.active ? 'Activo' : 'Inactivo',
                tone: user.active
                    ? AppStatusTone.success
                    : AppStatusTone.danger,
                icon: user.active ? Icons.check_rounded : Icons.block_rounded,
              ),
              Text(
                'Creación $date',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _userRoleLabel(String role) => switch (role) {
  'Administrator' => 'Administrador',
  'Standard' => 'Estándar',
  '' => 'Sin rol',
  final role => role,
};

class _UserRoleBadge extends StatelessWidget {
  const _UserRoleBadge({required this.label, required this.administrator});

  final String label;
  final bool administrator;

  @override
  Widget build(BuildContext context) {
    final foreground = administrator
        ? AppColors.primary
        : AppColors.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: administrator
            ? AppColors.primaryContainer
            : AppColors.surfaceHigh,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
