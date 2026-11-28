import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:pirry_ledger_admin/shared/widgets/admin_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';
import 'package:pirry_ledger_admin/features/users/data/user_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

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

  Future<void> _createUser() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? branchId;
    List<BranchOption> branches = [];
    try {
      final raw = await ref.read(apiClientProvider).get('/api/admin/branches');
      branches = (raw as List<dynamic>)
          .map((e) => BranchOption.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
    if (!mounted) return;
    // Branch import
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Nuevo usuario estandar'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: passCtrl,
                decoration: const InputDecoration(labelText: 'Contrasena'),
                obscureText: true,
              ),
              DropdownButton<String>(
                value: branchId,
                hint: const Text('Sucursal'),
                items: branches
                    .map(
                      (b) => DropdownMenuItem(value: b.id, child: Text(b.name)),
                    )
                    .toList(),
                onChanged: (v) => setSt(() => branchId = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (branchId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona una sucursal.')),
        );
      }
      return;
    }
    try {
      await ref
          .read(usersRepositoryProvider)
          .createUser(
            name: nameCtrl.text.trim(),
            email: emailCtrl.text.trim(),
            password: passCtrl.text,
            branchId: branchId!,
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
    List<BranchOption> branches = [];
    try {
      final raw = await ref.read(apiClientProvider).get('/api/admin/branches');
      branches = (raw as List<dynamic>)
          .map((e) => BranchOption.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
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
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forzar restablecimiento'),
        content: Text(
          'Forzar restablecimiento de contrasena para ${user.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createUser,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo usuario'),
      ),
      body: RefreshableBody(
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
                      const SizedBox(height: 12),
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
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemCount: _users.length,
                  itemBuilder: (ctx, i) {
                    final u = _users[i];
                    return _UserCard(
                      user: u,
                      actions: PopupMenuButton<String>(
                        tooltip: 'Acciones de usuario',
                        onSelected: (value) {
                          if (value == 'role') _changeRole(u);
                          if (value == 'toggle') _toggleActive(u);
                          if (value == 'reset') _forceReset(u);
                          if (value == 'unlock') _unlock(u);
                          if (value == 'assign') _assignBranch(u);
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'role',
                            child: Text('Cambiar rol'),
                          ),
                          PopupMenuItem(
                            value: 'toggle',
                            child: Text(u.active ? 'Desactivar' : 'Reactivar'),
                          ),
                          const PopupMenuItem(
                            value: 'reset',
                            child: Text('Forzar restablecimiento'),
                          ),
                          const PopupMenuItem(
                            value: 'unlock',
                            child: Text('Desbloquear'),
                          ),
                          const PopupMenuItem(
                            value: 'assign',
                            child: Text('Asignar sucursal'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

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
    final statusColor = user.active
        ? adminOnSuccessContainer
        : colors.onErrorContainer;
    final role = switch (user.role) {
      'Administrator' => 'Administrador',
      'Standard' => 'Estándar',
      '' => 'Sin rol',
      final role => role,
    };
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(user.createdAtUtc.toLocal());

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.surfaceContainerHigh, colors.primaryContainer],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    child: Icon(
                      user.isAdministrator
                          ? Icons.admin_panel_settings_outlined
                          : Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user.name.isEmpty ? 'Sin nombre' : user.name,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  actions,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.email.isEmpty ? 'Sin correo electrónico' : user.email,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text('Fecha de alta: $date', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(role)),
                    Chip(
                      avatar: Icon(
                        user.active
                            ? Icons.check_circle_outline
                            : Icons.block_rounded,
                        color: statusColor,
                      ),
                      label: Text(user.active ? 'Activo' : 'Inactivo'),
                      labelStyle: TextStyle(color: statusColor),
                      backgroundColor: user.active
                          ? adminSuccessContainer
                          : colors.errorContainer,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BranchOption {
  const BranchOption({required this.id, required this.name});

  factory BranchOption.fromJson(Map<String, dynamic> json) => BranchOption(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
  );

  final String id;
  final String name;
}
