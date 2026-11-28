import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../shared/widgets/admin_theme.dart';

String? validateAccessEmail(String? value) {
  if (value == null || value.trim().isEmpty) return 'Introduce tu correo.';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
    return 'Revisa el formato del correo.';
  }
  return null;
}

String? validateAccessPassword(String? value) {
  if (value == null ||
      value.length < 8 ||
      !RegExp(r'\p{L}', unicode: true).hasMatch(value) ||
      !RegExp(r'\p{Nd}', unicode: true).hasMatch(value)) {
    return 'Usa al menos 8 caracteres, con letras y números.';
  }
  return null;
}

class AccessLayout extends StatelessWidget {
  const AccessLayout({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

class AccessPanel extends StatelessWidget {
  const AccessPanel({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.all(24), child: child),
  );
}

class AccessHeading extends StatelessWidget {
  const AccessHeading({
    required this.icon,
    required this.title,
    required this.description,
    super.key,
  });
  final IconData icon;
  final String title;
  final String description;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Icon(icon, size: 28, color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 24),
        Text(title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 10),
        Text(
          description,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class AccessChoice extends StatelessWidget {
  const AccessChoice({
    required this.icon,
    required this.title,
    required this.description,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class AccessProgress extends StatelessWidget {
  const AccessProgress({required this.current, super.key});
  final int current;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Paso ${current + 1} de 2',
    child: Row(
      children: [
        for (var index = 0; index < 2; index++) ...[
          if (index > 0) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: index <= current
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  index == 0 ? '1 · Tu correo' : '2 · Nueva contraseña',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class AccessNotice extends StatelessWidget {
  const AccessNotice({required this.message, this.isError = false, super.key});
  final String message;
  final bool isError;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isError ? colors.onErrorContainer : colors.onSurface;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isError ? colors.errorContainer : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError
                  ? Icons.info_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: foreground,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}

class AccessSubmitButton extends StatelessWidget {
  const AccessSubmitButton({
    required this.saving,
    required this.label,
    required this.onPressed,
    super.key,
  });
  final bool saving;
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: saving ? null : onPressed,
    child: Semantics(
      liveRegion: true,
      child: Text(saving ? 'Procesando…' : label),
    ),
  );
}

class AccessPasswordField extends StatefulWidget {
  const AccessPasswordField({
    required this.controller,
    required this.label,
    required this.validator,
    this.enabled = true,
    this.helper,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    super.key,
  });
  final TextEditingController controller;
  final String label;
  final String? helper;
  final bool enabled;
  final String? Function(String?) validator;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  @override
  State<AccessPasswordField> createState() => _AccessPasswordFieldState();
}

class _AccessPasswordFieldState extends State<AccessPasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    enabled: widget.enabled,
    obscureText: _obscure,
    autocorrect: false,
    enableSuggestions: false,
    autofillHints: widget.autofillHints,
    textInputAction: widget.textInputAction,
    onFieldSubmitted: widget.onSubmitted,
    validator: widget.validator,
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIcon: const Icon(Icons.lock_outline_rounded),
      suffixIcon: IconButton(
        tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
        onPressed: widget.enabled
            ? () => setState(() => _obscure = !_obscure)
            : null,
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
  );
}

@Preview(name: 'Ayuda de acceso', size: Size(390, 220))
Widget accessChoicePreview() => MaterialApp(
  theme: adminTheme(),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: AccessChoice(
        icon: Icons.lock_reset_rounded,
        title: 'Olvidé mi contraseña',
        description: 'Recibe un código y crea una nueva.',
        onTap: () {},
      ),
    ),
  ),
);
