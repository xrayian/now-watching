import 'media_title.dart';
import 'progress.dart';
import 'title_progress.dart';

enum FactKind {
  marathon,
  genre,
  binge,
  actor,
  creator,
  network,
  decade,
  oldest,
  longestFilm,
  anime,
  finishRate,
  liked,
  backlog,
  busiestMonth,
}

class WatchFact {
  const WatchFact({required this.kind, required this.eyebrow, required this.value, required this.caption});

  final FactKind kind;
  final String eyebrow;
  final String value;
  final String caption;
}

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

List<WatchFact> watchFacts(Map<String, MediaTitle> titles, Iterable<TitleProgress> entries, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final seen = <(MediaTitle, TitleProgress, int)>[];
  final finished = <(MediaTitle, TitleProgress)>[];
  final planned = <(MediaTitle, TitleProgress)>[];
  var started = 0;
  var liked = 0;
  for (final p in entries) {
    final t = titles[p.titleId];
    if (t == null) continue;
    if (p.rating > 0) liked++;
    final watched = t.isWatched(p);
    if (watched && !p.dropped) finished.add((t, p));
    if (t.isStarted(p)) started++;
    if (p.saved && !watched && !t.isStarted(p)) planned.add((t, p));
    final minutes = t.watchedMinutes(p);
    if (minutes > 0 || watched) seen.add((t, p, minutes));
  }

  final totalMinutes = seen.fold(0, (sum, s) => sum + s.$3);
  return [
    ?_marathon(totalMinutes),
    ?_topGenre(seen),
    ?_binge(seen),
    ?_topActor(seen),
    ?_topCreator(seen),
    ?_topNetwork(seen),
    ?_decade(seen),
    ?_oldest(seen, today),
    ?_longestFilm(seen),
    ?_anime(seen, totalMinutes),
    ?_finishRate(finished.length, started),
    ?_liked(liked),
    ?_backlog(planned),
    ?_busiestMonth(finished, today),
  ];
}

String _plural(int n, String one) => n == 1 ? '1 $one' : '$n ${one}s';

String _hours(int minutes) {
  final h = (minutes / 60).round();
  return h == 1 ? '1 hour' : '$h hours';
}

MapEntry<String, int>? _top(Map<String, int> counts, int minimum) {
  MapEntry<String, int>? best;
  for (final e in counts.entries) {
    if (best == null || e.value > best.value || (e.value == best.value && e.key.compareTo(best.key) < 0)) {
      best = e;
    }
  }
  return best != null && best.value >= minimum ? best : null;
}

Map<String, int> _tally(Iterable<Iterable<String>> groups) {
  final counts = <String, int>{};
  for (final group in groups) {
    for (final name in group.map((n) => n.trim()).where((n) => n.isNotEmpty).toSet()) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
  }
  return counts;
}

WatchFact? _marathon(int minutes) {
  if (minutes < 24 * 60) return null;
  final days = minutes / (24 * 60);
  return WatchFact(
    kind: FactKind.marathon,
    eyebrow: 'Back to back',
    value: days >= 10 ? '${days.round()} days' : '${days.toStringAsFixed(1)} days',
    caption: 'All your watching, played without a single break.',
  );
}

WatchFact? _topGenre(List<(MediaTitle, TitleProgress, int)> seen) {
  final top = _top(_tally(seen.map((s) => s.$1.genres)), 2);
  if (top == null) return null;
  return WatchFact(
    kind: FactKind.genre,
    eyebrow: 'Your genre',
    value: top.key,
    caption: 'Your most-watched genre, across ${_plural(top.value, 'title')}.',
  );
}

WatchFact? _binge(List<(MediaTitle, TitleProgress, int)> seen) {
  (MediaTitle, int, int)? best;
  for (final (t, p, minutes) in seen) {
    if (!t.isSeries) continue;
    final count = t.watchedCount(p);
    if (best == null || count > best.$2) best = (t, count, minutes);
  }
  if (best == null || best.$2 < 10) return null;
  return WatchFact(
    kind: FactKind.binge,
    eyebrow: 'Biggest run',
    value: best.$1.label,
    caption: '${_plural(best.$2, 'episode')} so far, about ${_hours(best.$3)} of viewing.',
  );
}

WatchFact? _topActor(List<(MediaTitle, TitleProgress, int)> seen) {
  final top = _top(_tally(seen.map((s) => s.$1.cast)), 2);
  if (top == null) return null;
  return WatchFact(
    kind: FactKind.actor,
    eyebrow: 'Familiar face',
    value: top.key,
    caption: 'Shows up in ${_plural(top.value, 'title')} you’ve watched.',
  );
}

WatchFact? _topCreator(List<(MediaTitle, TitleProgress, int)> seen) {
  final top = _top(_tally(seen.map((s) => (s.$1.credit ?? '').split(','))), 2);
  if (top == null) return null;
  return WatchFact(
    kind: FactKind.creator,
    eyebrow: 'Behind the camera',
    value: top.key,
    caption: 'Made ${_plural(top.value, 'title')} you’ve watched.',
  );
}

