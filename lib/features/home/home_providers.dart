import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/franchise.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/recommender.dart';
import '../../domain/shelf.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';

enum HomeFilter { all, series, movies, anime, franchises }

extension HomeFilterMatch on HomeFilter {
  String get label => switch (this) {
    HomeFilter.all => 'All',
    HomeFilter.series => 'Series',
    HomeFilter.movies => 'Movies',
    HomeFilter.anime => 'Anime',
    HomeFilter.franchises => 'Franchises',
  };

  List<Shelf> get shelves => switch (this) {
    HomeFilter.all => const [
      Shelf.popularSeries,
      Shelf.popularMovies,
      Shelf.popularAnime,
      Shelf.nowPlaying,
      Shelf.airingSeries,
      Shelf.topSeries,
      Shelf.topMovies,
      Shelf.topAnime,
    ],
    HomeFilter.series => const [
      Shelf.trendingSeries,
      Shelf.airingSeries,
      Shelf.popularSeries,
      Shelf.topSeries,
    ],
    HomeFilter.movies => const [
      Shelf.trendingMovies,
      Shelf.nowPlaying,
      Shelf.popularMovies,
      Shelf.topMovies,
    ],
    HomeFilter.anime => const [
      Shelf.popularAnime,
      Shelf.airingAnime,
      Shelf.topAnime,
      Shelf.animeMovies,
    ],
    HomeFilter.franchises => const [],
  };

  bool matches(MediaTitle t) => switch (this) {
    HomeFilter.all || HomeFilter.franchises => true,
    HomeFilter.series => t.isSeries && !t.anime,
    HomeFilter.movies => t.isMovie && !t.anime,
    HomeFilter.anime => t.anime,
  };
}

final homeFilterProvider = NotifierProvider<HomeFilterNotifier, HomeFilter>(
  HomeFilterNotifier.new,
);

class HomeFilterNotifier extends Notifier<HomeFilter> {
  @override
  HomeFilter build() => HomeFilter.all;

  void select(HomeFilter filter) => state = filter;
}

class HeroSlide {
  const HeroSlide({required this.title, this.reason, this.inProgress = false});

  final MediaTitle title;
  final String? reason;
  final bool inProgress;
}

class HomeFeed {
  const HomeFeed({
    required this.slides,
    required this.continueWatching,
    required this.picks,
    required this.franchises,
    required this.trending,
  });

  final List<HeroSlide> slides;
  final List<MediaTitle> continueWatching;
  final List<Pick> picks;
  final List<Franchise> franchises;
  final List<MediaTitle> trending;
}

final continueWatchingProvider = FutureProvider<List<MediaTitle>>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final library = ref.watch(libraryProvider.select((s) => s.entries));
  final active = library.values
      .where((p) => titles[p.titleId]?.isInProgress(p) ?? false)
      .toList()
    ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  return [for (final p in active) titles[p.titleId]!];
});

final homeFeedProvider = FutureProvider<HomeFeed>((ref) async {
  final filter = ref.watch(homeFilterProvider);
  final recommender = await ref.watch(recommenderProvider.future);
  final continuing = await ref.watch(continueWatchingProvider.future);
  final franchises = await ref.watch(franchisesProvider.future);
  final trending = await ref.watch(trendingProvider.future);

  final picks = recommender.picks().where((p) => filter.matches(p.title)).toList();
  final cont = continuing.where(filter.matches).toList();
  final trend = trending.where(filter.matches).toList();
  var popular = filter == HomeFilter.all ? trend : const <MediaTitle>[];
  var popularReason = 'Popular right now';
  if (popular.isEmpty && filter.shelves.isNotEmpty) {
    final first = filter.shelves.first;
    try {
      popular = await ref.watch(shelfProvider(first).future);
      popularReason = first.label;
    } on Exception {
      popular = trend;
    }
  }
  final library = ref.watch(libraryProvider.select((s) => s.entries));
  final slides = <HeroSlide>[];
  final seen = <String>{};
  void add(HeroSlide slide) {
    if (seen.add(slide.title.id)) slides.add(slide);
  }

  final resuming = cont.firstOrNull;
  if (resuming != null) add(HeroSlide(title: resuming, inProgress: true));
  final top = picks.firstOrNull;
  if (top != null) add(HeroSlide(title: top.title, reason: top.reason));
  for (final t in popular) {
    if (slides.length >= 7) break;
    final p = library[t.id];
    if (p != null && (p.movieWatched || p.dropped || t.isInProgress(p))) continue;
    if (t.backdropPath == null && t.posterPath == null) continue;
    add(HeroSlide(title: t, reason: popularReason));
  }
  return HomeFeed(
    slides: slides,
    continueWatching: resuming == null ? cont : cont.skip(1).toList(),
    picks: top == null ? picks : picks.skip(1).toList(),
    franchises: franchises,
    trending: trend,
  );
});
