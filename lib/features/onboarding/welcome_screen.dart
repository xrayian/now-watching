import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../state/catalog_providers.dart';
import '../../state/core_providers.dart';
import '../../widgets/poster_art.dart';
import 'auth_notifier.dart';
import 'social_buttons.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(authRepositoryProvider);
    final form = ref.watch(authFormProvider);
    final titles = ref.watch(bundledCatalogProvider).value?.titles.values.take(9).toList() ?? const [];
    final text = Theme.of(context).textTheme;

    ref.listen(authFormProvider.select((s) => s.error), (_, error) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    });

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (titles.isNotEmpty)
            Opacity(
              opacity: 0.45,
              child: GridView.count(
                crossAxisCount: 3,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2 / 3,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [for (final t in titles) PosterArt(title: t, showName: false)],
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Palette.black],
                stops: [0, 0.62],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Text(
                    'Everything you’ve watched, in one place.',
                    style: AppTheme.display(32),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Mark shows, seasons and films. Pick up exactly where you stopped. Get picks based on what you’ve really seen.',
                    style: text.bodyLarge?.copyWith(color: Palette.textSecondary),
                  ),
                  const SizedBox(height: 28),
                  if (repo.supportsAccounts) ...[
                    FilledButton(
                      onPressed: () => context.push('/sign-up'),
                      child: const Text('Get started'),
                    ),
                    const SizedBox(height: 12),
                    const SocialButtons(),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => context.push('/sign-in'),
                      child: const Text('I already have an account'),
                    ),
                  ] else
                    FilledButton(
                      onPressed: form.busy == null
                          ? ref.read(authFormProvider.notifier).guest
                          : null,
                      child: const Text('Get started'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
