import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../widgets/back_button.dart';
import 'auth_fields.dart';
import 'auth_notifier.dart';
import 'social_buttons.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.watch(authFormProvider);
    final notifier = ref.read(authFormProvider.notifier);
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton()),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text('Welcome back', style: AppTheme.display(28)),
            const SizedBox(height: 24),
            const SocialButtons(),
            const OrDivider(),
            EmailField(
              onChanged: notifier.setEmail,
              onBlur: notifier.touchEmail,
              error: form.showEmailError ? 'Check the email address' : null,
            ),
            const SizedBox(height: 14),
            PasswordField(
              visible: form.showPassword,
              onToggle: notifier.togglePassword,
              onChanged: notifier.setPassword,
              onSubmitted: form.canSignIn ? notifier.signIn : null,
            ),
            if (form.error case final error?) ...[
              const SizedBox(height: 14),
              FormError(error),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: form.canSignIn ? notifier.signIn : null,
              child: form.busy == AuthMethod.email
                  ? const ButtonSpinner()
                  : const Text('Sign in'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pushReplacement('/sign-up'),
              child: const Text('Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}
