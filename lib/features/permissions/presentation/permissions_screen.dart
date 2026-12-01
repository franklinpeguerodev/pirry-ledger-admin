import '../../notifications/notification_providers.dart';
import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permission_models.dart';
import 'package:pirry_ledger_admin/providers.dart';
import 'package:pirry_ledger_admin/shared/widgets/confirmation_dialog.dart';
import 'package:pirry_ledger_admin/shared/widgets/shell/admin_shell_header.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key, this.invoiceId});

  final String? invoiceId;

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  List<PermissionRequest> _pending = const [];
  List<PermissionRequest> _mine = const [];
  bool _loading = true;
  bool _resolving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _pending.isEmpty && _mine.isEmpty;
      _error = null;
    });
    try {
      final repo = ref.read(permissionsRepositoryProvider);
      final pending = await repo.pending();
      final mine = await repo.mine();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _pending = pending;
        _mine = mine;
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

  Future<void> _approve(PermissionRequest request) async {
    if (_resolving) return;
    setState(() => _resolving = true);
    try {
      if (request.cancellationInvoiceId != null) {
        final confirmed = await showConfirmationDialog(
          context: context,
          title: 'Aprobar anulación',
          content: 'Se anulará la factura ${request.cancellationInvoiceId}.',
          cancelText: 'Volver',
          confirmText: 'Aprobar y anular',
        );
        if (!mounted || confirmed != true) return;
      }
      await ref.read(permissionsRepositoryProvider).approve(request.id);
      if (mounted) {
        ref.invalidate(openSalesProvider);
        ref.invalidate(notificationInboxProvider);
        await _load();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : 'No se pudo aprobar la solicitud.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _reject(PermissionRequest r) async {
    if (_resolving) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController();
        return AlertDialog(
          title: const Text('Rechazar solicitud'),
          content: TextField(
            controller: c,
            decoration: const InputDecoration(labelText: 'Motivo'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Rechazar'),
            ),
          ],
        );
      },
    );
    if (reason == null) return;
    try {
      await ref.read(permissionsRepositoryProvider).reject(r.id, reason);
      if (!mounted) return;
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _create() async {
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController();
        return AlertDialog(
          title: const Text('Crear solicitud de permiso'),
          content: TextField(
            controller: c,
            decoration: const InputDecoration(labelText: 'Permiso solicitado'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await ref.read(permissionsRepositoryProvider).create(name.trim());
      if (!mounted) return;
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Widget _list(List<PermissionRequest> requests, {required bool showActions}) {
    final items = requests
        .where(
          (request) =>
              widget.invoiceId == null ||
              request.cancellationInvoiceId == widget.invoiceId,
        )
        .toList();
    if (items.isEmpty) {
      return RefreshPlaceholder(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              widget.invoiceId == null ? 'Sin solicitudes.' : 'No hay solicitudes para esta factura. El emisor solicita la anulación desde la app de caja.',
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final r = items[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.shield_outlined)),
          title: Text(
            r.cancellationInvoiceId == null
                ? r.requestedPermission
                : 'Anulación de factura',
          ),
          subtitle: Text(
            r.cancellationInvoiceId == null
                ? 'Estado: ${r.state}'
                : 'Factura: ${r.cancellationInvoiceId}\nEstado: ${r.state}',
          ),
          onTap: r.cancellationInvoiceId == null
              ? null
              : () async {
                  await context.push('/invoices/${r.cancellationInvoiceId}');
                  if (mounted) await _load();
                },
          trailing: showActions && r.isPending
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check),
                      tooltip: 'Aprobar solicitud',
                      onPressed: _resolving ? null : () => _approve(r),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      tooltip: 'Rechazar solicitud',
                      onPressed: _resolving ? null : () => _reject(r),
                    ),
                  ],
                )
              : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminShellPage(
      title: widget.invoiceId == null ? 'Permisos' : 'Anulación de factura',
      actions: [
        IconButton(
          icon: const Icon(Icons.bar_chart),
          tooltip: 'Ver reportes de ventas',
          onPressed: () => context.go('/reports'),
        ),
      ],
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: TabBar(
              controller: _tabs,
              tabs: const [
                Tab(text: 'Pendientes'),
                Tab(text: 'Mías'),
              ],
            ),
          ),
          Expanded(
            child: RefreshableBody(
              onRefresh: () async {
                if (!_resolving) await _load();
              },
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
                  : TabBarView(
                      controller: _tabs,
                      children: [
                        _list(_pending, showActions: true),
                        _list(_mine, showActions: false),
                      ],
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.invoiceId != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add_moderator_outlined),
              label: const Text('Nueva solicitud'),
            ),
    );
  }
}
