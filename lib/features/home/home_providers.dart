import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/franchise.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/recommender.dart';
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

class HomeFeed {
  const HomeFeed({
    required this.hero,
    required this.heroReason,
    required this.heroInProgress,
    required this.continueWatching,
    required this.picks,
    required this.franchises,
    required this.trending,
  });

  final MediaTitle? hero;
  final String? heroReason;
  final bool heroInProgress;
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
  final resuming = cont.firstOrNull;
  if (resuming != null) {
    return HomeFeed(
      hero: resuming,
      heroReason: null,
      heroInProgress: true,
      continueWatching: cont.skip(1).toList(),
      picks: picks,
      franchises: franchises,
      trending: trend,
    );
  }
  final hero = picks.firstOrNull;
  return HomeFeed(
    hero: hero?.title ?? trend.firstOrNull,
    heroReason: hero?.reason ?? (trend.isEmpty ? null : 'Popular right now'),
    heroInProgress: false,
    continueWatching: cont,
    picks: hero == null ? picks : picks.skip(1).toList(),
    franchises: franchises,
    trending: trend,
  );
});
