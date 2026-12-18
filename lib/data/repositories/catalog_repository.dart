import '../../domain/franchise.dart';
import '../../domain/franchise_feed.dart';
import '../../domain/media_title.dart';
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
    final curated = (await assets.load()).franchises;
    var feed = await assets.franchiseFeed();
    final remote = await remoteFranchises?.call();
    if (remote != null && remote.isNewerThan(feed)) feed = remote;
    final byId = {for (final c in curated) c.id: c};
    final merged = [
      for (final f in feed.franchises)
        if (byId.remove(f.id) case final c?) f.mergedWith(c) else f,
    ];
    return [...merged, ...byId.values];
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
      );
    } on Exception {
      return local;
    }
  }
}
