import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../domain/taste.dart';
import '../../state/catalog_providers.dart';
import '../../state/core_providers.dart';
import '../../state/franchise_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
import '../../widgets/nav_space.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';
import '../franchise/franchise_card.dart';
import '../shell/tab_reselect.dart';
import 'for_you_providers.dart';

class ForYouScreen extends ConsumerWidget {
  const ForYouScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenScrollToTop(ref, context, 2);
    final feed = ref.watch(forYouProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: feed,
          onRetry: () => ref.invalidate(forYouProvider),
          builder: (f) => RefreshIndicator(
            color: Palette.accent,
            onRefresh: () async {
              ref.read(catalogRepositoryProvider).refreshLists();
              ref
                ..invalidate(trendingProvider)
                ..invalidate(shelfProvider)
                ..invalidate(forYouProvider);
              await ref.read(forYouProvider.future);
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Header(feed: f)),
                if (f.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: MessageState(
                      icon: LucideIcons.sparkles,
                      title: 'Nothing new to suggest yet',
                      body: 'Mark a few shows or films as watched and picks will show up here.',
                      actionLabel: 'Find something',
                      onAction: () => context.go('/search'),
                    ),
                  )
                else ...[
                  if (f.hero case final hero?)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: FadeSlideIn(
                          key: ValueKey(hero.title.id),
                          child: PickCard(title: hero.title, reason: f.cold ? 'Popular this week' : hero.reason),
                        ),
                      ),
                    ),
                  if (f.top.isNotEmpty) ...[
                    const SliverToBoxAdapter(child: SectionHeading('Top picks for you')),
                    SliverList.separated(
                      itemCount: f.top.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (_, i) => FadeSlideIn(
                        key: ValueKey(f.top[i].title.id),
                        delay: Duration(milliseconds: 30 * i.clamp(0, 6)),
                        offset: 8,
                        child: _RankedPick(rank: i + 1, pick: f.top[i]),
                      ),
                    ),
                  ],
                  for (final (i, row) in f.rows.indexed)
                    SliverToBoxAdapter(
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 40 * i.clamp(0, 4)),
                        child: PosterRow(heading: row.heading, titles: row.titles),
                      ),
                    ),
                  const SliverToBoxAdapter(child: _FranchiseNext()),
                  SliverToBoxAdapter(
                    child: PosterRow(heading: 'From your Planned list', titles: f.planned.take(15).toList()),
                  ),
                ],
                const NavSpacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.feed});

  final ForYouFeed feed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('For you', style: AppTheme.display(28, spacing: -0.28)),
          const SizedBox(height: 6),
          Text(
            feed.cold
                ? 'Popular picks for now. Mark what you’ve seen and this page tunes itself to you.'
                : 'Tuned to what you’ve watched, liked and planned.',
            style: text.bodyMedium,
          ),
          if (feed.tasteGenres.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in feed.tasteGenres)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Palette.accentGlow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      g,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Palette.accentSoft),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RankedPick extends ConsumerWidget {
  const _RankedPick({required this.rank, required this.pick});

  final int rank;
  final Suggestion pick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = pick.title;
    final planned = ref.watch(libraryProvider.select((s) => s[title.id]?.saved ?? false));
    final text = Theme.of(context).textTheme;
    final meta = [
      title.kindLabel,
      if (title.year.isNotEmpty) title.year,
      if (title.score case final s? when title.votes >= 30) '★ ${s.toStringAsFixed(1)}',
    ].join(' · ');
    return Semantics(
      button: true,
      label: 'Number $rank, ${title.name}, ${pick.reason}',
      child: InkWell(
        onTap: () => context.push('/title/${title.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text('$rank', style: AppTheme.display(24).copyWith(color: Palette.textMuted)),
              ),
              SizedBox(
                width: 64,
                height: 96,
                child: PosterArt(title: title, showName: false, radius: 6),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                    const SizedBox(height: 3),
                    Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                    const SizedBox(height: 6),
                    Text(
                      pick.reason,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Palette.accentSoft),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: planned ? 'Remove from Planned' : 'Add to Planned',
                onPressed: () => togglePlanned(context, ref, title),
                icon: PopSwitcher(
                  child: Icon(
                    planned ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
                    key: ValueKey(planned),
                    size: 22,
                    color: planned ? Palette.accent : Palette.textSoft,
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

class _FranchiseNext extends ConsumerWidget {
  const _FranchiseNext();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final continuing = ref.watch(continuingFranchisesProvider).value ?? const [];
    final personal = ref.watch(personalFranchisesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FranchiseRow(heading: 'Finish your franchises', standings: continuing),
        FranchiseRow(heading: 'Franchises to start', standings: personal.take(8).toList()),
      ],
    );
  }
}

class PickCard extends ConsumerWidget {
  const PickCard({required this.title, required this.reason, super.key});

  final MediaTitle title;
  final String reason;

  Future<void> _seen(BuildContext context, WidgetRef ref) async {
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
              leading: Icon(LucideIcons.circleCheck, size: 22, color: Palette.accent),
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
            Icon(LucideIcons.sparkles, size: 16, color: Palette.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                reason,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.accentSoft),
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
