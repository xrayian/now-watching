import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_icons/simple_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/title_progress.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/ratings_providers.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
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
        SliverAppBar(
          pinned: true,
          expandedHeight: 232,
          toolbarHeight: 56,
          automaticallyImplyLeading: false,
          backgroundColor: Palette.black,
          surfaceTintColor: Colors.transparent,
          leading: const _HeaderButton(child: AppBackButton()),
          flexibleSpace: LayoutBuilder(
            builder: (context, box) {
              final min = top + 56;
              final t = ((box.maxHeight - min) / (232 + top - min)).clamp(0.0, 1.0);
              return Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: t,
                    child: PosterArt(title: title, useBackdrop: true, showName: false, radius: 0),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x99000000), Color(0x00000000), Palette.black],
                        stops: [0, 0.4, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 60,
                    right: 16,
                    top: top,
                    height: 56,
                    child: Opacity(
                      opacity: ((0.35 - t) / 0.35).clamp(0.0, 1.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(18),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              Text(title.name, style: AppTheme.display(28, spacing: -0.28)),
              const SizedBox(height: 8),
              Text(
                [title.year, ?title.rating, title.kindLabel, title.lengthLabel].join(' · '),
                style: const TextStyle(fontSize: 13, color: Palette.textSecondary),
              ),
              _Scores(title: title),
              const SizedBox(height: 16),
              _PrimaryActions(title: title, progress: p),
              const SizedBox(height: 16),
              _Overview(text: title.overview),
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
                Pressable(
                  scale: 0.98,
                  onTap: () => context.push('/franchise/${franchise.id}'),
                  child: Container(
                    margin: const EdgeInsets.only(top: 8),
                    height: 64,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GradientArt(colors: franchise.palette),
                        const ColoredBox(color: Color(0x66000000)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.layers, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Part of ${franchise.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleSmall,
                                    ),
                                    Text(
                                      '${franchise.items.length} titles',
                                      style: const TextStyle(fontSize: 12, color: Palette.textSoft),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(LucideIcons.chevronRight, size: 20),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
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
                      Icon(LucideIcons.info, size: 18, color: Palette.accentSoft),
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: SegmentTabs<TitleTab>(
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
        SliverToBoxAdapter(child: SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom)),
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
    final released = season.released;
    final done = released.where((e) => p?.hasEpisode(season.number, e.number) ?? false).length;
    final all = done == released.length && done > 0;
    final library = ref.read(libraryProvider.notifier);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _SeasonButton(
            season: season,
            onTap: title.seasons.length < 2 ? null : () => _pickSeason(context, ref, p, season.number),
          ),
        ),
      ),
      if (released.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SegmentedProgress(
                        done: [for (final e in released) p?.hasEpisode(season.number, e.number) ?? false],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        all ? 'All ${released.length} watched' : '$done of ${released.length} watched',
                        style: const TextStyle(fontSize: 12, color: Palette.textSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    library.setSeason(title, season.number, !all);
                    showUndoable(
                      context,
                      ref,
                      all ? 'Unmarked ${season.displayName}' : 'Marked ${season.displayName} as watched',
                    );
                  },
                  child: Text(all ? 'Unmark all' : 'Mark all watched'),
                ),
              ],
            ),
          ),
        ),
      if (season.episodes.isEmpty)
        SliverToBoxAdapter(
          child: MessageState(
            icon: LucideIcons.calendarClock,
            title: upcomingLabel(season),
            body: 'Episodes show up here once they’re listed.',
          ),
        ),
      SliverList.builder(
        itemCount: season.episodes.length,
        itemBuilder: (_, i) => FadeSlideIn(
          key: ValueKey('${season.number}:${season.episodes[i].number}'),
          delay: Duration(milliseconds: 25 * i.clamp(0, 8)),
          offset: 8,
          child: _EpisodeRow(
            title: title,
            ep: EpisodeRef(season, season.episodes[i]),
            progress: p,
          ),
        ),
      ),
    ];
  }

  void _pickSeason(BuildContext context, WidgetRef ref, TitleProgress? p, int current) {
    final view = ref.read(titleViewProvider(title.id).notifier);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Palette.surface,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Seasons', style: AppTheme.display(22)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(sheet).bottom),
              children: [
                for (final s in title.seasons)
                  _SeasonTile(
                    season: s,
                    watched: s.released.where((e) => p?.hasEpisode(s.number, e.number) ?? false).length,
                    selected: s.number == current,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      view.selectSeason(s.number);
                      Navigator.pop(sheet);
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
          if (!watched && r != null) ...[
            ProgressLine(value: title.progressFraction(p)),
            const SizedBox(height: 6),
            Text(
              'Stopped at ${formatClock(r.seconds)} of ${formatRuntime(title.runtime ?? 0)}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 46,
            child: FadeThrough(
              child: watched
                  ? OutlinedButton.icon(
                      key: const ValueKey(true),
                      onPressed: () {
                        library.setMovieWatched(title, false);
                        showUndoable(context, ref, 'Unmarked ${title.label}');
                      },
                      icon: Icon(LucideIcons.circleCheck, color: Palette.accent),
                      label: const Text('Watched'),
                    )
                  : FilledButton.icon(
                      key: const ValueKey(false),
                      onPressed: () => markNextStep(context, ref, title),
                      icon: const Icon(LucideIcons.circleCheck),
                      label: const Text('Mark as watched'),
                    ),
            ),
          ),
          if (!watched) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => showMovieResumeSheet(context, title),
                icon: const Icon(LucideIcons.timer),
                label: Text(r == null ? 'Stopped partway' : 'Change where I stopped'),
              ),
            ),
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
    final started = title.isStarted(p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (started) ...[
          ProgressLine(value: title.progressFraction(p)),
          const SizedBox(height: 6),
          Text(
            '${title.watchedCount(p)} of ${title.episodeCount} episodes · ${title.leftLine(p)}',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
        ],
        Semantics(
          button: true,
          label: 'Up next, ${next.code}, ${next.episode.title}',
          excludeSemantics: true,
          child: Pressable(
            scale: 0.98,
            onTap: () => showEpisodeSheet(context, title, next),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Text(
                    started ? 'UP NEXT' : 'START WITH',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Palette.accentSoft,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${next.code} · ${next.episode.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                  ),
                  const Icon(LucideIcons.info, size: 18, color: Palette.textMuted),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 46,
          child: FilledButton.icon(
            onPressed: () => markEpisode(context, ref, title, next),
            icon: const Icon(LucideIcons.circleCheck),
            label: Text('Mark ${next.code} watched'),
          ),
        ),
        if (!started) ...[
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
          icon: saved ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
          label: 'Planned',
          active: saved,
          onTap: () => togglePlanned(context, ref, title),
        ),
        _IconAction(
          icon: rating < 0 ? LucideIcons.thumbsDown : LucideIcons.thumbsUp,
          label: switch (rating) {
            1 => 'Liked',
            -1 => 'Not for me',
            _ => 'Rate',
          },
          active: rating != 0,
          onTap: () => showRatingSheet(context, ref, title, rating),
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
        child: Pressable(
          scale: 0.9,
          onTap: onTap,
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PopSwitcher(child: Icon(icon, key: ValueKey((icon, active)), size: 24, color: color)),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                ),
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
    final out = ep.season.isEpisodeOut(ep.episode);
    final airs = ep.episode.airDate ?? ep.season.airDate;
    final hideSpoilers = ref.watch(settingsProvider.select((x) => x.hideSpoilers));
    final next = title.nextEpisode(p);
    final reached = watched || (next != null && next.season.number == s && next.episode.number == e);
    final r = p?.resume;
    final text = Theme.of(context).textTheme;
    final hidden = hideSpoilers && !reached;
    final resumeHere = r != null && r.isAt(s, e);
    return InkWell(
      onTap: () => showEpisodeSheet(context, title, ep),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 124,
                  height: 70,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (ep.episode.still case final still? when !hidden)
                          NetImage(url: still)
                        else
                          GradientArt(colors: title.palette),
                        const ColoredBox(color: Color(0x33000000)),
                        Center(
                          child: Text('$e', style: AppTheme.display(26).copyWith(color: const Color(0xE6FFFFFF))),
                        ),
                        if (resumeHere || watched)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: ProgressLine(
                              value: watched
                                  ? 1
                                  : ep.episode.runtime == 0
                                      ? 0
                                      : (r?.seconds ?? 0) / (ep.episode.runtime * 60),
                              height: 4,
                              radius: 0,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ep.episode.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        !out
                            ? (airs == null ? 'Not out yet' : 'Airs ${formatAirDate(airs)}')
                            : resumeHere
                            ? 'Stopped at ${formatClock(r.seconds)} · ${formatRuntime(ep.episode.runtime)}'
                            : formatRuntime(ep.episode.runtime),
                        style: !out ? text.bodySmall?.copyWith(color: Palette.accentSoft) : text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!out)
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(LucideIcons.calendarClock, size: 20, color: Palette.textMuted),
                  )
                else
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Tooltip(
                    message: watched ? 'Unmark ${ep.code}' : 'Mark ${ep.code} watched',
                    child: Pressable(
                      scale: 0.85,
                      onTap: () {
                        if (watched) {
                          ref.read(libraryProvider.notifier).setEpisodes(title, s, [e], false);
                          showUndoable(context, ref, 'Unmarked ${ep.code}');
                        } else {
                          markEpisode(context, ref, title, ep);
                        }
                      },
                      child: Center(
                        child: PopSwitcher(
                          child: watched
                              ? Container(
                                  key: const ValueKey(true),
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Palette.accent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(LucideIcons.check, size: 18, color: Palette.accentInk),
                                )
                              : Container(
                                  key: const ValueKey(false),
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Palette.outlineStrong, width: 2),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (hidden || ep.episode.overview.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                hidden ? 'Synopsis hidden until you get here' : ep.episode.overview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(
                  color: Palette.textSecondary,
                  fontStyle: hidden ? FontStyle.italic : null,
                ),
              ),
            ),
            ],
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
          childAspectRatio: 108 / 158,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => PosterCard(title: list[i], width: null, height: null),
      ),
    );
  }
}

class _Scores extends ConsumerWidget {
  const _Scores({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scores = ref.watch(reviewScoresProvider(title.id)).value;
    final pills = [
      if (scores?.imdbRating case final r?)
        _ScorePill(
          icon: SimpleIcons.imdb,
          color: const Color(0xFFF5C518),
          value: r.toStringAsFixed(1),
          url: scores?.imdbUrl,
          semantics: 'IMDb rating ${r.toStringAsFixed(1)} out of 10',
        ),
      if (scores?.rottenTomatoes case final r?)
        _ScorePill(
          icon: SimpleIcons.rottentomatoes,
          color: const Color(0xFFFA320A),
          value: '$r%',
          semantics: 'Rotten Tomatoes $r percent',
        ),
      if (scores?.metacritic case final m?)
        _ScorePill(
          icon: SimpleIcons.metacritic,
          color: Palette.text,
          value: '$m',
          semantics: 'Metacritic $m out of 100',
        ),
      if (scores?.malScore case final m?)
        _ScorePill(
          icon: SimpleIcons.myanimelist,
          color: Palette.text,
          value: m.toStringAsFixed(2),
          url: scores?.malUrl,
          semantics: 'MyAnimeList score ${m.toStringAsFixed(2)} out of 10',
        ),
      if (scores?.aniListScore case final a?)
        _ScorePill(
          icon: SimpleIcons.anilist,
          color: const Color(0xFF02A9FF),
          value: '$a%',
          url: scores?.aniListUrl,
          semantics: 'AniList score $a percent',
        ),
    ];
    return AnimatedSize(
      duration: Motion.of(context, Motion.medium),
      curve: Motion.standard,
      alignment: Alignment.topLeft,
      child: pills.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(spacing: 6, runSpacing: 6, children: pills),
            ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({
    required this.icon,
    required this.color,
    required this.value,
    required this.semantics,
    this.url,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String semantics;
  final String? url;

  Future<void> _open() async {
    final uri = Uri.tryParse(url ?? '');
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = url != null;
    return Semantics(
      label: semantics,
      button: link,
      excludeSemantics: true,
      child: Material(
        color: Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Palette.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: link ? _open : null,
          child: SizedBox(
            height: 26,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: color),
                  const SizedBox(width: 6),
                  Text(
                    value,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Palette.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scores = ref.watch(reviewScoresProvider(title.id)).value;
    final credits = [
      if (title.posterPath != null || title.backdropPath != null) 'Title data and artwork from TMDB',
      if (scores?.malScore != null) 'Anime scores from MyAnimeList',
      if (scores?.aniListScore != null) 'Anime scores from AniList',
      if (scores?.imdbRating != null || scores?.rottenTomatoes != null || scores?.metacritic != null)
        'IMDb, Rotten Tomatoes and Metacritic scores via OMDb',
    ];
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
          for (final line in credits)
            Text(line, style: text.bodySmall?.copyWith(color: Palette.textFaint)),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
        child: Center(child: child),
      ),
    );
  }
}

class _Overview extends StatefulWidget {
  const _Overview({required this.text});

  final String text;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: Palette.textSoft, height: 1.55);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: 3,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return GestureDetector(
          onTap: long ? () => setState(() => _open = !_open) : null,
          child: AnimatedSize(
            duration: Motion.of(context, Motion.medium),
            curve: Motion.standard,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.text,
                  maxLines: _open ? null : 3,
                  overflow: _open ? null : TextOverflow.ellipsis,
                  style: style,
                ),
                if (long)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _open ? 'Less' : 'More',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Palette.text),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SeasonButton extends StatelessWidget {
  const _SeasonButton({required this.season, required this.onTap});

  final Season season;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: enabled,
      label: '${season.displayName}, ${seasonLine(season)}${enabled ? ', change season' : ''}',
      excludeSemantics: true,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: BoxDecoration(
            color: Palette.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: enabled ? Palette.outlineStrong : Palette.glassBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      season.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      seasonLine(season),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: season.isAnnounced ? Palette.accentSoft : Palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled) ...[
                const SizedBox(width: 8),
                Text('Seasons', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.accent)),
                const SizedBox(width: 2),
                Icon(LucideIcons.chevronDown, size: 18, color: Palette.accent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String seasonLine(Season s) {
  if (s.isAnnounced) return upcomingLabel(s);
  final released = s.released.length;
  final count = released == 1 ? '1 episode' : '$released episodes';
  return [
    if (s.subtitle case final sub?) sub,
    if (released < s.episodes.length) '$count out of ${s.episodes.length}' else count,
    if (s.airDate case final d?) '${d.year}',
  ].join(' · ');
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile({
    required this.season,
    required this.watched,
    required this.selected,
    required this.onTap,
  });

  final Season season;
  final int watched;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = season.released.length;
    final done = total > 0 && watched == total;
    final upcoming = season.isAnnounced;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: selected ? Palette.accentGlow : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          season.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: upcoming
                                ? Palette.textSecondary
                                : selected
                                ? Palette.accentSoft
                                : Palette.text,
                          ),
                        ),
                      ),
                      if (upcoming) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Palette.outlineStrong),
                          ),
                          child: const Text(
                            'Upcoming',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Palette.textSoft),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (upcoming)
                    Text(seasonLine(season), style: const TextStyle(fontSize: 12, color: Palette.textSoft))
                  else
                    Row(
                      children: [
                        SizedBox(
                          width: 96,
                          child: ProgressLine(value: total == 0 ? 0 : watched / total),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            [
                              done ? 'All $total watched' : '$watched of $total watched',
                              if (season.subtitle case final sub?) sub,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Palette.textSoft),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (selected) Icon(LucideIcons.check, size: 20, color: Palette.accent),
          ],
        ),
      ),
    );
  }
}

void showRatingSheet(BuildContext context, WidgetRef ref, MediaTitle title, int current) {
  final library = ref.read(libraryProvider.notifier);
  void pick(BuildContext sheet, int value) {
    HapticFeedback.selectionClick();
    final next = value == current ? 0 : value;
    library.setRating(title.id, next);
    Navigator.pop(sheet);
    showNote(
      context,
      switch (next) {
        1 => 'You liked ${title.label}',
        -1 => '${title.label} marked as not for you',
        _ => 'Rating cleared',
      },
    );
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: Palette.surface,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(sheet).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Did you like it?', style: AppTheme.display(22)),
          const SizedBox(height: 4),
          Text(
            'This shapes what we pick for you next.',
            style: Theme.of(sheet).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _RatingChoice(
                  icon: LucideIcons.thumbsUp,
                  label: 'I liked it',
                  selected: current == 1,
                  onTap: () => pick(sheet, 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RatingChoice(
                  icon: LucideIcons.thumbsDown,
                  label: 'Not for me',
                  selected: current == -1,
                  onTap: () => pick(sheet, -1),
                ),
              ),
            ],
          ),
          if (current != 0) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => pick(sheet, current),
                child: const Text('Clear rating'),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _RatingChoice extends StatelessWidget {
  const _RatingChoice({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.short),
          curve: Motion.standard,
          height: 112,
          decoration: BoxDecoration(
            color: selected ? Palette.accentGlow : Palette.surfaceHigh,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? Palette.accent : Palette.glassBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: selected ? Palette.accent : Palette.text),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? Palette.accentSoft : Palette.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
