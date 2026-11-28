import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../providers.dart';
import '../../notifications/presentation/notification_format.dart';
import '../../reports/data/report_result.dart';
import '../../reports/presentation/report_result_view.dart';
import '../data/business_days_repository.dart';

class BusinessDaysScreen extends ConsumerStatefulWidget {
  const BusinessDaysScreen({super.key});
  @override
  ConsumerState<BusinessDaysScreen> createState() => _BusinessDaysScreenState();
}

class _BusinessDaysScreenState extends ConsumerState<BusinessDaysScreen> {
  String? _branchId;
  Future<BusinessDay?>? _day;
  String? _error;

  void _load() => setState(() {
    _error = null;
    _day = ref.read(businessDaysRepositoryProvider).current(_branchId!);
  });

  Future<void> _refresh() async {
    ref.invalidate(reportBranchesProvider);
    if (_branchId != null) _load();
    await Future.wait<void>([
      if (_branchId != null) waitForRefresh(_day!),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jornadas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar jornada',
            onPressed: _branchId == null ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshableBody(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            branches.when(
              data: (items) => DropdownButtonFormField<String>(
                initialValue: _branchId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Sucursal'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Seleccionar sucursal'),
                  ),
                  for (final branch in items.where((branch) => !branch.isAll))
                    DropdownMenuItem(
                      value: branch.id,
                      child: Text(branch.name),
                    ),
                ],
                onChanged: (value) {
                        setState(() => _branchId = value);
                        if (value == null) {
                          setState(() => _day = null);
                        } else {
                          _load();
                        }
                      },
              ),
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => TextButton(
                onPressed: () => ref.invalidate(reportBranchesProvider),
                child: const Text('Reintentar carga de sucursales'),
              ),
            ),
            const SizedBox(height: 20),
            if (_day == null)
              const Text('Selecciona una sucursal para consultar su jornada.'),
            if (_day != null)
              FutureBuilder<BusinessDay?>(
                future: _day,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        Text(notificationError(snapshot.error!)),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    );
                  }
                  final day = snapshot.data;
                  if (day == null) {
                    return const Text(
                      'Esta sucursal todavía no tiene una jornada. Se abrirá al emitir su primera factura desde caja.',
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        day.businessDate,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        day.isReopened
                            ? 'Jornada reabierta'
                            : day.isOpen
                            ? 'Jornada abierta'
                            : 'Jornada cerrada',
                      ),
                      const SizedBox(height: 12),
                      Text('Abierta: ${notificationDate(day.openedAtUtc)}'),
                      Text(
                        'Límite de emisión: ${notificationDate(day.issueDeadlineUtc)}',
                      ),
                      if (day.lastClosedAtUtc != null)
                        Text(
                          'Último cierre: ${notificationDate(day.lastClosedAtUtc!)}',
                        ),
                      if (day.lastClosedByUserId != null)
                        SelectableText(
                          'Cerrada por: ${day.lastClosedByUserId}',
                        ),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () async {
                                    await context.push(
                                      Uri(
                                        path: '/invoices',
                                        queryParameters: {
                                          'businessDayId': day.id,
                                          'branchId': day.branchId,
                                        },
                                      ).toString(),
                                    );
                                    if (mounted) _load();
                                  },
                            child: const Text('Ver facturas de la jornada'),
                          ),
                        ],
                      ),
                      if (day.closing != null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Copia guardada del último cierre',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                if (day.isReopened)
                                  const Text(
                                    'Copia informativa de jornada reabierta.',
                                  ),
                                ReportFigures(
                                  values: reportValues(day.closing!),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
