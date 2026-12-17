import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/title_progress.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/feedback.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/progress_line.dart';
import '../../widgets/states.dart';
import 'episode_sheet.dart';
import 'title_view_notifier.dart';

final similarTitlesProvider = FutureProvider.autoDispose.family<List<MediaTitle>, String>((
  ref,
  id,
) async {
  final title = await ref.watch(titleDetailsProvider(id).future);
  if (title == null) return const [];
  final found = await Future.wait([
    for (final s in title.similar) ref.watch(titleSummaryProvider(s).future),
  ]);
  return found.nonNulls.toList();
});

class TitleScreen extends ConsumerWidget {
  const TitleScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(titleDetailsProvider(id));
    final summary = ref.watch(titleSummaryProvider(id)).value;
    final title = details.value ?? summary;
    if (title != null) return Scaffold(body: _TitleBody(title: title));
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppBackButton(),
            Expanded(
              child: details.hasError
                  ? ErrorState(onRetry: () => ref.invalidate(titleDetailsProvider(id)))
                  : details.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: LoadingBox(height: 240, radius: 8),
                        )
                      : const MessageState(
                          icon: LucideIcons.searchX,
                          title: 'This title isn’t available',
                          body: 'It may have been removed from the catalogue.',
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleBody extends ConsumerWidget {
  const _TitleBody({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final view = ref.watch(titleViewProvider(title.id));
    final franchise = ref.watch(recommenderProvider).value?.franchiseOf(title.id);
    final text = Theme.of(context).textTheme;
    final tabs = [
      if (title.isSeries) (TitleTab.episodes, 'Episodes'),
      (TitleTab.similar, 'More like this'),
      (TitleTab.details, 'Details'),
    ];
    final tab = view.tab ?? tabs.first.$1;
    final top = MediaQuery.paddingOf(context).top;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 11,
                child: PosterArt(title: title, useBackdrop: true, showName: false, radius: 0),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x99000000), Color(0x00000000), Palette.black],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                ),
              ),
              Positioned(top: top + 4, left: 4, child: const AppBackButton()),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              Text(title.name, style: AppTheme.display(28)),
              const SizedBox(height: 8),
              Text(
                [title.year, ?title.rating, title.kindLabel, title.lengthLabel].join(' · '),
                style: text.bodySmall?.copyWith(color: Palette.textSecondary),
              ),
              const SizedBox(height: 16),
              _PrimaryActions(title: title, progress: p),
              const SizedBox(height: 16),
              Text(title.overview, style: text.bodyMedium?.copyWith(color: Palette.textSoft, height: 1.45)),
              if (title.credit case final credit?) ...[
                const SizedBox(height: 10),
                Text(
                  '${title.creditLabel ?? 'By'}: $credit',
                  style: text.bodySmall?.copyWith(color: Palette.textMuted),
                ),
              ],
              if (title.cast.isNotEmpty)
                Text(
                  'Starring: ${title.cast.take(3).join(', ')}',
                  style: text.bodySmall?.copyWith(color: Palette.textMuted),
                ),
              const SizedBox(height: 8),
              _SecondaryActions(title: title, progress: p),
              if (franchise != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.layers),
                  title: Text('Part of ${franchise.name}'),
                  subtitle: Text('${franchise.items.length} titles'),
                  trailing: const Icon(LucideIcons.chevronRight, size: 20),
                  onTap: () => context.push('/franchise/${franchise.id}'),
                ),
              if (title.note case final note?)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Palette.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(LucideIcons.info, size: 18, color: Palette.accentSoft),
                      const SizedBox(width: 10),
                      Expanded(child: Text(note, style: text.bodySmall)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: UnderlineTabs<TitleTab>(
              options: tabs,
              selected: tab,
              onSelected: ref.read(titleViewProvider(title.id).notifier).selectTab,
            ),
          ),
        ),
        ...switch (tab) {
          TitleTab.episodes => _episodeSlivers(context, ref, p, view.season),
          TitleTab.similar => [_SimilarGrid(id: title.id)],
          TitleTab.details => [SliverToBoxAdapter(child: _Details(title: title))],
        },
        SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }

  List<Widget> _episodeSlivers(
    BuildContext context,
    WidgetRef ref,
    TitleProgress? p,
    int? selected,
  ) {
    if (title.seasons.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: MessageState(
            icon: LucideIcons.clapperboard,
            title: 'No episodes listed yet',
            body: 'Episode details appear once they’re announced.',
          ),
        ),
      ];
    }
    final season = title.seasons.firstWhere(
      (s) => s.number == (selected ?? title.nextEpisode(p)?.season.number),
      orElse: () => title.seasons.first,
    );
    final done = season.episodes.where((e) => p?.hasEpisode(season.number, e.number) ?? false).length;
    final all = done == season.episodes.length && done > 0;
    final library = ref.read(libraryProvider.notifier);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: title.seasons.length < 2
                    ? null
                    : () => _pickSeason(context, ref, p, season.number),
                iconAlignment: IconAlignment.end,
                icon: const Icon(LucideIcons.chevronDown, size: 18),
                label: Text(season.name),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  library.setSeason(title, season.number, !all);
                  showUndoable(
                    context,
                    ref,
                    all ? 'Unmarked ${season.name}' : 'Marked ${season.name} as watched',
                  );
                },
                child: Text(all ? 'Unmark season' : 'Mark season watched'),
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SegmentedProgress(
            done: [for (final e in season.episodes) p?.hasEpisode(season.number, e.number) ?? false],
          ),
        ),
      ),
      SliverList.builder(
        itemCount: season.episodes.length,
        itemBuilder: (_, i) => _EpisodeRow(
          title: title,
          ep: EpisodeRef(season, season.episodes[i]),
          progress: p,
        ),
      ),
    ];
  }

  void _pickSeason(BuildContext context, WidgetRef ref, TitleProgress? p, int current) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final s in title.seasons)
              ListTile(
                selected: s.number == current,
                title: Text(s.name),
                subtitle: Text(
                  '${s.episodes.where((e) => p?.hasEpisode(s.number, e.number) ?? false).length} of ${s.episodes.length} watched',
                ),
                trailing: s.number == current ? const Icon(LucideIcons.check, size: 20) : null,
                onTap: () {
                  ref.read(titleViewProvider(title.id).notifier).selectSeason(s.number);
                  Navigator.pop(sheet);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryActions extends ConsumerWidget {
  const _PrimaryActions({required this.title, required this.progress});

  final MediaTitle title;
  final TitleProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final library = ref.read(libraryProvider.notifier);
    final text = Theme.of(context).textTheme;
    if (title.isMovie) {
      final watched = p?.movieWatched ?? false;
      final r = p?.resume;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (watched)
            OutlinedButton.icon(
              onPressed: () {
                library.setMovieWatched(title, false);
                showUndoable(context, ref, 'Unmarked ${title.label}');
              },
              icon: const Icon(LucideIcons.checkCheck, size: 18, color: Palette.success),
              label: const Text('Watched · tap to undo'),
            )
          else
            FilledButton.icon(
              onPressed: () {
                library.setMovieWatched(title, true);
                showUndoable(context, ref, 'Marked ${title.label} as watched');
              },
              icon: const Icon(LucideIcons.check, size: 18),
              label: const Text('Mark as watched'),
            ),
          if (!watched) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => showMovieResumeSheet(context, title),
              icon: const Icon(LucideIcons.timer, size: 18),
              label: Text(r == null ? 'Stopped partway' : 'Stopped at ${formatClock(r.seconds)}'),
            ),
            if (r != null) ...[
              const SizedBox(height: 10),
              ProgressLine(value: title.progressFraction(p)),
            ],
          ],
        ],
      );
    }
    final next = title.nextEpisode(p);
    if (next == null) {
      return Row(
        children: [
          const Icon(LucideIcons.circleCheck, color: Palette.success),
          const SizedBox(width: 10),
          Expanded(child: Text('You’ve watched every episode', style: text.titleSmall)),
          TextButton(
            onPressed: () {
              library.setWatched(title, false);
              showUndoable(context, ref, 'Cleared ${title.label}');
            },
            child: const Text('Reset'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => markEpisode(context, ref, title, next),
          icon: const Icon(LucideIcons.check, size: 18),
          label: Text('Mark ${next.code} watched'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => showEpisodeSheet(context, title, next),
          child: Text('Up next: ${next.code} · ${next.episode.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (title.isStarted(p)) ...[
          const SizedBox(height: 12),
          ProgressLine(value: title.watchedCount(p) / title.episodeCount),
          const SizedBox(height: 6),
          Text(
            'Watching · ${title.watchedCount(p)} of ${title.episodeCount} episodes',
            style: text.bodySmall?.copyWith(color: Palette.textMuted),
          ),
        ] else ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: () {
              library.setWatched(title, true);
              showUndoable(context, ref, 'Marked all of ${title.label} as watched');
            },
            child: const Text('I’ve seen all of it'),
          ),
        ],
      ],
    );
  }
}

