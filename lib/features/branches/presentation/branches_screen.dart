import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../providers.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../data/branch_models.dart';
import 'widgets/branch_form_dialog.dart';
import 'widgets/branches_view.dart';

class BranchesScreen extends ConsumerStatefulWidget {
  const BranchesScreen({super.key});

  @override
  ConsumerState<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends ConsumerState<BranchesScreen> {
  List<Branch> _branches = const [];
  bool _hasLoaded = false;
  bool _loading = true;
  String? _error;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(branchesRepositoryProvider).list();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _branches = list.where((branch) => !branch.isAll).toList();
        _hasLoaded = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'No se pudieron cargar las sucursales.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm([Branch? branch]) async {
    final repository = ref.read(branchesRepositoryProvider);
    final saved = await showDialog<Branch>(
      context: context,
      barrierDismissible: false,
      builder: (context) => BranchFormDialog(
        branch: branch,
        onSave: (name, address, active) => branch == null
            ? repository.create(name: name, address: address)
            : repository.update(
                id: branch.id,
                name: name,
                address: address,
                active: active,
              ),
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      _branches = [
        for (final current in _branches)
          if (current.id == saved.id) saved else current,
        if (!_branches.any((current) => current.id == saved.id)) saved,
      ];
      _hasLoaded = true;
    });
    ref.invalidate(reportBranchesProvider);
    await _load();
  }

  @override
  Widget build(BuildContext context) => BranchesView(
    branches: _branches,
    hasLoaded: _hasLoaded,
    loading: _loading,
    error: _error,
    onRefresh: _load,
    onCreate: _openForm,
    onEdit: _openForm,
    onBack:
        AdminShellHeaderScope.backActionOf(context) ??
        () => Navigator.of(context).maybePop(),
  );
}
