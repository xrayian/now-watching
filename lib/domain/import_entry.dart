import 'media_title.dart';
import 'progress.dart';
import 'title_progress.dart';
import 'user_settings.dart';

enum ImportSource { myAnimeList, aniList, trakt, letterboxd, imdb }

extension ImportSourceLabel on ImportSource {
  String get label => switch (this) {
    ImportSource.myAnimeList => 'MyAnimeList',
    ImportSource.aniList => 'AniList',
    ImportSource.trakt => 'Trakt',
    ImportSource.letterboxd => 'Letterboxd',
    ImportSource.imdb => 'IMDb',
  };
}

enum ImportStatus { watched, watching, paused, planned, dropped }

class ImportException implements Exception {
  const ImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImportEntry {
  const ImportEntry({
    required this.name,
    required this.status,
    this.altNames = const [],
    this.year = '',
    this.series,
    this.anime = false,
    this.imdbId,
    this.tmdbId,
    this.progress = 0,
    this.episodes = const {},
    this.score = 0,
  });

  final String name;
  final ImportStatus status;
  final List<String> altNames;
  final String year;
  final bool? series;
  final bool anime;
  final String? imdbId;
  final String? tmdbId;
  final int progress;
  final Set<String> episodes;
  final double score;

  int get liking => score <= 0
      ? 0
      : score >= 7
      ? 1
      : score <= 4
      ? -1
      : 0;

  int? get seasonHint => seasonFromName(name);

  List<String> get searchNames {
    final seen = <String>{};
    return [
      for (final n in [name, ...altNames])
        if (baseName(n).isNotEmpty && seen.add(normalizeName(baseName(n)))) baseName(n),
    ];
  }

  static final _ordinal = RegExp(r'\b(\d+)(?:st|nd|rd|th)\s+season\b', caseSensitive: false);
  static final _season = RegExp(r'\bseason\s+(\d+)\b', caseSensitive: false);
  static final _trailing = RegExp(
    r'[\s:\-–]*(?:\b\d+(?:st|nd|rd|th)\s+season\b|\bseason\s+\d+\b|\bpart\s+\d+\b|\bcour\s+\d+\b|\bfinal\s+season\b).*$',
    caseSensitive: false,
  );

  static int? seasonFromName(String name) {
    final m = _ordinal.firstMatch(name) ?? _season.firstMatch(name);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  static String baseName(String name) => name.replaceFirst(_trailing, '').trim();

  static String normalizeName(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

enum ImportChange { added, updated, unchanged, kept }

class ImportMatch {
  const ImportMatch({
    required this.entry,
    required this.title,
    required this.before,
    required this.after,
    required this.change,
    this.include = true,
  });

  final ImportEntry entry;
  final MediaTitle title;
  final TitleProgress? before;
  final TitleProgress after;
  final ImportChange change;
  final bool include;

  bool get isConflict => change == ImportChange.updated && before != null && !before!.isEmpty;

  ImportMatch withInclude(bool value) => ImportMatch(
    entry: entry,
    title: title,
    before: before,
    after: after,
    change: change,
    include: value,
  );
}

Season? seasonFor(MediaTitle title, ImportEntry entry) {
  if (title.seasons.isEmpty) return null;
  final hint = entry.seasonHint;
  if (hint != null) {
    for (final s in title.seasons) {
      if (s.number == hint) return s;
    }
    return null;
  }
  final year = int.tryParse(entry.year);
  if (year == null || !entry.anime) return title.seasons.first;
  for (final s in title.seasons) {
    if (s.airDate?.year == year) return s;
  }
  final first = title.seasons.first;
  final firstYear = first.airDate?.year;
  if (firstYear != null && (firstYear - year).abs() <= 1) return first;
  return null;
}

Set<String> importedEpisodes(MediaTitle title, ImportEntry entry) {
  if (title.isMovie) return const {};
  if (entry.episodes.isNotEmpty) return entry.episodes;
  final whole = !entry.anime && entry.seasonHint == null;
  if (whole) {
    return entry.status == ImportStatus.watched ? title.allEpisodeKeys() : const {};
  }
  final season = seasonFor(title, entry);
  if (season == null) return const {};
  final released = season.released;
  final count = entry.status == ImportStatus.watched
      ? released.length
      : entry.progress.clamp(0, released.length);
  return {for (final e in released.take(count)) TitleProgress.key(season.number, e.number)};
}

ImportMatch planImport({
  required ImportEntry entry,
  required MediaTitle title,
  required TitleProgress? before,
  required SyncRule rule,
  TitleProgress? current,
}) {
  final base = current ?? before ?? TitleProgress(titleId: title.id);
  final tracked = before != null && !before.isEmpty;
  if (tracked && rule == SyncRule.appWins) {
    return ImportMatch(
      entry: entry,
      title: title,
      before: before,
      after: base,
      change: ImportChange.kept,
      include: false,
    );
  }
  final keys = importedEpisodes(title, entry);
  final watchedMovie = title.isMovie && entry.status == ImportStatus.watched;
  final hasProgress = keys.isNotEmpty || watchedMovie;
  final wantsSave = entry.status == ImportStatus.planned ||
      (entry.status == ImportStatus.watching && !hasProgress);
  final after = base.copyWith(
    episodes: keys.isEmpty ? base.episodes : {...base.episodes, ...keys},
    movieWatched: base.movieWatched || watchedMovie,
    saved: base.saved || (wantsSave && !title.isWatched(base) && !base.movieWatched),
    dropped: base.dropped || entry.status == ImportStatus.dropped,
    rating: base.rating != 0 ? base.rating : entry.liking,
  );
  final origin = before ?? TitleProgress(titleId: title.id);
  final same = after.episodes.length == origin.episodes.length &&
      after.movieWatched == origin.movieWatched &&
      after.saved == origin.saved &&
      after.dropped == origin.dropped &&
      after.rating == origin.rating;
  final change = same
      ? ImportChange.unchanged
      : tracked
      ? ImportChange.updated
      : ImportChange.added;
  return ImportMatch(
    entry: entry,
    title: title,
    before: before,
    after: after,
    change: change,
    include: change != ImportChange.unchanged,
  );
}
