import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../state/core_providers.dart';
import 'auth_notifier.dart';

class SocialButtons extends ConsumerWidget {
  const SocialButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(authRepositoryProvider);
    final busy = ref.watch(authFormProvider.select((s) => s.busy));
    final form = ref.read(authFormProvider.notifier);
    return Column(
      children: [
        if (repo.supportsGoogle)
          _SocialButton(
            icon: FontAwesomeIcons.google,
            label: 'Continue with Google',
            busy: busy == AuthMethod.google,
            onPressed: busy == null ? form.google : null,
          ),
        if (repo.supportsGoogle && repo.supportsApple) const SizedBox(height: 12),
        if (repo.supportsApple)
          _SocialButton(
            icon: FontAwesomeIcons.apple,
            label: 'Continue with Apple',
            busy: busy == AuthMethod.apple,
            onPressed: busy == null ? form.apple : null,
          ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final FaIconData icon;
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FaIcon(icon, size: 18, color: Palette.text),
                const SizedBox(width: 10),
                Text(label),
              ],
            ),
    );
  }
}
