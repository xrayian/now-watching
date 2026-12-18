import 'dart:math' as math;

import 'media_title.dart';
import 'progress.dart';
import 'title_progress.dart';

List<String> tasteGenres(Iterable<String> genres) => {
  for (final g in genres)
    ...switch (g) {
      'Action & Adventure' => ['Action', 'Adventure'],
      'Sci-Fi & Fantasy' => ['Science Fiction', 'Fantasy'],
      'War & Politics' => ['War'],
      'Kids' => ['Family'],
      'TV Movie' || 'News' || 'Talk' || 'Reality' || 'Soap' => <String>[],
      _ => [g],
    },
}.toList();

class Seed {
  const Seed({required this.title, required this.weight, required this.verb});

  final MediaTitle title;
  final double weight;
  final String verb;

  String get reason => 'Because you $verb ${title.label}';
}

class TasteProfile {
  TasteProfile._(this.genres, this.anime, this.series, this.seeds, this.disliked, this.excluded);

  factory TasteProfile.from(Map<String, MediaTitle> titles, Map<String, TitleProgress> library, Set<String> dismissed) {
    final genres = <String, double>{};
    var anime = 0.0;
    var series = 0.0;
    var total = 0.0;
    final seeds = <Seed>[];
    final disliked = <String>{};
    final excluded = <String>{...dismissed};
    final recent = library.values.toList()
      ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
    for (final (i, p) in recent.indexed) {
      final t = titles[p.titleId];
      if (t == null) continue;
      final started = t.isStarted(p);
      if (started || p.dropped || p.saved || p.rating != 0) excluded.add(t.id);
      final watched = t.isWatched(p);
      final (weight, verb) = switch (p) {
        _ when p.rating < 0 => (-2.0, ''),
        _ when p.dropped => (-1.0, ''),
        _ when p.rating > 0 => (3.0, 'liked'),
        _ when watched => (2.0, 'watched'),
        _ when started => (1.5, 'are watching'),
        _ when p.saved => (0.8, 'planned'),
        _ => (0.0, ''),
      };
      if (weight == 0) continue;
      if (weight < 0) disliked.add(t.id);
      final recency = 1 / (1 + i * 0.08);
      for (final g in tasteGenres(t.genres)) {
        genres[g] = (genres[g] ?? 0) + weight * recency;
      }
      if (weight > 0) {
        total += weight;
        if (t.anime) anime += weight;
        if (t.isSeries) series += weight;
        seeds.add(Seed(title: t, weight: weight * recency, verb: verb));
      }
    }
    final top = genres.values.fold(0.0, (a, b) => math.max(a, b));
    return TasteProfile._(
      {for (final e in genres.entries) e.key: top <= 0 ? 0 : e.value / top},
      total == 0 ? 0 : anime / total,
      total == 0 ? 0.5 : series / total,
      seeds..sort((a, b) => b.weight.compareTo(a.weight)),
      disliked,
      excluded,
    );
  }

  final Map<String, double> genres;
  final double anime;
  final double series;
  final List<Seed> seeds;
  final Set<String> disliked;
  final Set<String> excluded;

  bool get isEmpty => seeds.isEmpty;

  List<String> get topGenres {
    final sorted = genres.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted) e.key];
  }

  double genreFit(MediaTitle t) {
    final g = tasteGenres(t.genres);
    if (g.isEmpty) return 0;
    final values = [for (final x in g) genres[x] ?? 0]..sort((a, b) => b.compareTo(a));
    return values.take(3).fold(0.0, (sum, v) => sum + v) / math.min(3, values.length);
  }

  double quality(MediaTitle t) {
    final s = t.score;
    if (s == null || t.votes < 30) return 0;
    final confidence = math.min(1.0, math.log(1 + t.votes) / math.log(5000));
    return ((s - 6.5) / 2.5).clamp(-1.0, 1.0) * confidence;
  }

  double fit(MediaTitle t) {
    var score = genreFit(t) * 2 + quality(t) * 1.2;
    if (t.anime) score += (anime - 0.25) * 1.5;
    score += ((t.isSeries ? series : 1 - series) - 0.5) * 0.6;
    return score;
  }
}

class Suggestion {
  const Suggestion({required this.title, required this.reason, required this.score});

  final MediaTitle title;
  final String reason;
  final double score;
}

class ForYouRanker {
  ForYouRanker(this.profile);

  final TasteProfile profile;
  final _votes = <String, double>{};
  final _bestSeed = <String, (Seed, double)>{};
  final _titles = <String, MediaTitle>{};
  final _penalty = <String, double>{};

  bool allowed(MediaTitle t) => !profile.excluded.contains(t.id) && (t.posterPath != null || t.backdropPath != null);

  void addRecommendations(Seed seed, List<MediaTitle> recs) {
    for (final (i, t) in recs.indexed) {
      if (!allowed(t)) continue;
      final w = seed.weight * (1 - math.min(i, 30) / 40);
      _titles[t.id] = t;
      _votes[t.id] = (_votes[t.id] ?? 0) + w;
      final best = _bestSeed[t.id];
      if (best == null || best.$2 < w) _bestSeed[t.id] = (seed, w);
    }
  }

  void addDisliked(List<MediaTitle> recs) {
    for (final t in recs) {
      _penalty[t.id] = (_penalty[t.id] ?? 0) + 1;
    }
  }

  void addPool(List<MediaTitle> pool) {
    for (final t in pool) {
      if (allowed(t)) _titles.putIfAbsent(t.id, () => t);
    }
  }

  double scoreOf(MediaTitle t) =>
      math.log(1 + (_votes[t.id] ?? 0)) * 2.2 + profile.fit(t) - (_penalty[t.id] ?? 0) * 1.5;

  String reasonOf(MediaTitle t) {
    final seed = _bestSeed[t.id]?.$1;
    if (seed != null) return seed.reason;
    final match = tasteGenres(t.genres).where((g) => (profile.genres[g] ?? 0) > 0.3).firstOrNull;
    if (match != null) return 'Because you watch ${match.toLowerCase()}';
    return 'Highly rated';
  }

  Suggestion suggest(MediaTitle t) => Suggestion(title: t, reason: reasonOf(t), score: scoreOf(t));

  List<Suggestion> ranked() {
    final out = [for (final t in _titles.values) suggest(t)]..sort((a, b) => b.score.compareTo(a.score));
    return out;
  }

  List<MediaTitle> rerank(Iterable<MediaTitle> titles, {Set<String> skip = const {}}) {
    final list = [
      for (final t in titles)
        if (allowed(t) && !skip.contains(t.id)) t,
    ];
    final seen = <String>{};
    list.retainWhere((t) => seen.add(t.id));
    list.sort((a, b) => scoreOf(b).compareTo(scoreOf(a)));
    return list;
  }
}
