import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../providers.dart';
import '../../notifications/notification_providers.dart';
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
  bool _saving = false;
  String? _error;
  List<BlockingInvoice> _blockingInvoices = const [];
  String? _blockedDayId;

  void _load({bool keepBlockers = false}) => setState(() {
    _error = null;
    if (!keepBlockers) {
      _blockingInvoices = const [];
      _blockedDayId = null;
    }
    _day = ref.read(businessDaysRepositoryProvider).current(_branchId!);
  });

  Future<void> _change(BusinessDay day) async {
    if (_saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(day.isOpen ? 'Cerrar jornada' : 'Reabrir jornada'),
        content: Text(
          day.isOpen
              ? 'Se guardará el cierre de la jornada ${day.businessDate}.'
              : 'Se reabrirá la jornada ${day.businessDate}. Su cierre anterior seguirá visible como copia informativa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _saving = true;
      _error = null;
      _blockingInvoices = const [];
      _blockedDayId = null;
    });
    try {
      final repository = ref.read(businessDaysRepositoryProvider);
      final updated = day.isOpen
          ? await repository.close(day.branchId, day.id)
          : await repository.reopen(day.branchId, day.id);
      if (!mounted) return;
      setState(() {
        _day = Future.value(updated);
      });
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = notificationError(error);
          if (day.isOpen && error is ClosingBlockedException) {
            _blockingInvoices = error.invoices;
            _blockedDayId = day.id;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refresh() async {
    if (_saving) return;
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
            onPressed: _branchId == null || _saving ? null : _load,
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
                onChanged: _saving
                    ? null
                    : (value) {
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
                      if (_saving)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Actualizando jornada',
                        ),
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
                          FilledButton(
                            onPressed: _saving ? null : () => _change(day),
                            child: Text(
                              day.isOpen ? 'Cerrar jornada' : 'Reabrir jornada',
                            ),
                          ),
                          OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () async {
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
                      if (day.isOpen &&
                          _blockedDayId == day.id &&
                          _blockingInvoices.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Facturas que impiden el cierre',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'La lista corresponde al último intento. Revisa las facturas y vuelve a intentar el cierre.',
                              ),
                              const SizedBox(height: 12),
                              for (final invoice in _blockingInvoices)
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SelectableText(
                                          'Factura: ${invoice.invoiceId}',
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Emisor: ${invoice.issuerName.trim().isEmpty ? invoice.issuerId : invoice.issuerName}',
                                        ),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: TextButton.icon(
                                            key: ValueKey(
                                              'review-${invoice.invoiceId}',
                                            ),
                                            onPressed: _saving
                                                ? null
                                                : () async {
                                                    await context.push(
                                                      Uri(
                                                        pathSegments: [
                                                          '',
                                                          'invoices',
                                                          invoice.invoiceId,
                                                        ],
                                                      ).toString(),
                                                    );
                                                    if (mounted) {
                                                      _load(keepBlockers: true);
                                                    }
                                                  },
                                            icon: const Icon(
                                              Icons.receipt_long_outlined,
                                            ),
                                            label: const Text(
                                              'Revisar factura',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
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
