import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/features/auth/presentation/auth_controller.dart';

import 'access_components.dart';
import 'account_access_screen.dart';
import 'login_components.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _error;
  String? _notice;

  Future<void> _openHelp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await Navigator.of(context).push<AccountAccessResult>(
      MaterialPageRoute(
        builder: (_) =>
            AccountAccessScreen(email: _emailController.text.trim()),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _emailController.text = result.email;
      if (result.passwordChanged) {
        _passwordController.clear();
        _error = null;
        _notice = 'Contraseña actualizada. Inicia sesión para continuar.';
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isLoading ||
        !_formKey.currentState!.validate()) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _error = null;
      _notice = null;
    });
    final controller = ref.read(authControllerProvider.notifier);
    final ok = await controller.login(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(
        () => _error =
            ref.read(authControllerProvider).error ??
            'No se pudo iniciar sesión.',
      );
      return;
    }
    if (!ref.read(authControllerProvider).isAdmin) {
      await controller.logout();
      if (mounted) setState(() => _error = 'Acceso solo para administradores.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: DecoratedBox(
        decoration: loginBackgroundDecoration,
        child: AccessLayout(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoginBrand(),
              const SizedBox(height: 28),
              LoginPanel(
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Iniciar sesión',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('loginEmail'),
                          controller: _emailController,
                          enabled: !auth.isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          autofillHints: const [AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          validator: validateAccessEmail,
                        ),
                        const SizedBox(height: 16),
                        AccessPasswordField(
                          key: const Key('loginPassword'),
                          controller: _passwordController,
                          label: 'Contraseña',
                          enabled: !auth.isLoading,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Introduce tu contraseña.'
                              : null,
                        ),
                        const SizedBox(height: 24),
                        if (_error != null)
                          AccessNotice(message: _error!, isError: true),
                        if (_notice != null) AccessNotice(message: _notice!),
                        AccessSubmitButton(
                          saving: auth.isLoading,
                          label: 'Entrar al panel',
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: auth.isLoading ? null : _openHelp,
                          child: const Text('¿No puedes entrar?'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
