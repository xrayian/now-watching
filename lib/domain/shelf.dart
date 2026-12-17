import 'media_title.dart';

enum ShelfScope {
  series,
  movies,
  anime;

  bool matches(MediaTitle t) => switch (this) {
    ShelfScope.series => t.isSeries && !t.anime,
    ShelfScope.movies => t.isMovie && !t.anime,
    ShelfScope.anime => t.anime,
  };
}

enum Shelf {
  trendingSeries('Trending series', ShelfScope.series),
  airingSeries('New episodes this week', ShelfScope.series),
  popularSeries('Popular series', ShelfScope.series),
  topSeries('Top rated series', ShelfScope.series),
  trendingMovies('Trending movies', ShelfScope.movies),
  nowPlaying('In cinemas now', ShelfScope.movies),
  popularMovies('Popular movies', ShelfScope.movies),
  topMovies('Top rated movies', ShelfScope.movies),
  popularAnime('Popular anime', ShelfScope.anime),
  airingAnime('Anime airing now', ShelfScope.anime),
  topAnime('Top rated anime', ShelfScope.anime),
  animeMovies('Anime films', ShelfScope.anime);

  const Shelf(this.label, this.scope);

  final String label;
  final ShelfScope scope;
}
