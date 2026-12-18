import 'dart:math' as math;

enum TitleMatch {
  exact(1),
  prefix(0.6),
  word(0.3),
  partial(0);

  const TitleMatch(this.bonus);

  final double bonus;
}

final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String normalizeTitle(String value) =>
    value.toLowerCase().replaceAll(_separators, ' ').trim();

TitleMatch matchTitle(String title, String query) {
  final t = normalizeTitle(title);
  final q = normalizeTitle(query);
  if (q.isEmpty) return TitleMatch.partial;
  if (t == q) return TitleMatch.exact;
  if (t.startsWith(q)) return TitleMatch.prefix;
  if (' $t'.contains(' $q')) return TitleMatch.word;
  return TitleMatch.partial;
}

double _log10(num value) => math.log(value) / math.ln10;

double popularityScore({required int votes, double popularity = 0}) =>
    _log10(1 + math.max(votes, 0)) + 0.5 * _log10(1 + math.max(popularity, 0));

double searchScore({
  required String title,
  required String query,
  required int votes,
  double popularity = 0,
}) => popularityScore(votes: votes, popularity: popularity) + matchTitle(title, query).bonus;

List<T> rankSearchResults<T>(
  Iterable<T> items,
  String query, {
  required String Function(T item) title,
  required int Function(T item) votes,
  double Function(T item)? popularity,
}) {
  final scored = [
    for (final (index, item) in items.indexed)
      (
        item: item,
        index: index,
        score: searchScore(
          title: title(item),
          query: query,
          votes: votes(item),
          popularity: popularity?.call(item) ?? 0,
        ),
      ),
  ];
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });
  return [for (final entry in scored) entry.item];
}
