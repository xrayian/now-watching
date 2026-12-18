import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/franchise.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../domain/title_progress.dart';
import 'catalog_providers.dart';
import 'library_notifier.dart';

class FranchiseStanding {
  const FranchiseStanding({
    required this.franchise,
    required this.watched,
    required this.reason,
    this.score = 0,
  });

  final Franchise franchise;
  final int watched;
  final String reason;
  final double score;

  int get total => franchise.items.length;
  bool get started => watched > 0;
  bool get complete => watched >= total;
}

bool franchiseItemDone(String id, Map<String, TitleProgress> library, Map<String, MediaTitle> titles) {
  final p = library[id];
  if (p == null) return false;
  final t = titles[id];
  if (t != null) return t.isWatched(p);
  return p.movieWatched;
}

final franchiseStandingsProvider = FutureProvider<List<FranchiseStanding>>((ref) async {
  final franchises = await ref.watch(franchisesProvider.future);
  final titles = await ref.watch(knownTitlesProvider.future);
  final library = ref.watch(libraryProvider.select((s) => s.entries));

  final genreCounts = <String, int>{};
  var watchedTitles = 0;
  var watchedAnime = 0;
  for (final p in library.values) {
    final t = titles[p.titleId];
    if (t == null || p.dropped || !(t.isWatched(p) || t.isInProgress(p))) continue;
    watchedTitles++;
    if (t.anime) watchedAnime++;
    for (final g in t.genres) {
      genreCounts[g] = (genreCounts[g] ?? 0) + 1;
    }
  }
  final genreTotal = genreCounts.values.fold(0, (a, b) => a + b);
  final animeShare = watchedTitles == 0 ? 0.0 : watchedAnime / watchedTitles;

  FranchiseStanding stand(Franchise f) {
    final watched = f.items.where((id) => franchiseItemDone(id, library, titles)).length;
    var score = f.popularity / 10;
    String? reason;
    if (watched > 0 && watched < f.items.length) {
      score += 60 + 30 * watched / f.items.length;
      reason = 'You have seen $watched of ${f.items.length}';
    }
    if (genreTotal > 0) {
      const weights = [1.0, 0.7, 0.5];
      var affinity = 0.0;
      String? best;
      var bestShare = 0.0;
      for (final (i, g) in f.genres.take(3).indexed) {
        final share = (genreCounts[g] ?? 0) / genreTotal;
        affinity += share * weights[i];
        if (share > bestShare) {
          bestShare = share;
          best = g;
        }
      }
      score += 60 * affinity;
      if (reason == null && best != null && bestShare > 0.08) reason = 'Because you watch $best';
    }
    if (f.anime) {
      score += 25 * animeShare;
      if (reason == null && animeShare > 0.3) reason = 'Because you watch anime';
    }
    return FranchiseStanding(
      franchise: f,
      watched: watched,
      reason: reason ?? (f.rank == null ? 'Popular' : 'Top ${f.rank} worldwide'),
      score: score,
    );
  }

  return [for (final f in franchises) stand(f)];
});

final popularFranchisesProvider = FutureProvider<List<FranchiseStanding>>((ref) async {
  final all = await ref.watch(franchiseStandingsProvider.future);
  final ranked = [...all]..sort((a, b) => b.franchise.popularity.compareTo(a.franchise.popularity));
  return ranked.take(10).toList();
});

final continuingFranchisesProvider = FutureProvider<List<FranchiseStanding>>((ref) async {
  final all = await ref.watch(franchiseStandingsProvider.future);
  final started = all.where((s) => s.started && !s.complete).toList()
    ..sort((a, b) => (b.watched / b.total).compareTo(a.watched / a.total));
  return started;
});

final personalFranchisesProvider = FutureProvider<List<FranchiseStanding>>((ref) async {
  final all = await ref.watch(franchiseStandingsProvider.future);
  final library = ref.watch(libraryProvider.select((s) => s.entries));
  if (library.isEmpty) return const [];
  final popular = {for (final s in await ref.watch(popularFranchisesProvider.future)) s.franchise.id};
  final picks = all.where((s) => !s.complete && !s.started).toList()
    ..sort((a, b) => b.score.compareTo(a.score));
  final fresh = picks.where((s) => !popular.contains(s.franchise.id) || s.reason.startsWith('Because')).toList();
  return fresh.take(10).toList();
});
