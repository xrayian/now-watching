import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/recommender.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/feedback.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/states.dart';

final forYouPicksProvider = FutureProvider<List<Pick>>(
  (ref) async => (await ref.watch(recommenderProvider.future)).picks(),
);

class ForYouScreen extends ConsumerWidget {
  const ForYouScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(forYouPicksProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: picks,
          onRetry: () => ref.invalidate(forYouPicksProvider),
          builder: (list) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                sliver: SliverList.list(
                  children: [
                    Text('For you', style: AppTheme.display(28)),
                    const SizedBox(height: 6),
                    Text(
                      'Picked from what you’ve watched, saved and rated.',
                      style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                    ),
                  ],
                ),
              ),
              if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageState(
                    icon: LucideIcons.sparkles,
                    title: 'Nothing new to suggest yet',
                    body: 'Mark a few more shows or films as watched and picks will show up here.',
                    actionLabel: 'Find something',
                    onAction: () => context.go('/search'),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => PickCard(pick: list[i]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PickCard extends ConsumerWidget {
  const PickCard({required this.pick, super.key});

  final Pick pick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = pick.title;
    final saved = ref.watch(libraryProvider.select((s) => s[title.id]?.saved ?? false));
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => context.push('/title/${title.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    child: PosterArt(title: title, useBackdrop: true, radius: 0),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pick.reason, style: text.labelMedium?.copyWith(color: Palette.accentSoft)),
                      const SizedBox(height: 4),
                      Text(title.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        [title.kindLabel, title.year, title.lengthLabel].join(' · '),
                        style: text.bodySmall?.copyWith(color: Palette.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title.overview,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(color: Palette.textSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
            child: Row(
              children: [
                _Action(
                  icon: LucideIcons.check,
                  label: 'Seen it',
                  onTap: () {
                    ref.read(libraryProvider.notifier).setWatched(title, true);
                    showUndoable(context, ref, 'Marked ${title.label} as watched');
                  },
                ),
                _Action(
                  icon: saved ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
                  label: saved ? 'Saved' : 'Save',
                  onTap: () {
                    final now = ref.read(libraryProvider.notifier).toggleSaved(title.id);
                    showNote(context, now ? 'Saved to My list' : 'Removed from My list');
                  },
                ),
                _Action(
                  icon: LucideIcons.thumbsDown,
                  label: 'Not for me',
                  onTap: () {
                    ref.read(settingsProvider.notifier).dismiss(title.id);
                    showNote(context, 'Got it. Fewer picks like ${title.label}.');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: Palette.text),
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
