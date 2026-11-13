import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

enum AccountAction {
  resendActivation('Reenviar activación', '/api/auth/resend-activation'),
  recover('Recuperar contraseña', '/api/auth/recovery'),
  reset('Ingresar código de recuperación', '/api/auth/reset-password');

  const AccountAction(this.label, this.path);

  final String label;
  final String path;
}

class AccountAccessDialog extends ConsumerStatefulWidget {
  const AccountAccessDialog({
    required this.action,
    required this.email,
    super.key,
  });

  final AccountAction action;
  final String email;

  @override
  ConsumerState<AccountAccessDialog> createState() =>
      _AccountAccessDialogState();
}

class _AccountAccessDialogState extends ConsumerState<AccountAccessDialog> {
  final _form = GlobalKey<FormState>();
  late final _identifier = TextEditingController(
    text: widget.action == AccountAction.reset ? '' : widget.email,
  );
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final identifier = _identifier.text.trim();
    final body = widget.action == AccountAction.reset
        ? {'code': identifier, 'password': _password.text}
        : {'email': identifier};
    try {
      await ref.read(apiClientProvider).post(widget.action.path, body: body);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final resetting = widget.action == AccountAction.reset;
    return AlertDialog(
      title: Text(widget.action.label),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _identifier,
                enabled: !_submitting,
                decoration: InputDecoration(
                  labelText: resetting ? 'Código' : 'Correo electrónico',
                ),
                keyboardType: resetting
                    ? TextInputType.text
                    : TextInputType.emailAddress,
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Requerido' : null,
              ),
              if (resetting)
                TextFormField(
                  controller: _password,
                  enabled: !_submitting,
                  decoration: const InputDecoration(
                    labelText: 'Nueva contraseña',
                  ),
                  obscureText: true,
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Requerida' : null,
                ),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Enviando…' : 'Enviar'),
        ),
      ],
    );
  }
}