class _SecondaryActions extends ConsumerWidget {
  const _SecondaryActions({required this.title, required this.progress});

  final MediaTitle title;
  final TitleProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final library = ref.read(libraryProvider.notifier);
    final saved = p?.saved ?? false;
    final rating = p?.rating ?? 0;
    final dropped = p?.dropped ?? false;
    return Row(
      children: [
        _IconAction(
          icon: saved ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
          label: 'My list',
          active: saved,
          onTap: () {
            final now = library.toggleSaved(title.id);
            showNote(context, now ? 'Saved to My list' : 'Removed from My list');
          },
        ),
        _IconAction(
          icon: rating < 0 ? LucideIcons.thumbsDown : LucideIcons.thumbsUp,
          label: switch (rating) {
            1 => 'Liked',
            -1 => 'Not for me',
            _ => 'Rate',
          },
          active: rating != 0,
          onTap: () => library.cycleRating(title.id),
        ),
        if (title.isSeries)
          _IconAction(
            icon: LucideIcons.archive,
            label: dropped ? 'Dropped' : 'Drop',
            active: dropped,
            onTap: () {
              library.setDropped(title.id, !dropped);
              showUndoable(context, ref, dropped ? 'Restored ${title.label}' : 'Dropped ${title.label}');
            },
          ),
      ],
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? Palette.accent : Palette.text;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 4),
                Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeRow extends ConsumerWidget {
  const _EpisodeRow({required this.title, required this.ep, required this.progress});

  final MediaTitle title;
  final EpisodeRef ep;
  final TitleProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = progress;
    final s = ep.season.number;
    final e = ep.episode.number;
    final watched = p?.hasEpisode(s, e) ?? false;
    final hideSpoilers = ref.watch(settingsProvider.select((x) => x.hideSpoilers));
    final next = title.nextEpisode(p);
    final reached = watched || (next != null && next.season.number == s && next.episode.number == e);
    final r = p?.resume;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => showEpisodeSheet(context, title, ep),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              child: Text('$e', style: text.titleMedium?.copyWith(color: Palette.textMuted)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ep.episode.title, style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    r != null && r.isAt(s, e)
                        ? 'Stopped at ${formatClock(r.seconds)} · ${formatRuntime(ep.episode.runtime)}'
                        : formatRuntime(ep.episode.runtime),
                    style: text.bodySmall?.copyWith(color: Palette.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hideSpoilers && !reached ? 'Synopsis hidden until you get here' : ep.episode.overview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: Palette.textSecondary,
                      fontStyle: hideSpoilers && !reached ? FontStyle.italic : null,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: watched ? 'Unmark ${ep.code}' : 'Mark ${ep.code} watched',
              icon: Icon(
                watched ? LucideIcons.circleCheck : LucideIcons.plus,
                color: watched ? Palette.accent : Palette.text,
              ),
              onPressed: () {
                if (watched) {
                  ref.read(libraryProvider.notifier).setEpisodes(title, s, [e], false);
                  showUndoable(context, ref, 'Unmarked ${ep.code}');
                } else {
                  markEpisode(context, ref, title, ep);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SimilarGrid extends ConsumerWidget {
  const _SimilarGrid({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similar = ref.watch(similarTitlesProvider(id));
    final list = similar.value;
    if (list == null) {
      return SliverToBoxAdapter(
        child: similar.hasError
            ? ErrorState(onRetry: () => ref.invalidate(similarTitlesProvider(id)))
            : const Padding(padding: EdgeInsets.all(16), child: LoadingBox(height: 180)),
      );
    }
    if (list.isEmpty) {
      return const SliverToBoxAdapter(
        child: MessageState(
          icon: LucideIcons.shapes,
          title: 'Nothing similar yet',
          body: 'Suggestions appear as more titles are added.',
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 2 / 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => PosterCard(title: list[i]),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rows = [
      ('Type', title.kindLabel),
      ('Released', title.year),
      ('Length', title.isSeries ? '${title.lengthLabel} · ${title.episodeCount} episodes' : title.lengthLabel),
      if (title.rating case final r?) ('Rating', r),
      if (title.network case final n?) ('Network', n),
      if (title.credit case final c?) (title.creditLabel ?? 'By', c),
      if (title.genres.isNotEmpty) ('Genres', title.genres.join(', ')),
      if (title.cast.isNotEmpty) ('Cast', title.cast.join(', ')),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(label, style: text.bodySmall?.copyWith(color: Palette.textMuted)),
                  ),
                  Expanded(child: Text(value, style: text.bodyMedium)),
                ],
              ),
            ),
          if (title.posterPath != null || title.backdropPath != null)
            Text(
              'Title data and artwork from TMDB',
              style: text.bodySmall?.copyWith(color: Palette.textFaint),
            ),
        ],
      ),
    );
  }
}
