import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../providers.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../users/data/user_models.dart';
import '../data/audit_models.dart';
import '../data/audit_repository.dart';
import 'audit_entry_card.dart';
import 'audit_user_picker.dart';

class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  static const AuditFilters _noFilters = (
    actorId: null,
    entity: null,
    from: null,
    to: null,
  );

  final _form = GlobalKey<FormState>();
  ListedUser? _actor;
  AuditEntity? _entity;
  DateTime? _from;
  DateTime? _to;
  AuditFilters _filters = _noFilters;
  int _offset = 0;
  late Future<AuditPage> _page;

  @override
  void initState() {
    super.initState();
    _page = _fetch();
  }

  Future<AuditPage> _fetch() => ref
      .read(auditRepositoryProvider)
      .list(filters: _filters, offset: _offset);

  void _goTo(int offset) => setState(() {
    _offset = offset;
    _page = _fetch();
  });

  void _apply() {
    FocusScope.of(context).unfocus();
    _filters = (actorId: _actor?.id, entity: _entity, from: _from, to: _to);
    _goTo(0);
  }

  void _clear() {
    FocusScope.of(context).unfocus();
    _form.currentState!.reset();
    _actor = null;
    _entity = null;
    _from = null;
    _to = null;
    _filters = _noFilters;
    _goTo(0);
  }

  Future<void> _pickActor() async {
    final repository = ref.read(usersRepositoryProvider);
    final actor = await showDialog<ListedUser>(
      context: context,
      builder: (context) => AuditUserPicker(loadUsers: repository.list),
    );
    if (mounted && actor != null) setState(() => _actor = actor);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? (_from ?? _to) : (_to ?? _from),
      firstDate: isStart ? DateTime(1900) : (_from ?? DateTime(1900)),
      lastDate: isStart
          ? (_to ?? DateTime(9999, 12, 30))
          : DateTime(9999, 12, 30),
      helpText: isStart ? 'Fecha inicial' : 'Fecha final',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      fieldLabelText: isStart ? 'Desde' : 'Hasta',
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (isStart) {
        _from = selected;
      } else {
        _to = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: RefreshableBody(
        onRefresh: () {
          _goTo(0);
          return waitForRefresh(_page);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Auditoría',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Card.filled(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final fieldWidth = width >= 560
                          ? (width - 12) / 2
                          : width;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: fieldWidth,
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _pickActor,
                                    icon: const Icon(
                                      Icons.person_search_outlined,
                                    ),
                                    label: Text(
                                      switch (_actor) {
                                        null => 'Buscar usuario',
                                        final user =>
                                          user.name.isEmpty
                                              ? user.email
                                              : user.name,
                                      },
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                if (_actor != null)
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _actor = null),
                                    tooltip: 'Quitar filtro de usuario',
                                    icon: const Icon(Icons.clear_rounded),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<AuditEntity>(
                              decoration: const InputDecoration(
                                labelText: 'Entidad',
                              ),
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  child: Text('Todas las entidades'),
                                ),
                                for (final entity in AuditEntity.values)
                                  DropdownMenuItem(
                                    value: entity,
                                    child: Text(entity.label),
                                  ),
                              ],
                              onChanged: (entity) => _entity = entity,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickDate(isStart: true),
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(
                              _from == null
                                  ? 'Desde'
                                  : 'Desde ${auditDate(_from!)}',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickDate(isStart: false),
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(
                              _to == null
                                  ? 'Hasta'
                                  : 'Hasta ${auditDate(_to!)}',
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: Wrap(
                              spacing: 12,
                              children: [
                                FilledButton(
                                  onPressed: _apply,
                                  child: const Text('Consultar'),
                                ),
                                TextButton(
                                  onPressed: _clear,
                                  child: const Text('Limpiar filtros'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<AuditPage>(
              future: _page,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando auditoría',
                    ),
                  );
                }
                final next = snapshot.data?.nextOffset;
                final error = snapshot.error;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_offset > 0 || next != null)
                      Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Página ${_offset ~/ AuditRepository.pageSize + 1}',
                          ),
                          TextButton(
                            onPressed: _offset == 0
                                ? null
                                : () =>
                                      _goTo(_offset - AuditRepository.pageSize),
                            child: const Text('Anterior'),
                          ),
                          TextButton(
                            onPressed: next == null ? null : () => _goTo(next),
                            child: const Text('Siguiente'),
                          ),
                        ],
                      ),
                    if (error != null) ...[
                      Text(
                        error is ApiException
                            ? error.message
                            : 'No se pudo consultar el historial.',
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => _goTo(_offset),
                          child: const Text('Reintentar'),
                        ),
                      ),
                    ] else if (snapshot.requireData.entries.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('No hay registros para esta consulta.'),
                      )
                    else
                      for (final entry in snapshot.requireData.entries)
                        AuditEntryCard(key: ValueKey(entry.id), entry: entry),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
