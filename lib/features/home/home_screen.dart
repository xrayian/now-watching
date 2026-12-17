import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/franchise.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/recommender.dart';
import '../../state/core_providers.dart';
import '../../state/library_notifier.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/feedback.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/progress_line.dart';
import '../../widgets/states.dart';
import 'home_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(homeFeedProvider);
    final filter = ref.watch(homeFilterProvider);
    final name = ref.watch(authStateProvider.select((s) => s.value?.firstName ?? 'you'));
    final top = MediaQuery.paddingOf(context).top;
    return RefreshIndicator(
      color: Palette.accent,
      edgeOffset: top,
      onRefresh: () async {
        ref.invalidate(homeFeedProvider);
        await ref.read(homeFeedProvider.future);
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, top + 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Palette.accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(LucideIcons.clapperboard, size: 18, color: Palette.accentInk),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Top picks for $name', style: AppTheme.display(20)),
                  ),
                  IconButton(
                    tooltip: 'Search',
                    icon: const Icon(LucideIcons.search),
                    onPressed: () => context.go('/search'),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ChoiceRow<HomeFilter>(
              options: [for (final f in HomeFilter.values) (f, f.label)],
              selected: filter,
              onSelected: ref.read(homeFilterProvider.notifier).select,
            ),
          ),
          if (feed.value case final value?)
            ..._content(value, filter)
          else if (feed.hasError)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorState(onRetry: () => ref.invalidate(homeFeedProvider)),
            )
          else
            const SliverPadding(
              padding: EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(child: LoadingBox(height: 420, radius: 8)),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  List<Widget> _content(HomeFeed feed, HomeFilter filter) {
    if (filter == HomeFilter.franchises) {
      return [
        const SliverToBoxAdapter(child: SectionHeading('Your franchises')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: feed.franchises.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => FranchiseCard(franchise: feed.franchises[i], wide: true),
          ),
        ),
      ];
    }
    final hero = feed.hero;
    return [
      if (hero != null) SliverToBoxAdapter(child: _Hero(title: hero, reason: feed.heroReason)),
      if (feed.continueWatching.isNotEmpty)
        SliverToBoxAdapter(child: _ContinueRow(titles: feed.continueWatching)),
      ..._pickRows(feed.picks),
      if (filter == HomeFilter.all && feed.franchises.isNotEmpty)
        SliverToBoxAdapter(child: _FranchiseRow(franchises: feed.franchises)),
      SliverToBoxAdapter(child: PosterRow(heading: 'Popular right now', titles: feed.trending)),
    ];
  }

  List<Widget> _pickRows(List<Pick> picks) {
    final groups = <String, List<MediaTitle>>{};
    for (final p in picks) {
      groups.putIfAbsent(p.reason, () => []).add(p.title);
    }
    return [
      for (final e in groups.entries.take(4))
        SliverToBoxAdapter(child: PosterRow(heading: e.key, titles: e.value)),
    ];
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.title, this.reason});

  final MediaTitle title;
  final String? reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(libraryProvider.select((s) => s[title.id]?.saved ?? false));
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Semantics(
        container: true,
        label: title.label,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AspectRatio(
            aspectRatio: 0.78,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () => context.push('/title/${title.id}'),
                  child: PosterArt(title: title, showName: false, radius: 0),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xE6000000)],
                        stops: [0.4, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    children: [
                      Text(
                        title.name,
                        textAlign: TextAlign.center,
                        style: AppTheme.display(30),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [title.kindLabel, ...title.genres.take(2)].join(' · '),
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: Palette.textSoft),
                      ),
                      if (reason case final r?) ...[
                        const SizedBox(height: 4),
                        Text(r, style: text.bodySmall?.copyWith(color: Palette.accentSoft)),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Palette.text,
                                foregroundColor: Palette.black,
                              ),
                              onPressed: () {
                                ref.read(libraryProvider.notifier).setWatched(title, true);
                                showUndoable(context, ref, 'Marked ${title.label} as watched');
                              },
                              icon: const Icon(LucideIcons.check, size: 18),
                              label: const Text('Mark watched'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0x99545454),
                                foregroundColor: Palette.text,
                              ),
                              onPressed: () {
                                final now = ref.read(libraryProvider.notifier).toggleSaved(title.id);
                                showNote(context, now ? 'Saved to My list' : 'Removed from My list');
                              },
                              icon: Icon(
                                saved ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
                                size: 18,
                              ),
                              label: const Text('My list'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueRow extends ConsumerWidget {
  const _ContinueRow({required this.titles});

  final List<MediaTitle> titles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Continue watching'),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: titles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final t = titles[i];
              final p = library[t.id];
              return SizedBox(
                width: 200,
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => context.push('/title/${t.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 112,
                        width: 200,
                        child: PosterArt(title: t, useBackdrop: true),
                      ),
                      const SizedBox(height: 6),
                      ProgressLine(value: t.progressFraction(p)),
                      const SizedBox(height: 6),
                      Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                      Text(
                        t.progressLine(p),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: Palette.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FranchiseRow extends StatelessWidget {
  const _FranchiseRow({required this.franchises});

  final List<Franchise> franchises;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Your franchises'),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: franchises.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(width: 230, child: FranchiseCard(franchise: franchises[i])),
          ),
        ),
      ],
    );
  }
}

class FranchiseCard extends ConsumerWidget {
  const FranchiseCard({required this.franchise, this.wide = false, super.key});

  final Franchise franchise;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final watched = franchise.items.where((id) {
      final p = library[id];
      return p != null && (p.movieWatched || p.episodes.isNotEmpty);
    }).length;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${franchise.name}, $watched of ${franchise.items.length} watched',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/franchise/${franchise.id}'),
        child: SizedBox(
          height: wide ? 120 : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GradientArt(colors: franchise.palette),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(LucideIcons.layers, size: 18, color: Palette.text),
                      const Spacer(),
                      Text(franchise.name, style: AppTheme.display(18)),
                      const SizedBox(height: 2),
                      Text(
                        '$watched of ${franchise.items.length} watched',
                        style: text.bodySmall?.copyWith(color: Palette.textSoft),
                      ),
                      const SizedBox(height: 8),
                      ProgressLine(
                        value: franchise.items.isEmpty ? 0 : watched / franchise.items.length,
                        track: const Color(0x33FFFFFF),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
