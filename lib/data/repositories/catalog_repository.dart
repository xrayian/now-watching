import '../../domain/franchise.dart';
import '../../domain/franchise_feed.dart';
import '../../domain/media_title.dart';
import '../../domain/person.dart';
import '../../domain/shelf.dart';
import '../sources/asset_catalog_source.dart';
import '../sources/tmdb_catalog_source.dart';

class CatalogRepository {
  CatalogRepository({required this.assets, this.tmdb, this.remoteFranchises});

  final AssetCatalogSource assets;
  final TmdbCatalogSource? tmdb;
  final Future<FranchiseFeed?> Function()? remoteFranchises;

  bool get usesTmdb => tmdb != null;

  void refreshLists() => tmdb?.refreshLists();

  Future<AssetCatalog> bundled() => assets.load();

  Future<List<Franchise>> franchises() async {
    final feed = await remoteFranchises?.call();
    return feed?.franchises ?? const [];
  }

  Future<List<MediaTitle>> recommendations(MediaTitle seed) async {
    final remote = tmdb;
    if (remote != null) {
      try {
        return await remote.recommendations(seed.id);
      } on Exception {
        return const [];
      }
    }
    final catalog = await assets.load();
    return [for (final id in seed.similar) ?catalog.titles[id]];
  }

  Future<List<MediaTitle>> byGenre(String genre) async {
    final remote = tmdb;
    if (remote == null) {
      final catalog = await assets.load();
      return catalog.titles.values.where((t) => t.genres.contains(genre)).toList();
    }
    try {
      final found = await Future.wait([
        remote.byGenre(genre, series: false),
        remote.byGenre(genre, series: true),
      ]);
      return [...found[0], ...found[1]];
    } on Exception {
      return const [];
    }
  }

  Future<List<CreditPerson>> credits(String id) async {
    final remote = tmdb;
    if (remote == null) return const [];
    try {
      return await remote.credits(id);
    } on Exception {
      return const [];
    }
  }

  Future<Person?> person(int id) async {
    final remote = tmdb;
    if (remote == null) return null;
    return remote.person(id);
  }

  Future<MediaTitle?> summary(String id) =>
      _merged(id, (source) => source.summary(id));

  Future<MediaTitle?> details(String id) =>
      _merged(id, (source) => source.details(id));

  Future<List<MediaTitle>> trending() async {
    final remote = tmdb;
    if (remote != null) {
      try {
        return await remote.trending();
      } on Exception {
        return assets.trending();
      }
    }
    return assets.trending();
  }

  Future<List<MediaTitle>> shelf(Shelf shelf) async {
    final remote = tmdb;
    if (remote != null) {
      try {
        final found = await remote.shelf(shelf);
        if (found.isNotEmpty) return found;
      } on Exception {
        return assets.shelf(shelf);
      }
    }
    return assets.shelf(shelf);
  }

  Future<List<MediaTitle>> search(String query) async {
    final remote = tmdb;
    if (remote != null) {
      try {
        return await remote.search(query);
      } on Exception {
        return assets.search(query);
      }
    }
    return assets.search(query);
  }

  Future<MediaTitle?> findByImdb(String imdbId) async {
    final remote = tmdb;
    if (remote == null) return null;
    try {
      return await remote.findByImdb(imdbId);
    } on Exception {
      return null;
    }
  }

  Future<List<MediaTitle>> searchTyped(
    String query, {
    required bool series,
    String? year,
  }) async {
    final remote = tmdb;
    if (remote == null) return const [];
    try {
      return await remote.searchTyped(query, series: series, year: year);
    } on Exception {
      return const [];
    }
  }

  Future<MediaTitle?> _merged(
    String id,
    Future<MediaTitle?> Function(TmdbCatalogSource source) fetch,
  ) async {
    final local = await assets.summary(id);
    final remote = tmdb;
    if (remote == null) return local;
    try {
      final fetched = await fetch(remote);
      if (fetched == null) return local;
      if (local == null) return fetched;
      return MediaTitle(
        id: fetched.id,
        kind: fetched.kind,
        anime: fetched.anime || local.anime,
        name: fetched.name,
        shortName: local.shortName,
        year: fetched.year.isEmpty ? local.year : fetched.year,
        rating: fetched.rating ?? local.rating,
        genres: fetched.genres.isEmpty ? local.genres : fetched.genres,
        network: fetched.network ?? local.network,
        creditLabel: fetched.creditLabel ?? local.creditLabel,
        credit: fetched.credit ?? local.credit,
        cast: fetched.cast.isEmpty ? local.cast : fetched.cast,
        overview: fetched.overview.isEmpty ? local.overview : fetched.overview,
        palette: local.palette,
        similar: {...local.similar, ...fetched.similar}.toList(),
        note: local.note,
        runtime: fetched.runtime ?? local.runtime,
        seasons: fetched.seasons.isEmpty ? local.seasons : fetched.seasons,
        posterPath: fetched.posterPath,
        backdropPath: fetched.backdropPath,
        score: fetched.score,
        votes: fetched.votes,
        imdbId: fetched.imdbId ?? local.imdbId,
      );
    } on Exception {
      return local;
    }
  }
}