WatchFact? _topNetwork(List<(MediaTitle, TitleProgress, int)> seen) {
  final top = _top(_tally([for (final s in seen) if (s.$1.isSeries && s.$1.network != null) [s.$1.network!]]), 2);
  if (top == null) return null;
  return WatchFact(
    kind: FactKind.network,
    eyebrow: 'Home channel',
    value: top.key,
    caption: 'Where ${_plural(top.value, 'show')} you watch come from.',
  );
}

int? _yearOf(MediaTitle t) {
  final match = RegExp(r'\d{4}').firstMatch(t.year);
  return match == null ? null : int.parse(match.group(0)!);
}

WatchFact? _decade(List<(MediaTitle, TitleProgress, int)> seen) {
  final decades = <String, int>{};
  var dated = 0;
  for (final s in seen) {
    final year = _yearOf(s.$1);
    if (year == null) continue;
    dated++;
    final key = '${year ~/ 10 * 10}s';
    decades[key] = (decades[key] ?? 0) + 1;
  }
  if (dated < 3) return null;
  final top = _top(decades, 2);
  if (top == null) return null;
  final share = (top.value * 100 / dated).round();
  return WatchFact(
    kind: FactKind.decade,
    eyebrow: 'Your era',
    value: top.key,
    caption: '$share% of what you watch came out in that decade.',
  );
}

WatchFact? _oldest(List<(MediaTitle, TitleProgress, int)> seen, DateTime today) {
  (MediaTitle, int)? oldest;
  for (final s in seen) {
    final year = _yearOf(s.$1);
    if (year == null) continue;
    if (oldest == null || year < oldest.$2) oldest = (s.$1, year);
  }
  if (oldest == null || today.year - oldest.$2 < 15) return null;
  return WatchFact(
    kind: FactKind.oldest,
    eyebrow: 'Time travel',
    value: oldest.$1.label,
    caption: 'Your oldest watch, from ${oldest.$2}.',
  );
}

WatchFact? _longestFilm(List<(MediaTitle, TitleProgress, int)> seen) {
  MediaTitle? longest;
  for (final (t, p, _) in seen) {
    if (!t.isMovie || !p.movieWatched) continue;
    if (longest == null || (t.runtime ?? 0) > (longest.runtime ?? 0)) longest = t;
  }
  if (longest == null || (longest.runtime ?? 0) < 120) return null;
  return WatchFact(
    kind: FactKind.longestFilm,
    eyebrow: 'Longest sit',
    value: longest.label,
    caption: 'Your longest film so far, at ${formatRuntime(longest.runtime!)}.',
  );
}

WatchFact? _anime(List<(MediaTitle, TitleProgress, int)> seen, int totalMinutes) {
  if (totalMinutes < 600) return null;
  final anime = seen.where((s) => s.$1.anime).fold(0, (sum, s) => sum + s.$3);
  final share = (anime * 100 / totalMinutes).round();
  if (share < 5) return null;
  return WatchFact(
    kind: FactKind.anime,
    eyebrow: 'Anime share',
    value: '$share%',
    caption: 'of your watch time is anime, about ${_hours(anime)}.',
  );
}

WatchFact? _finishRate(int finished, int started) {
  if (started < 3) return null;
  final rate = (finished * 100 / started).round();
  return WatchFact(
    kind: FactKind.finishRate,
    eyebrow: 'Finisher',
    value: '$rate%',
    caption: 'of what you start, you see through to the end.',
  );
}

WatchFact? _liked(int liked) {
  if (liked < 3) return null;
  return WatchFact(
    kind: FactKind.liked,
    eyebrow: 'Thumbs up',
    value: '$liked',
    caption: 'titles you loved enough to rate.',
  );
}

WatchFact? _backlog(List<(MediaTitle, TitleProgress)> planned) {
  if (planned.isEmpty) return null;
  final minutes = planned.fold(0, (sum, x) {
    final t = x.$1;
    if (t.isMovie) return sum + (t.runtime ?? 0);
    return sum + t.allEpisodes.fold(0, (s, r) => s + r.episode.runtime);
  });
  if (minutes < 60) return null;
  return WatchFact(
    kind: FactKind.backlog,
    eyebrow: 'Up next',
    value: _hours(minutes),
    caption: 'to clear the ${_plural(planned.length, 'title')} on your plan-to-watch list.',
  );
}

WatchFact? _busiestMonth(List<(MediaTitle, TitleProgress)> finished, DateTime today) {
  final months = <DateTime, int>{};
  for (final (_, p) in finished) {
    final at = p.updatedAt;
    if (at == null) continue;
    final key = DateTime(at.year, at.month);
    months[key] = (months[key] ?? 0) + 1;
  }
  MapEntry<DateTime, int>? best;
  for (final e in months.entries) {
    if (best == null || e.value > best.value || (e.value == best.value && e.key.isAfter(best.key))) {
      best = e;
    }
  }
  if (best == null || best.value < 2) return null;
  final name = _monthNames[best.key.month - 1];
  return WatchFact(
    kind: FactKind.busiestMonth,
    eyebrow: 'Busiest month',
    value: best.key.year == today.year ? name : '$name ${best.key.year}',
    caption: 'You finished ${_plural(best.value, 'title')} that month.',
  );
}
