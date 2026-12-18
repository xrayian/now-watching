import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/review_scores.dart';

Map<String, dynamic> entry(
  int id,
  String title, {
  String type = 'TV',
  int? year,
  String? english,
  num? score,
  int scoredBy = 1000,
}) => {
  'mal_id': id,
  'url': 'https://myanimelist.net/anime/$id',
  'title': title,
  'title_english': english,
  'title_synonyms': <dynamic>[],
  'titles': [
    {'type': 'Default', 'title': title},
  ],
  'type': type,
  'score': score,
  'scored_by': scoredBy,
  'year': year,
  'aired': {'from': year == null ? null : '$year-04-07T00:00:00+00:00'},
};

void main() {
  final results = [
    entry(16498, 'Shingeki no Kyojin', english: 'Attack on Titan', year: 2013, score: 8.55),
    entry(25777, 'Shingeki no Kyojin Season 2', english: 'Attack on Titan Season 2', year: 2017, score: 8.5),
    entry(23775, 'Shingeki no Kyojin Movie 1', english: 'Attack on Titan: Crimson Bow and Arrow', type: 'Movie', year: 2014),
  ];

  test('picks the first season by English title and year', () {
    final match = pickMalMatch(results, name: 'Attack on Titan', year: 2013, movie: false);
    expect(match?['mal_id'], 16498);
  });

  test('ignores entries of the wrong type', () {
    expect(pickMalMatch(results, name: 'Attack on Titan', year: 2013, movie: true), isNull);
  });

  test('rejects a name match from another era', () {
    expect(pickMalMatch(results, name: 'Attack on Titan', year: 2020, movie: false), isNull);
  });

  test('rejects unrelated titles', () {
    expect(pickMalMatch(results, name: 'Frieren', year: 2013, movie: false), isNull);
  });

  test('ignores punctuation and case', () {
    final match = pickMalMatch(
      [entry(9253, 'Steins;Gate', english: 'Steins;Gate', year: 2011, score: 9.07)],
      name: 'STEINS GATE',
      year: 2011,
      movie: false,
    );
    expect(match?['mal_id'], 9253);
  });

  test('round trips through json', () {
    const scores = ReviewScores(malScore: 8.55, imdbRating: 9.1, imdbVotes: 1200, rottenTomatoes: 95, imdbId: 'tt2560140');
    final back = ReviewScores.fromJson(scores.toJson());
    expect(back.malScore, 8.55);
    expect(back.imdbVotes, 1200);
    expect(back.rottenTomatoes, 95);
    expect(back.isEmpty, isFalse);
    expect(const ReviewScores(imdbId: 'tt1').isEmpty, isTrue);
  });
}
