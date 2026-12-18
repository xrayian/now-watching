import 'media_title.dart';
import 'recommender.dart';

class PickRow {
  const PickRow({required this.heading, required this.titles, this.seed});

  final String heading;
  final List<MediaTitle> titles;
  final MediaTitle? seed;

  bool get isSingle => titles.length == 1;
}

List<PickRow> groupPicks(Iterable<Pick> picks) {
  final titles = <String, List<MediaTitle>>{};
  final seeds = <String, MediaTitle?>{};
  for (final p in picks) {
    titles.putIfAbsent(p.reason, () => []).add(p.title);
    seeds.putIfAbsent(p.reason, () => p.seed);
  }
  return [
    for (final e in titles.entries)
      PickRow(heading: e.key, titles: List.unmodifiable(e.value), seed: seeds[e.key]),
  ];
}

List<PickRow> fillPickRows(
  List<PickRow> groups, {
  required Map<String, List<MediaTitle>> extras,
  required bool Function(MediaTitle) canSuggest,
  Set<String> exclude = const {},
  int minSeedRow = 3,
  int maxRowLength = 15,
  int maxRows = 4,
}) {
  final used = {
    ...exclude,
    for (final g in groups)
      for (final t in g.titles) t.id,
  };
  final rows = <PickRow>[];
  for (final g in groups) {
    if (rows.length >= maxRows) break;
    final titles = [
      for (final t in g.titles)
        if (!exclude.contains(t.id)) t,
    ];
    final seed = g.seed;
    if (seed != null && titles.length < minSeedRow) {
      final taken = {...used};
      for (final t in extras[seed.id] ?? const <MediaTitle>[]) {
        if (titles.length >= maxRowLength) break;
        if (t.id == seed.id || taken.contains(t.id) || !canSuggest(t)) continue;
        taken.add(t.id);
        titles.add(t);
      }
      if (titles.length < minSeedRow) continue;
      used.addAll(taken);
    }
    if (titles.isEmpty) continue;
    rows.add(PickRow(heading: g.heading, titles: List.unmodifiable(titles), seed: seed));
  }
  return rows;
}
