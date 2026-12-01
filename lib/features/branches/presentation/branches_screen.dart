import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell_header.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/branches/data/branch_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

class BranchesScreen extends ConsumerStatefulWidget {
  const BranchesScreen({super.key});

  @override
  ConsumerState<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends ConsumerState<BranchesScreen> {
  List<Branch> _branches = const [];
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
      _loading = _branches.isEmpty;
      _error = null;
    });
    try {
      final list = await ref.read(branchesRepositoryProvider).list();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _branches = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nueva sucursal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: addrCtrl,
              decoration: const InputDecoration(labelText: 'Direccion'),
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
    );
    if (ok != true) return;
    try {
      await ref
          .read(branchesRepositoryProvider)
          .create(name: nameCtrl.text.trim(), address: addrCtrl.text.trim());
      ref.invalidate(reportBranchesProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _toggle(Branch b) async {
    try {
      await ref
          .read(branchesRepositoryProvider)
          .update(
            id: b.id,
            name: b.name,
            address: b.address,
            active: !b.active,
          );
      ref.invalidate(reportBranchesProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShellPage(
      title: 'Sucursales',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Nueva sucursal'),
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
            : _branches.isEmpty
            ? const RefreshPlaceholder(
                child: Center(child: Text('Sin sucursales.')),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemCount: _branches.length,
                itemBuilder: (ctx, i) {
                  final b = _branches[i];
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.storefront_outlined),
                    ),
                    title: Text(b.name),
                    subtitle: Text(b.address),
                    trailing: Icon(
                      b.active ? Icons.check_circle : Icons.block,
                      color: b.active
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.error,
                    ),
                    onTap: () => _toggle(b),
                  );
                },
              ),
      ),
    );
  }
}
