import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../domain/recommender.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
import '../../widgets/nav_space.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/states.dart';
import '../shell/tab_reselect.dart';

final forYouPicksProvider = FutureProvider<List<Pick>>(
  (ref) async => (await ref.watch(recommenderProvider.future)).picks(),
);

class ForYouScreen extends ConsumerWidget {
  const ForYouScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenScrollToTop(ref, context, 2);
    final picks = ref.watch(forYouPicksProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: picks,
          onRetry: () => ref.invalidate(forYouPicksProvider),
          builder: (list) => RefreshIndicator(
            color: Palette.accent,
            onRefresh: () async {
              ref.invalidate(trendingProvider);
              ref.invalidate(forYouPicksProvider);
              await ref.read(forYouPicksProvider.future);
            },
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  sliver: SliverList.list(
                    children: [
                      Text('For you', style: AppTheme.display(28, spacing: -0.28)),
                      const SizedBox(height: 6),
                      Text(
                        'Picked from what you’ve watched, planned and rated.',
                        style: text.bodyMedium,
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 28),
                      itemBuilder: (_, i) => FadeSlideIn(
                        key: ValueKey(list[i].title.id),
                        delay: Duration(milliseconds: 50 * i.clamp(0, 4)),
                        child: PickCard(pick: list[i]),
                      ),
                    ),
                  ),
                const NavSpacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PickCard extends ConsumerWidget {
  const PickCard({required this.pick, super.key});

  final Pick pick;

  Future<void> _seen(BuildContext context, WidgetRef ref) async {
    final title = pick.title;
    if (title.isMovie) {
      markNextStep(context, ref, title);
      return;
    }
    final all = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: Palette.surface,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('How much of ${title.label}?', style: AppTheme.display(22)),
            ),
            ListTile(
              leading: const Icon(LucideIcons.circleCheck, size: 22, color: Palette.accent),
              title: const Text('All of it'),
              subtitle: Text('Marks every episode of ${title.label}'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(LucideIcons.listVideo, size: 22),
              title: const Text('Part of it'),
              subtitle: const Text('Pick where you stopped'),
              onTap: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted || all == null) return;
    if (all) {
      ref.read(libraryProvider.notifier).setWatched(title, true);
      showUndoable(context, ref, 'Marked all of ${title.label} as watched');
    } else {
      await context.push('/title/${title.id}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = pick.title;
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final planned = p?.saved ?? false;
    final liked = (p?.rating ?? 0) > 0;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: title.name,
          child: Pressable(
            scale: 0.98,
            onTap: () => context.push('/title/${title.id}'),
            child: SizedBox(
              height: 196,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PosterArt(title: title, useBackdrop: true, showName: false, radius: 0),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xD9000000)],
                          stops: [0.4, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Text(
                        title.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(26, height: 1.05),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(LucideIcons.sparkles, size: 16, color: Palette.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                pick.reason,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.accentSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          [title.kindLabel, title.year, title.lengthLabel].join(' · '),
          style: text.bodySmall,
        ),
        const SizedBox(height: 6),
        Text(
          title.overview,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _Action(
              icon: LucideIcons.circleCheck,
              label: 'Seen it',
              onTap: () => _seen(context, ref),
            ),
            _Action(
              icon: planned ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
              label: 'Planned',
              active: planned,
              onTap: () => togglePlanned(context, ref, title),
            ),
            _Action(
              icon: LucideIcons.thumbsUp,
              label: 'Like',
              active: liked,
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(libraryProvider.notifier).setRating(title.id, liked ? 0 : 1);
              },
            ),
            _Action(
              icon: LucideIcons.thumbsDown,
              label: 'Not for me',
              onTap: () => _dismiss(context, ref, title),
            ),
          ],
        ),
      ],
    );
  }

  void _dismiss(BuildContext context, WidgetRef ref, MediaTitle title) {
    final settings = ref.read(settingsProvider.notifier)..dismiss(title.id);
    showAction(
      context,
      'Hid ${title.label}. Fewer picks like it.',
      'Undo',
      () => settings.undismiss(title.id),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Palette.accent : Palette.textSoft;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: Pressable(
          scale: 0.9,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PopSwitcher(child: Icon(icon, key: ValueKey((icon, active)), size: 22, color: color)),
                const SizedBox(height: 4),
                Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
