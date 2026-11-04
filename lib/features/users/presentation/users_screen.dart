import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(usersRepositoryProvider).list();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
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
            const SnackBar(content: Text('Tu rol cambio. Inicia sesion de nuevo.')),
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

  Future<void> _forceReset(ListedUser user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forzar restablecimiento'),
        content: Text('Forzar restablecimiento de contrasena para ${user.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(usersRepositoryProvider).forceReset(user.id);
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
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [
          IconButton(
            icon: const Icon(Icons.assignment),
            tooltip: 'Permisos',
            onPressed: () => context.push('/permissions'),
          ),
          IconButton(
            icon: const Icon(Icons.inventory_2),
            tooltip: 'Productos',
            onPressed: () => context.push('/products'),
          ),
          IconButton(
            icon: const Icon(Icons.store),
            tooltip: 'Sucursales',
            onPressed: () => context.push('/branches'),
          ),
          IconButton(
            icon: const Icon(Icons.lock_reset),
            tooltip: 'Cambiar mi contrasena',
            onPressed: () => context.push('/change-password'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesion',
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _users.isEmpty
                  ? const Center(child: Text('Sin usuarios.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        itemCount: _users.length,
                        itemBuilder: (ctx, i) {
                          final u = _users[i];
                          return ListTile(
                            title: Text(u.name),
                            subtitle: Text('${u.email} - ${u.role}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  u.active ? Icons.check_circle : Icons.block,
                                  color: u.active ? Colors.green : Colors.red,
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'role') _changeRole(u);
                                    if (value == 'toggle') _toggleActive(u);
                                    if (value == 'reset') _forceReset(u);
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
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}