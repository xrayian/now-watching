import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../widgets/back_button.dart';
import 'auth_fields.dart';
import 'auth_notifier.dart';
import 'social_buttons.dart';

class SignUpScreen extends ConsumerWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.watch(authFormProvider);
    final notifier = ref.read(authFormProvider.notifier);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text('Step 1 of 2', style: text.labelLarge?.copyWith(color: Palette.textSecondary)),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text('Create your account', style: AppTheme.display(28)),
            const SizedBox(height: 8),
            Text(
              'Your history syncs across your phones.',
              style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
            ),
            const SizedBox(height: 24),
            const SocialButtons(),
            const OrDivider(),
            NameField(onChanged: notifier.setName),
            const SizedBox(height: 14),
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
              helper: 'At least 8 characters',
              newPassword: true,
              onSubmitted: form.canSignUp ? notifier.signUp : null,
            ),
            if (form.error case final error?) ...[
              const SizedBox(height: 14),
              FormError(error),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: form.canSignUp ? notifier.signUp : null,
              child: form.busy == AuthMethod.email
                  ? const ButtonSpinner()
                  : const Text('Create account'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pushReplacement('/sign-in'),
              child: const Text('I already have an account'),
            ),
          ],
        ),
      ),
    );
  }
}
