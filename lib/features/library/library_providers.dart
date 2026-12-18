import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/title_progress.dart';
import '../../domain/watch_facts.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';

enum LibrarySegment { watching, watched, saved, dropped }

extension LibrarySegmentLabel on LibrarySegment {
  String get label => switch (this) {
    LibrarySegment.watching => 'Watching',
    LibrarySegment.watched => 'Watched',
    LibrarySegment.saved => 'Plan to watch',
    LibrarySegment.dropped => 'Dropped',
  };
}

final librarySegmentProvider = NotifierProvider<LibrarySegmentNotifier, LibrarySegment>(
  LibrarySegmentNotifier.new,
);

class LibrarySegmentNotifier extends Notifier<LibrarySegment> {
  @override
  LibrarySegment build() => LibrarySegment.watching;

  void select(LibrarySegment value) => state = value;
}

class LibraryView {
  const LibraryView({
    required this.segments,
    required this.titlesWatched,
    required this.episodesWatched,
    required this.hoursWatched,
    required this.facts,
  });

  final Map<LibrarySegment, List<MediaTitle>> segments;
  final int titlesWatched;
  final int episodesWatched;
  final int hoursWatched;
  final List<WatchFact> facts;
}

final libraryViewProvider = FutureProvider<LibraryView>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final entries = ref.watch(libraryProvider.select((s) => s.entries));
  final sorted = entries.values.toList()
    ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  final segments = {for (final s in LibrarySegment.values) s: <MediaTitle>[]};
  var watchedTitles = 0;
  var episodes = 0;
  var minutes = 0;
  for (final p in sorted) {
    final t = titles[p.titleId];
    if (t == null) continue;
    final watched = t.isWatched(p);
    if (watched) watchedTitles++;
    if (t.isSeries) episodes += t.watchedCount(p);
    minutes += t.watchedMinutes(p);
    if (p.dropped) {
      segments[LibrarySegment.dropped]!.add(t);
    } else if (watched) {
      segments[LibrarySegment.watched]!.add(t);
    } else if (t.isStarted(p)) {
      segments[LibrarySegment.watching]!.add(t);
    }
    if (p.saved && !watched) segments[LibrarySegment.saved]!.add(t);
  }
  return LibraryView(
    segments: segments,
    titlesWatched: watchedTitles,
    episodesWatched: episodes,
    hoursWatched: minutes ~/ 60,
    facts: watchFacts(titles, entries.values),
  );
});

enum DiaryFilter { all, series, films, anime }

extension DiaryFilterLabel on DiaryFilter {
  String get label => switch (this) {
    DiaryFilter.all => 'All',
    DiaryFilter.series => 'Series',
    DiaryFilter.films => 'Films',
    DiaryFilter.anime => 'Anime',
  };

  bool matches(MediaTitle t) => switch (this) {
    DiaryFilter.all => true,
    DiaryFilter.series => t.isSeries && !t.anime,
    DiaryFilter.films => t.isMovie && !t.anime,
    DiaryFilter.anime => t.anime,
  };
}

final diaryFilterProvider = NotifierProvider<DiaryFilterNotifier, DiaryFilter>(
  DiaryFilterNotifier.new,
);

class DiaryFilterNotifier extends Notifier<DiaryFilter> {
  @override
  DiaryFilter build() => DiaryFilter.all;

  void select(DiaryFilter value) => state = value;
}

class DiaryEntry {
  const DiaryEntry({required this.title, required this.liked, required this.disliked});

  final MediaTitle title;
  final bool liked;
  final bool disliked;
}

class DiaryMonth {
  const DiaryMonth({
    required this.month,
    required this.entries,
    required this.minutes,
    required this.episodes,
  });

  final DateTime? month;
  final List<DiaryEntry> entries;
  final int minutes;
  final int episodes;
}

class WatchDiary {
  const WatchDiary({required this.months, required this.genres, required this.total});

  final List<DiaryMonth> months;
  final List<({String name, int count})> genres;
  final int total;

  String? get topGenre => genres.firstOrNull?.name;

  bool get isEmpty => months.isEmpty;
}

final watchDiaryProvider = FutureProvider<WatchDiary>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final entries = ref.watch(libraryProvider.select((s) => s.entries));
  final filter = ref.watch(diaryFilterProvider);
  final watched = [
    for (final p in entries.values)
      if (titles[p.titleId] case final t?
          when !p.dropped && t.isWatched(p) && filter.matches(t))
        (t, p),
  ]..sort((a, b) => (b.$2.updatedAt ?? DateTime(0)).compareTo(a.$2.updatedAt ?? DateTime(0)));

  final grouped = <DateTime?, List<(MediaTitle, TitleProgress)>>{};
  final genres = <String, int>{};
  for (final item in watched) {
    final at = item.$2.updatedAt;
    final key = at == null ? null : DateTime(at.year, at.month);
    grouped.putIfAbsent(key, () => []).add(item);
    for (final g in item.$1.genres) {
      genres[g] = (genres[g] ?? 0) + 1;
    }
  }

  final months = [
    for (final e in grouped.entries)
      DiaryMonth(
        month: e.key,
        entries: [
          for (final (t, p) in e.value)
            DiaryEntry(title: t, liked: p.rating > 0, disliked: p.rating < 0),
        ],
        minutes: e.value.fold(0, (sum, x) => sum + x.$1.watchedMinutes(x.$2)),
        episodes: e.value.fold(0, (sum, x) => sum + (x.$1.isSeries ? x.$1.watchedCount(x.$2) : 0)),
      ),
  ];

  final top = genres.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  return WatchDiary(
    months: months,
    genres: [for (final g in top.take(5)) (name: g.key, count: g.value)],
    total: watched.length,
  );
});
