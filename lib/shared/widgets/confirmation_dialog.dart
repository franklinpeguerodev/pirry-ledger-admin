import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'admin_theme.dart';

Future<bool?> showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String content,
  required String cancelText,
  required String confirmText,
}) => showDialog<bool>(
  context: context,
  builder: (dialogContext) => ConfirmationDialog(
    title: title,
    content: content,
    cancelText: cancelText,
    confirmText: confirmText,
    onDecision: (decision) => Navigator.of(dialogContext).pop(decision),
  ),
);

class ConfirmationDialog extends StatelessWidget {
  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.content,
    required this.cancelText,
    required this.confirmText,
    required this.onDecision,
  });

  final String title;
  final String content;
  final String cancelText;
  final String confirmText;
  final ValueChanged<bool> onDecision;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: Text(content),
    actions: [
      TextButton(onPressed: () => onDecision(false), child: Text(cancelText)),
      FilledButton(onPressed: () => onDecision(true), child: Text(confirmText)),
    ],
  );
}

@Preview(name: 'Confirmación de acción', size: Size(360, 280))
Widget confirmationDialogPreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Center(
      child: ConfirmationDialog(
        title: 'Cerrar jornada',
        content: 'Se guardará el cierre de la jornada seleccionada.',
        cancelText: 'Cancelar',
        confirmText: 'Confirmar',
        onDecision: (_) {},
      ),
    ),
  ),
);
