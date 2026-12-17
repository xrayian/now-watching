import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';

class NameField extends StatelessWidget {
  const NameField({required this.onChanged, super.key});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.name],
      decoration: const InputDecoration(labelText: 'Your name'),
    );
  }
}

class EmailField extends StatelessWidget {
  const EmailField({
    required this.onChanged,
    required this.onBlur,
    this.error,
    super.key,
  });

  final ValueChanged<String> onChanged;
  final VoidCallback onBlur;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        if (!focused) onBlur();
      },
      child: TextField(
        onChanged: onChanged,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        decoration: InputDecoration(labelText: 'Email', errorText: error),
      ),
    );
  }
}

class PasswordField extends StatelessWidget {
  const PasswordField({
    required this.visible,
    required this.onToggle,
    required this.onChanged,
    this.helper,
    this.newPassword = false,
    this.onSubmitted,
    super.key,
  });

  final bool visible;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;
  final String? helper;
  final bool newPassword;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      obscureText: !visible,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmitted?.call(),
      autofillHints: [
        if (newPassword) AutofillHints.newPassword else AutofillHints.password,
      ],
      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
      decoration: InputDecoration(
        labelText: 'Password',
        helperText: helper,
        suffixIcon: IconButton(
          tooltip: visible ? 'Hide password' : 'Show password',
          icon: Icon(visible ? LucideIcons.eyeOff : LucideIcons.eye, size: 20),
          onPressed: onToggle,
        ),
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Palette.outline)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'or',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.textMuted),
            ),
          ),
          const Expanded(child: Divider(color: Palette.outline)),
        ],
      ),
    );
  }
}

class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.circleAlert, size: 18, color: Palette.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Palette.accentInk),
    );
  }
}
