import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../shared/widgets/admin_theme.dart';
import '../data/audit_models.dart';

class AuditEntryCard extends StatelessWidget {
  const AuditEntryCard({required this.entry, super.key});
  final AuditEntry entry;

  String get _action => switch (entry.action) {
    'PermissionApproved' => 'Solicitud aprobada',
    'PermissionRejected' => 'Solicitud rechazada',
    'DocumentUploaded' => 'Documento subido',
    'DocumentDeleted' => 'Documento eliminado',
    'UserRoleChanged' => 'Rol cambiado',
    'UserDeactivated' => 'Usuario desactivado',
    'UserReactivated' => 'Usuario reactivado',
    'PasswordResetForced' => 'Restablecimiento forzado',
    'PasswordResetCompleted' => 'Contraseña restablecida',
    _ => entry.action,
  };

  String get _timestamp =>
      '${entry.occurredAtUtc.toIso8601String().substring(0, 19).replaceFirst('T', ' ')} UTC';

  @override
  Widget build(BuildContext context) {
    final entity = AuditEntity.labelFor(entry.entity);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.history_rounded),
        title: Text(_action),
        subtitle: Text('$entity · $_timestamp'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            constraints: const BoxConstraints(maxWidth: 760),
            title: Text(_action),
            scrollable: true,
            content: SizedBox(
              width: 700,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    'Fecha y hora: $_timestamp\n'
                    'Usuario que actuó: ${entry.actorId}\n'
                    'Entidad: $entity\n'
                    'ID de la entidad: ${entry.entityId}\n'
                    'ID del registro: ${entry.id}',
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final (label, value) in [
                            ('Valor anterior', entry.beforeValue),
                            ('Valor nuevo', entry.afterValue),
                          ])
                            SizedBox(
                              width: width >= 500 ? (width - 12) / 2 : width,
                              child: Card.filled(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      const SizedBox(height: 8),
                                      SelectableText(
                                        value == null
                                            ? 'Sin valor'
                                            : const JsonEncoder.withIndent('  ')
                                                  .convert(value),
                                      ),
                                    ],
                                  ),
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
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@Preview(name: 'Detalle de auditoría en teléfono', size: Size(390, 844))
@Preview(name: 'Detalle de auditoría en tablet', size: Size(1024, 768))
Widget auditEntryPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: AuditEntryCard(
        entry: AuditEntry(
          id: '11111111-1111-4111-8111-111111111111',
          actorId: '22222222-2222-4222-8222-222222222222',
          action: 'UserRoleChanged',
          entity: 'User',
          entityId: '33333333-3333-4333-8333-333333333333',
          occurredAtUtc: DateTime.utc(2026, 11, 30, 14),
          beforeValue: const {'role': 'Standard'},
          afterValue: const {'role': 'Administrator'},
        ),
      ),
    ),
  ),
);
