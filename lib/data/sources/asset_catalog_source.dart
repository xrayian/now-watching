import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/franchise.dart';
import '../../domain/franchise_feed.dart';
import '../../domain/media_title.dart';
import '../../domain/shelf.dart';
import 'catalog_source.dart';

class AssetCatalog {
  const AssetCatalog({required this.titles, required this.franchises});

  final Map<String, MediaTitle> titles;
  final List<Franchise> franchises;
}

class AssetCatalogSource implements CatalogSource {
  AssetCatalogSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const path = 'assets/catalog/sample_catalog.json';
  static const franchisesPath = 'assets/catalog/franchises.json';

  final AssetBundle _bundle;
  Future<AssetCatalog>? _catalog;

  Future<FranchiseFeed>? _feed;

  Future<AssetCatalog> load() => _catalog ??= _read();

  Future<FranchiseFeed> franchiseFeed() => _feed ??= _readFeed();

  Future<FranchiseFeed> _readFeed() async {
    try {
      return FranchiseFeed.parse(await _bundle.loadString(franchisesPath));
    } on Exception {
      return FranchiseFeed.empty;
    }
  }

  Future<AssetCatalog> _read() async {
    final raw = jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>;
    final titles = <String, MediaTitle>{
      for (final t in raw['titles'] as List<dynamic>)
        (t as Map<String, dynamic>)['id'] as String: MediaTitle.fromJson(t),
    };
    final franchises = [
      for (final f in raw['franchises'] as List<dynamic>)
        Franchise.fromJson(f as Map<String, dynamic>),
    ];
    return AssetCatalog(titles: titles, franchises: franchises);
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
    final franchiseHits = {
      for (final f in catalog.franchises)
        if (f.name.toLowerCase().contains(needle)) ...f.items,
    };
    return catalog.titles.values
        .where(
          (t) =>
              t.name.toLowerCase().contains(needle) ||
              franchiseHits.contains(t.id),
        )
        .toList();
  }
}
