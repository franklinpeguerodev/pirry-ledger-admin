import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notifications_repository.dart';
import '../notification_providers.dart';
import 'notification_format.dart';

class EmailQueueScreen extends ConsumerStatefulWidget {
  const EmailQueueScreen({super.key});
  @override
  ConsumerState<EmailQueueScreen> createState() => _EmailQueueScreenState();
}

class _EmailQueueScreenState extends ConsumerState<EmailQueueScreen> {
  EmailQueueStatus? _status;
  DateTimeRange? _dates;
  int _offset = 0;
  int _limit = 50;
  late Future<EmailQueuePage> _page;

  @override
  void initState() {
    super.initState();
    _page = _fetch();
  }

  Future<EmailQueuePage> _fetch() {
    final dates = _dates;
    return ref
        .read(notificationsRepositoryProvider)
        .emailQueue(
          EmailQueueQuery(
            status: _status,
            offset: _offset,
            limit: _limit,
            fromUtc: dates == null
                ? null
                : DateTime.utc(
                    dates.start.year,
                    dates.start.month,
                    dates.start.day,
                    4,
                  ),
            toUtc: dates == null
                ? null
                : DateTime.utc(
                    dates.end.year,
                    dates.end.month,
                    dates.end.day + 1,
                    4,
                  ).subtract(const Duration(microseconds: 1)),
          ),
        );
  }

  void _apply(VoidCallback update) => setState(() {
    update();
    _offset = 0;
    _page = _fetch();
  });

  Future<void> _pickDates() async {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    final dates = await showDateRangePicker(
      context: context,
      initialDateRange: _dates,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Fecha de creación del correo',
      saveText: 'Aplicar',
      cancelText: 'Cancelar',
      confirmText: 'Aplicar',
      fieldStartLabelText: 'Desde',
      fieldEndLabelText: 'Hasta',
    );
    if (!mounted || dates == null) return;
    _apply(() => _dates = dates);
  }

  Future<void> _refresh() async {
    setState(() {
      _page = _fetch();
    });
    await waitForRefresh(_page);
  }

  @override
  Widget build(BuildContext context) => RefreshableBody(
    onRefresh: _refresh,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<EmailQueueStatus>(
          initialValue: _status,
          decoration: const InputDecoration(labelText: 'Estado del envío'),
          items: [
            const DropdownMenuItem(
              value: null,
              child: Text('Todos los estados'),
            ),
            for (final status in EmailQueueStatus.values)
              DropdownMenuItem(value: status, child: Text(status.label)),
          ],
          onChanged: (value) => _apply(() => _status = value),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickDates,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(
            _dates == null
                ? 'Todas las fechas'
                : '${_dates!.start.toString().substring(0, 10)} — ${_dates!.end.toString().substring(0, 10)} (RD)',
          ),
        ),
        if (_dates != null)
          TextButton(
            onPressed: () => _apply(() => _dates = null),
            child: const Text('Quitar filtro de fechas'),
          ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _limit,
          decoration: const InputDecoration(labelText: 'Correos por página'),
          items: [
            for (final limit in [25, 50, 100])
              DropdownMenuItem(value: limit, child: Text('$limit')),
          ],
          onChanged: (value) => _apply(() => _limit = value!),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _page = _fetch();
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar envíos'),
          ),
        ),
        FutureBuilder<EmailQueuePage>(
          future: _page,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando envíos',
                ),
              );
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  Text(notificationError(snapshot.error!)),
                  TextButton(
                    onPressed: () => setState(() {
                      _page = _fetch();
                    }),
                    child: const Text('Reintentar'),
                  ),
                ],
              );
            }
            final page = snapshot.requireData;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Página ${_offset ~/ _limit + 1} · ${page.total} correos'),
                if (page.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text('Sin correos para estos filtros.'),
                  ),
                for (final email in page.items)
                  Card(
                    child: ExpansionTile(
                      key: ValueKey(email.id),
                      title: Text(email.subject),
                      subtitle: Text(
                        '${EmailQueueStatus.labelFor(email.status)} · ${email.recipient}',
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Intentos: ${email.attempts}'),
                        Text('Creado: ${notificationDate(email.createdAtUtc)}'),
                        if (email.lastAttemptAtUtc != null)
                          Text(
                            'Último intento: ${notificationDate(email.lastAttemptAtUtc!)}',
                          ),
                        if (email.statusChangedAtUtc != null)
                          Text(
                            'Cambio de estado: ${notificationDate(email.statusChangedAtUtc!)}',
                          ),
                        if (email.sentAtUtc != null)
                          Text(
                            'Enviado: ${notificationDate(email.sentAtUtc!)}',
                          ),
                        if (email.lastError != null)
                          Text('Último error: ${email.lastError}'),
                      ],
                    ),
                  ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _offset == 0
                          ? null
                          : () => setState(() {
                              _offset = (_offset - _limit).clamp(0, _offset);
                              _page = _fetch();
                            }),
                      child: const Text('Anterior'),
                    ),
                    TextButton(
                      onPressed: _offset + _limit >= page.total
                          ? null
                          : () => setState(() {
                              _offset += _limit;
                              _page = _fetch();
                            }),
                      child: const Text('Siguiente'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
