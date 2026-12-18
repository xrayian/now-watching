import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sources/asset_catalog_source.dart';
import '../domain/franchise.dart';
import '../domain/media_title.dart';
import '../domain/recommender.dart';
import '../domain/shelf.dart';
import 'core_providers.dart';
import 'library_notifier.dart';
import 'settings_notifier.dart';

final bundledCatalogProvider = FutureProvider<AssetCatalog>(
  (ref) => ref.watch(catalogRepositoryProvider).bundled(),
);

final franchisesProvider = FutureProvider<List<Franchise>>(
  (ref) => ref.watch(catalogRepositoryProvider).franchises(),
);

final franchiseProvider = FutureProvider.family<Franchise?, String>((
  ref,
  id,
) async {
  final all = await ref.watch(franchisesProvider.future);
  for (final f in all) {
    if (f.id == id) return f;
  }
  return null;
});

final titleSummaryProvider = FutureProvider.family<MediaTitle?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).summary(id),
);

final titleDetailsProvider = FutureProvider.family<MediaTitle?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).details(id),
);

final trendingProvider = FutureProvider<List<MediaTitle>>(
  (ref) => ref.watch(catalogRepositoryProvider).trending(),
);

final shelfProvider = FutureProvider.family<List<MediaTitle>, Shelf>((ref, shelf) async {
  final dismissed = ref.watch(settingsProvider.select((s) => s.dismissed));
  final found = await ref.watch(catalogRepositoryProvider).shelf(shelf);
  return found.where((t) => !dismissed.contains(t.id)).toList();
});

final knownTitlesProvider = FutureProvider<Map<String, MediaTitle>>((
  ref,
) async {
  final bundled = await ref.watch(bundledCatalogProvider.future);
  final ids = ref.watch(libraryProvider.select((s) => s.entries.keys.toSet()));
  final extra = ids.where((id) => !bundled.titles.containsKey(id)).toList();
  final fetched = await Future.wait([
    for (final id in extra) ref.watch(titleSummaryProvider(id).future),
  ]);
  return {
    ...bundled.titles,
    for (final t in fetched.nonNulls) t.id: t,
  };
});

final recommenderProvider = FutureProvider<Recommender>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final franchises = await ref.watch(franchisesProvider.future);
  final library = ref.watch(libraryProvider.select((s) => s.entries));
  final dismissed = ref.watch(settingsProvider.select((s) => s.dismissed));
  return Recommender(
    titles: titles,
    franchises: franchises,
    library: library,
    dismissed: dismissed,
  );
});

final titleArtProvider = FutureProvider.family<({String? poster, String? backdrop}), String>((
  ref,
  id,
) async {
  final t = await ref.watch(titleSummaryProvider(id).future);
  return (poster: t?.posterPath, backdrop: t?.backdropPath);
});

final franchiseTitlesProvider = FutureProvider.family<Map<String, MediaTitle>, String>((
  ref,
  id,
) async {
  final franchise = await ref.watch(franchiseProvider(id).future);
  if (franchise == null) return const {};
  final known = await ref.watch(knownTitlesProvider.future);
  final missing = franchise.items.where((i) => !known.containsKey(i)).toList();
  final fetched = await Future.wait([
    for (final i in missing) ref.watch(titleSummaryProvider(i).future),
  ]);
  return {
    for (final i in franchise.items)
      if (known[i] case final t?) i: t,
    for (final t in fetched.nonNulls) t.id: t,
  };
});
