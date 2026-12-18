class ReviewScores {
  const ReviewScores({
    this.malScore,
    this.malUrl,
    this.aniListScore,
    this.aniListUrl,
    this.imdbId,
    this.imdbRating,
    this.imdbVotes,
    this.rottenTomatoes,
    this.metacritic,
  });

  factory ReviewScores.fromJson(Map<String, dynamic> json) => ReviewScores(
    malScore: (json['malScore'] as num?)?.toDouble(),
    malUrl: json['malUrl'] as String?,
    aniListScore: (json['aniListScore'] as num?)?.toInt(),
    aniListUrl: json['aniListUrl'] as String?,
    imdbId: json['imdbId'] as String?,
    imdbRating: (json['imdbRating'] as num?)?.toDouble(),
    imdbVotes: (json['imdbVotes'] as num?)?.toInt(),
    rottenTomatoes: (json['rottenTomatoes'] as num?)?.toInt(),
    metacritic: (json['metacritic'] as num?)?.toInt(),
  );

  final double? malScore;
  final String? malUrl;
  final int? aniListScore;
  final String? aniListUrl;
  final String? imdbId;
  final double? imdbRating;
  final int? imdbVotes;
  final int? rottenTomatoes;
  final int? metacritic;

  String? get imdbUrl => imdbId == null ? null : 'https://www.imdb.com/title/$imdbId/';

  bool get isEmpty =>
      malScore == null &&
      aniListScore == null &&
      imdbRating == null &&
      rottenTomatoes == null &&
      metacritic == null;

  ReviewScores orElse(ReviewScores other) => ReviewScores(
    malScore: malScore ?? other.malScore,
    malUrl: malUrl ?? other.malUrl,
    aniListScore: aniListScore ?? other.aniListScore,
    aniListUrl: aniListUrl ?? other.aniListUrl,
    imdbId: imdbId ?? other.imdbId,
    imdbRating: imdbRating ?? other.imdbRating,
    imdbVotes: imdbVotes ?? other.imdbVotes,
    rottenTomatoes: rottenTomatoes ?? other.rottenTomatoes,
    metacritic: metacritic ?? other.metacritic,
  );

  Map<String, dynamic> toJson() => {
    'malScore': ?malScore,
    'malUrl': ?malUrl,
    'aniListScore': ?aniListScore,
    'aniListUrl': ?aniListUrl,
    'imdbId': ?imdbId,
    'imdbRating': ?imdbRating,
    'imdbVotes': ?imdbVotes,
    'rottenTomatoes': ?rottenTomatoes,
    'metacritic': ?metacritic,
  };
}

Map<String, dynamic> malApiEntry(Map<String, dynamic> node) {
  final alt = (node['alternative_titles'] as Map<String, dynamic>?) ?? const {};
  final id = node['id'];
  return {
    'mal_id': id,
    'url': 'https://myanimelist.net/anime/$id',
    'title': node['title'],
    'title_english': alt['en'],
    'title_japanese': alt['ja'],
    'title_synonyms': alt['synonyms'] ?? const <dynamic>[],
    'type': switch (node['media_type']) {
      'tv' => 'TV',
      'movie' => 'Movie',
      'ona' => 'ONA',
      'ova' => 'OVA',
      'special' => 'Special',
      final Object? other => '$other',
    },
    'score': node['mean'],
    'scored_by': node['num_scoring_users'],
    'aired': {'from': node['start_date']},
  };
}

Map<String, dynamic> aniListEntry(Map<String, dynamic> media) {
  final titles = (media['title'] as Map<String, dynamic>?) ?? const {};
  final start = (media['startDate'] as Map<String, dynamic>?) ?? const {};
  return {
    'id': media['id'],
    'url': media['siteUrl'],
    'title': titles['romaji'],
    'title_english': titles['english'],
    'title_japanese': titles['native'],
    'title_synonyms': media['synonyms'] ?? const <dynamic>[],
    'type': switch (media['format']) {
      'TV' || 'TV_SHORT' => 'TV',
      'MOVIE' => 'Movie',
      'ONA' => 'ONA',
      'OVA' => 'OVA',
      final Object? other => '$other',
    },
    'score': media['averageScore'],
    'scored_by': media['popularity'],
    'year': start['year'],
  };
}

String normaliseTitle(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

Map<String, dynamic>? pickMalMatch(
  List<dynamic> results, {
  required String name,
  required int? year,
  required bool movie,
}) {
  final wanted = normaliseTitle(name);
  if (wanted.isEmpty) return null;
  Map<String, dynamic>? best;
  var bestRank = 0;
  var bestVotes = -1;
  for (final r in results) {
    if (r is! Map<String, dynamic>) continue;
    final type = r['type'];
    if ((type == 'Movie') != movie) continue;
    final names = [for (final n in _malNames(r)) normaliseTitle(n)].where((n) => n.isNotEmpty).toList();
    final exact = names.contains(wanted);
    final mainType = movie || type == 'TV' || type == 'ONA';
    final close =
        !movie &&
        mainType &&
        names.any((n) => n.length >= 4 && wanted.length >= 4 && (n.contains(wanted) || wanted.contains(n)));
    if (!exact && !close) continue;
    final found = _malYear(r);
    final gap = year == null || found == null ? null : (year - found).abs();
    if (gap != null && gap > 1) continue;
    if (!exact && gap == null) continue;
    final rank = (exact ? 8 : 1) + (gap == 0 ? 4 : gap == 1 ? 2 : 0) + (mainType ? 1 : 0);
    final votes = switch (r['scored_by']) {
      final num n => n.toInt(),
      _ => 0,
    };
    if (rank > bestRank || (rank == bestRank && votes > bestVotes)) {
      best = r;
      bestRank = rank;
      bestVotes = votes;
    }
  }
  return best;
}

List<String> _malNames(Map<String, dynamic> r) => [
  for (final key in ['title', 'title_english', 'title_japanese'])
    if (r[key] case final String n) n,
  if (r['title_synonyms'] case final List<dynamic> synonyms)
    for (final s in synonyms)
      if (s case final String n) n,
  if (r['titles'] case final List<dynamic> titles)
    for (final t in titles)
      if (t case {'title': final String n}) n,
];

int? _malYear(Map<String, dynamic> r) {
  if (r['year'] case final int y when y > 0) return y;
  if (r['aired'] case {'from': final String from} when from.length >= 4) {
    return int.tryParse(from.substring(0, 4));
  }
  return null;
}
