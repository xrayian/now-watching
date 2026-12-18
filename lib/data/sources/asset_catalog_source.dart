import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/media_title.dart';
import '../../domain/search_rank.dart';
import '../../domain/shelf.dart';
import 'catalog_source.dart';

class AssetCatalog {
  const AssetCatalog({required this.titles});

  final Map<String, MediaTitle> titles;
}

class AssetCatalogSource implements CatalogSource {
  AssetCatalogSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const path = 'assets/catalog/sample_catalog.json';

  final AssetBundle _bundle;
  Future<AssetCatalog>? _catalog;

  Future<AssetCatalog> load() => _catalog ??= _read();

  Future<AssetCatalog> _read() async {
    final raw = jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>;
    final titles = <String, MediaTitle>{
      for (final t in raw['titles'] as List<dynamic>)
        (t as Map<String, dynamic>)['id'] as String: MediaTitle.fromJson(t),
    };
    return AssetCatalog(titles: titles);
  }

  @override
  Future<MediaTitle?> summary(String id) async => (await load()).titles[id];

  @override
  Future<MediaTitle?> details(String id) => summary(id);

  @override
  Future<List<MediaTitle>> trending() async {
    final titles = (await load()).titles;
    const ids = [
      'movie:872585',
      'movie:693134',
      'tv:95396',
      'movie:299534',
      'movie:129',
      'tv:1396',
    ];
    return [for (final id in ids) ?titles[id]];
  }

  @override
  Future<List<MediaTitle>> shelf(Shelf shelf) async =>
      (await load()).titles.values.where(shelf.scope.matches).toList();

  @override
  Future<List<MediaTitle>> search(String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    final catalog = await load();
    return rankSearchResults(
      catalog.titles.values.where((t) => t.name.toLowerCase().contains(needle)),
      needle,
      title: (t) => t.name,
      votes: (t) => t.votes,
    );
  }
}
