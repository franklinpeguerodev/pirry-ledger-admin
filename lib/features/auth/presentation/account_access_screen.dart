import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import 'access_components.dart';

enum _AccessStep {
  choose,
  email,
  recoverySent,
  reset,
  activationSent,
  complete,
}

enum _AccessPurpose { recovery, activation }

class AccountAccessResult {
  const AccountAccessResult({
    required this.email,
    required this.passwordChanged,
  });
  final String email;
  final bool passwordChanged;
}

class AccountAccessScreen extends ConsumerStatefulWidget {
  const AccountAccessScreen({this.email = '', super.key});
  final String email;
  @override
  ConsumerState<AccountAccessScreen> createState() =>
      _AccountAccessScreenState();
}

class _AccountAccessScreenState extends ConsumerState<AccountAccessScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  _AccessStep _step = _AccessStep.choose;
  _AccessStep _resetReturn = _AccessStep.choose;
  _AccessPurpose _purpose = _AccessPurpose.recovery;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _go(_AccessStep step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
  }

  void _finish() => Navigator.of(context).pop(
    AccountAccessResult(
      email: _email.text.trim(),
      passwordChanged: _step == _AccessStep.complete,
    ),
  );

  void _back() {
    if (_saving) return;
    switch (_step) {
      case _AccessStep.choose:
      case _AccessStep.complete:
        _finish();
      case _AccessStep.email:
        _go(_AccessStep.choose);
      case _AccessStep.recoverySent:
      case _AccessStep.activationSent:
        _go(_AccessStep.email);
      case _AccessStep.reset:
        _go(_resetReturn);
    }
  }

  void _choose(_AccessPurpose purpose) {
    _purpose = purpose;
    _go(_AccessStep.email);
  }

  void _reset() {
    _resetReturn = _step;
    _go(_AccessStep.reset);
  }

  Future<void> _submit() async {
    if (_saving) return;
    final resetting = _step == _AccessStep.reset;
    if (!(resetting ? _resetForm : _emailForm).currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(
            resetting
                ? '/api/auth/reset-password'
                : _purpose == _AccessPurpose.recovery
                ? '/api/auth/recovery'
                : '/api/auth/resend-activation',
            body: resetting
                ? {'code': _code.text.trim(), 'password': _password.text}
                : {'email': _email.text.trim()},
          );
      if (!mounted) return;
      if (resetting) {
        _code.clear();
        _password.clear();
        _confirmation.clear();
      }
      _go(
        resetting
            ? _AccessStep.complete
            : _purpose == _AccessPurpose.recovery
            ? _AccessStep.recoverySent
            : _AccessStep.activationSent,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'No pudimos completar la solicitud. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<AccountAccessResult>(
    canPop: !_saving && _step == _AccessStep.choose,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: _saving ? null : _back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Ayuda de acceso'),
      ),
      body: AccessLayout(
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          layoutBuilder: (current, previous) =>
              current ?? const SizedBox.shrink(),
          child: KeyedSubtree(key: ValueKey(_step), child: _content()),
        ),
      ),
    ),
  );

  Widget _content() => switch (_step) {
    _AccessStep.choose => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AccessHeading(
          icon: Icons.key_rounded,
          title: 'Volvamos a tu cuenta',
          description: 'Elige qué necesitas y te acompañamos paso a paso.',
        ),
        const SizedBox(height: 28),
        AccessChoice(
          icon: Icons.lock_reset_rounded,
          title: 'Olvidé mi contraseña',
          description: 'Recibe un código y crea una nueva.',
          onTap: () => _choose(_AccessPurpose.recovery),
        ),
        const SizedBox(height: 12),
        AccessChoice(
          icon: Icons.mark_email_unread_outlined,
          title: 'No recibí la activación',
          description: 'Solicita de nuevo el enlace para activar tu cuenta.',
          onTap: () => _choose(_AccessPurpose.activation),
        ),
        const SizedBox(height: 20),
        TextButton(onPressed: _reset, child: const Text('Ya tengo un código')),
      ],
    ),
    _AccessStep.email => _emailContent(),
    _AccessStep.reset => _resetContent(),
    _AccessStep.recoverySent => _confirmationContent(recovery: true),
    _AccessStep.activationSent => _confirmationContent(recovery: false),
    _AccessStep.complete => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AccessHeading(
          icon: Icons.check_circle_outline_rounded,
          title: 'Tu nueva contraseña está lista',
          description: 'Ya puedes volver al panel e iniciar sesión con ella.',
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: _finish,
          child: const Text('Volver al inicio de sesión'),
        ),
      ],
    ),
  };

  Widget _emailContent() {
    final recovery = _purpose == _AccessPurpose.recovery;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccessHeading(
          icon: recovery
              ? Icons.lock_reset_rounded
              : Icons.mail_outline_rounded,
          title: recovery ? 'Recupera tu contraseña' : 'Activa tu cuenta',
          description: recovery
              ? 'Introduce el correo que usas para entrar al panel.'
              : 'Te ayudamos a solicitar un nuevo enlace de activación.',
        ),
        const SizedBox(height: 24),
        if (recovery) const AccessProgress(current: 0),
        if (recovery) const SizedBox(height: 24),
        AccessPanel(
          child: Form(
            key: _emailForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('recoveryEmail'),
                  controller: _email,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                  autofillHints: const [AutofillHints.email],
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: validateAccessEmail,
                ),
                const SizedBox(height: 20),
                if (_error != null)
                  AccessNotice(message: _error!, isError: true),
                AccessSubmitButton(
                  saving: _saving,
                  label: recovery ? 'Solicitar código' : 'Solicitar enlace',
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
        if (recovery) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: _saving ? null : _reset,
            child: const Text('Ya tengo un código'),
          ),
        ],
      ],
    );
  }

  Widget _confirmationContent({required bool recovery}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AccessHeading(
        icon: Icons.forward_to_inbox_rounded,
        title: 'Revisa tu correo',
        description: recovery
            ? 'Si la cuenta admite recuperación, recibirás un correo con las instrucciones para continuar.'
            : 'Si la cuenta puede activarse, recibirás un correo con el enlace de activación.',
      ),
      const SizedBox(height: 24),
      AccessPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Correo indicado',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _email.text.trim(),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'El correo puede tardar unos minutos. Revisa también la carpeta de spam.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: recovery ? _reset : _finish,
        child: Text(
          recovery ? 'Ingresar código' : 'Volver al inicio de sesión',
        ),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => _go(_AccessStep.email),
        child: const Text('Cambiar correo'),
      ),
      if (recovery)
        TextButton(
          onPressed: _finish,
          child: const Text('Volver al inicio de sesión'),
        ),
    ],
  );

  Widget _resetContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AccessHeading(
        icon: Icons.password_rounded,
        title: 'Crea una nueva contraseña',
        description:
            'Usa el código del correo para recuperar el acceso a tu cuenta.',
      ),
      const SizedBox(height: 24),
      const AccessProgress(current: 1),
      const SizedBox(height: 24),
      AccessPanel(
        child: Form(
          key: _resetForm,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('recoveryCode'),
                  controller: _code,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Código de recuperación',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  textInputAction: TextInputAction.next,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Introduce el código del correo.'
                      : null,
                ),
                const SizedBox(height: 16),
                AccessPasswordField(
                  key: const Key('newPassword'),
                  controller: _password,
                  enabled: !_saving,
                  label: 'Nueva contraseña',
                  autofillHints: const [AutofillHints.newPassword],
                  helper: 'Al menos 8 caracteres, con letras y números.',
                  validator: validateAccessPassword,
                ),
                const SizedBox(height: 16),
                AccessPasswordField(
                  key: const Key('confirmPassword'),
                  controller: _confirmation,
                  enabled: !_saving,
                  label: 'Confirmar contraseña',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (value) =>
                      value == null || value.isEmpty || value != _password.text
                      ? 'Las contraseñas deben coincidir.'
                      : null,
                ),
                const SizedBox(height: 20),
                if (_error != null)
                  AccessNotice(message: _error!, isError: true),
                AccessSubmitButton(
                  saving: _saving,
                  label: 'Guardar contraseña',
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: _saving ? null : () => _choose(_AccessPurpose.recovery),
        child: const Text('Solicitar otro código'),
      ),
    ],
  );
}
