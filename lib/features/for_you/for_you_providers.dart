import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/shelf.dart';
import '../../domain/taste.dart';
import '../../state/catalog_providers.dart';
import '../../state/core_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';

typedef TitleRow = ({String heading, List<MediaTitle> titles});

class ForYouFeed {
  const ForYouFeed({
    required this.hero,
    required this.top,
    required this.rows,
    required this.planned,
    required this.tasteGenres,
    required this.cold,
  });

  final Suggestion? hero;
  final List<Suggestion> top;
  final List<TitleRow> rows;
  final List<MediaTitle> planned;
  final List<String> tasteGenres;
  final bool cold;

  bool get isEmpty => hero == null && top.isEmpty && rows.isEmpty;
}

Future<List<MediaTitle>> _safe(Future<List<MediaTitle>> f) async {
  try {
    return await f;
  } on Exception {
    return const [];
  }
}

final forYouProvider = FutureProvider<ForYouFeed>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final library = ref.watch(libraryProvider.select((s) => s.entries));
  final dismissed = ref.watch(settingsProvider.select((s) => s.dismissed));
  final repo = ref.watch(catalogRepositoryProvider);
  final profile = TasteProfile.from(titles, library, dismissed);
  final ranker = ForYouRanker(profile);

  final planned = [
    for (final p in library.values)
      if (p.saved && !p.dropped)
        if (titles[p.titleId] case final t? when !t.isStarted(p)) t,
  ]..sort((a, b) => profile.fit(b).compareTo(profile.fit(a)));

  if (profile.isEmpty) {
    final pools = await Future.wait([
      _safe(ref.watch(trendingProvider.future)),
      _safe(ref.watch(shelfProvider(Shelf.topMovies).future)),
      _safe(ref.watch(shelfProvider(Shelf.topSeries).future)),
      _safe(ref.watch(shelfProvider(Shelf.popularAnime).future)),
    ]);
    for (final pool in pools) {
      ranker.addPool(pool);
    }
    final ranked = ranker.ranked();
    return ForYouFeed(
      hero: ranked.firstOrNull,
      top: const [],
      rows: [
        (heading: 'Popular this week', titles: ranker.rerank(pools[0], skip: {?ranked.firstOrNull?.title.id})),
        (heading: 'Top rated films', titles: pools[1]),
        (heading: 'Top rated series', titles: pools[2]),
        (heading: 'Popular anime', titles: pools[3]),
      ],
      planned: planned,
      tasteGenres: const [],
      cold: true,
    );
  }

  final seeds = profile.seeds.take(6).toList();
  final disliked = [
    for (final id in profile.disliked.take(3))
      if (titles[id] case final t?) t,
  ];
  final genres = profile.topGenres.take(2).toList();
  final results = await Future.wait([
    for (final s in seeds) _safe(repo.recommendations(s.title)),
    for (final t in disliked) _safe(repo.recommendations(t)),
    for (final g in genres) _safe(repo.byGenre(g)),
  ]);
  final recs = results.sublist(0, seeds.length);
  final bad = results.sublist(seeds.length, seeds.length + disliked.length);
  final pools = results.sublist(seeds.length + disliked.length);

  for (final (i, s) in seeds.indexed) {
    ranker.addRecommendations(s, recs[i]);
  }
  for (final b in bad) {
    ranker.addDisliked(b);
  }
  for (final pool in pools) {
    ranker.addPool(pool);
  }

  final ranked = ranker.ranked();
  final perReason = <String, int>{};
  final picked = <Suggestion>[];
  for (final s in ranked) {
    final n = perReason[s.reason] ?? 0;
    if (n >= 3) continue;
    perReason[s.reason] = n + 1;
    picked.add(s);
    if (picked.length == 11) break;
  }
  final used = {for (final s in picked) s.title.id};

  final rows = <TitleRow>[];
  for (final (i, s) in seeds.indexed.take(3)) {
    final list = ranker.rerank(recs[i], skip: used).take(15).toList();
    if (list.length >= 4) rows.add((heading: s.reason, titles: list));
  }
  for (final (i, g) in genres.indexed) {
    final list = ranker.rerank(pools[i], skip: used).take(15).toList();
    if (list.length >= 4) rows.add((heading: 'Top ${g.toLowerCase()} for you', titles: list));
  }

  return ForYouFeed(
    hero: picked.firstOrNull,
    top: picked.skip(1).toList(),
    rows: rows,
    planned: planned,
    tasteGenres: [
      ...profile.topGenres.take(3),
      if (profile.anime > 0.3) 'Anime',
    ],
    cold: false,
  );
});
