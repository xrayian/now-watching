import '../../domain/import_entry.dart';
import '../../domain/media_title.dart';
import '../repositories/catalog_repository.dart';

class TitleMatcher {
  TitleMatcher(this.catalog);

  final CatalogRepository catalog;

  Future<MediaTitle?> match(ImportEntry entry) async {
    final known = entry.tmdbId;
    if (known != null) return _full(await catalog.summary(known));
    final imdb = entry.imdbId;
    if (imdb != null) {
      final found = await catalog.findByImdb(imdb);
      if (found != null) return _full(found);
    }
    final kinds = entry.series == null ? const [false, true] : [entry.series!];
    final year = entry.seasonHint == null ? entry.year : '';
    for (final series in kinds) {
      for (final name in entry.searchNames) {
        var results = await catalog.searchTyped(name, series: series, year: year);
        if (results.isEmpty && year.isNotEmpty) {
          results = await catalog.searchTyped(name, series: series);
        }
        final pick = _pick(results, name, entry);
        if (pick != null) return _full(pick);
      }
    }
    return null;
  }

  Future<MediaTitle?> _full(MediaTitle? title) async {
    if (title == null || title.isMovie) return title;
    return await catalog.details(title.id) ?? title;
  }

  MediaTitle? _pick(List<MediaTitle> results, String name, ImportEntry entry) {
    if (results.isEmpty) return null;
    final pool = entry.anime ? results.where((t) => t.anime).toList() : results;
    if (pool.isEmpty) return null;
    final wanted = ImportEntry.normalizeName(name);
    for (final t in pool) {
      if (ImportEntry.normalizeName(t.name) == wanted) return t;
    }
    return pool.first;
  }
}
