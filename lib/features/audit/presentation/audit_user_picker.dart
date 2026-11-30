import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../shared/widgets/admin_theme.dart';
import '../../users/data/user_models.dart';

class AuditUserPicker extends StatefulWidget {
  const AuditUserPicker({required this.loadUsers, super.key});

  final Future<List<ListedUser>> Function() loadUsers;

  @override
  State<AuditUserPicker> createState() => _AuditUserPickerState();
}

class _AuditUserPickerState extends State<AuditUserPicker> {
  late Future<List<ListedUser>> _users;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _users = widget.loadUsers();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: SizedBox(
      width: 480,
      height: 440,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtrar por usuario',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Cerrar',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            TextField(
              onChanged: (text) =>
                  setState(() => _query = text.trim().toLowerCase()),
              decoration: const InputDecoration(
                labelText: 'Nombre o correo',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<ListedUser>>(
                future: _users,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Cargando usuarios',
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return ListView(
                      children: [
                        const Text('No se pudo cargar la lista de usuarios.'),
                        TextButton(
                          onPressed: () =>
                              setState(() => _users = widget.loadUsers()),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    );
                  }
                  final matches = snapshot.requireData
                      .where(
                        (user) =>
                            user.name.toLowerCase().contains(_query) ||
                            user.email.toLowerCase().contains(_query),
                      )
                      .toList();
                  if (matches.isEmpty) {
                    return const Center(
                      child: Text('No hay usuarios que coincidan.'),
                    );
                  }
                  return ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final user = matches[index];
                      return ListTile(
                        title: Text(user.name.isEmpty ? user.email : user.name),
                        subtitle: user.name.isEmpty ? null : Text(user.email),
                        onTap: () => Navigator.of(context).pop(user),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

@Preview(name: 'Búsqueda de usuarios en auditoría', size: Size(390, 844))
Widget auditUserPickerPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: AuditUserPicker(
      loadUsers: () async => [
        ListedUser(
          id: '11111111-1111-4111-8111-111111111111',
          name: 'Ana Pérez',
          email: 'ana@example.com',
          role: 'Standard',
          active: true,
          createdAtUtc: DateTime.utc(2026, 11, 30),
        ),
      ],
    ),
  ),
);
