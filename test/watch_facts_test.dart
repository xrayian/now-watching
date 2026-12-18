import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/title_progress.dart';
import 'package:my_watch_history/domain/watch_facts.dart';

MediaTitle film(String id, {required String year, int runtime = 100, List<String> genres = const [], List<String> cast = const [], String? director}) =>
    MediaTitle.fromJson({
      'id': id,
      'kind': 'movie',
      'name': 'Film $id',
      'year': year,
      'overview': '',
      'runtime': runtime,
      'genres': genres,
      'cast': cast,
      'credit': ?director,
    });

MediaTitle show(String id, {required int episodes, String year = '2020', bool anime = false, String? network}) =>
    MediaTitle.fromJson({
      'id': id,
      'kind': 'series',
      'name': 'Show $id',
      'year': year,
      'overview': '',
      'anime': anime,
      'genres': ['Animation'],
      'seasons': [
        {
          'number': 1,
          'name': 'Season 1',
          'episodes': [
            for (var e = 1; e <= episodes; e++) {'number': e, 'title': 'E$e', 'runtime': 24},
          ],
        },
      ],
    }).copyNetwork(network);

extension on MediaTitle {
  MediaTitle copyNetwork(String? value) => MediaTitle(
    id: id,
    kind: kind,
    name: name,
    year: year,
    overview: overview,
    palette: palette,
    anime: anime,
    genres: genres,
    seasons: seasons,
    network: value,
  );
}

TitleProgress watchedFilm(String id, {int rating = 0, DateTime? at}) =>
    TitleProgress(titleId: id, movieWatched: true, rating: rating, updatedAt: at);

TitleProgress episodes(MediaTitle t, int count) => TitleProgress(
  titleId: t.id,
  episodes: {for (var e = 1; e <= count; e++) TitleProgress.key(1, e)},
);

void main() {
  final now = DateTime(2026, 12, 18);

  test('an empty library has no facts', () {
    expect(watchFacts({}, [], now: now), isEmpty);
  });

  test('builds genre, actor, director, decade, oldest and longest film facts', () {
    final titles = {
      for (final t in [
        film('a', year: '1972', runtime: 175, genres: ['Crime', 'Drama'], cast: ['Al Pacino'], director: 'Francis Ford Coppola'),
        film('b', year: '1974', runtime: 202, genres: ['Crime', 'Drama'], cast: ['Al Pacino'], director: 'Francis Ford Coppola'),
        film('c', year: '1975', genres: ['Drama'], cast: ['Jack Nicholson']),
      ])
        t.id: t,
    };
    final facts = watchFacts(titles, [for (final id in titles.keys) watchedFilm(id)], now: now);
    final byKind = {for (final f in facts) f.kind: f};

    expect(byKind[FactKind.genre]?.value, 'Drama');
    expect(byKind[FactKind.genre]?.caption, contains('3 titles'));
    expect(byKind[FactKind.actor]?.value, 'Al Pacino');
    expect(byKind[FactKind.creator]?.value, 'Francis Ford Coppola');
    expect(byKind[FactKind.decade]?.value, '1970s');
    expect(byKind[FactKind.decade]?.caption, startsWith('100%'));
    expect(byKind[FactKind.oldest]?.value, 'Film a');
    expect(byKind[FactKind.longestFilm]?.value, 'Film b');
    expect(byKind[FactKind.longestFilm]?.caption, contains('3h 22m'));
    expect(byKind[FactKind.finishRate]?.value, '100%');
  });

  test('biggest run, anime share and home channel come from episodes', () {
    final a = show('a', episodes: 30, anime: true, network: 'Tokyo TV');
    final b = show('b', episodes: 12, network: 'Tokyo TV');
    final facts = watchFacts({a.id: a, b.id: b}, [episodes(a, 30), episodes(b, 4)], now: now);
    final byKind = {for (final f in facts) f.kind: f};

    expect(byKind[FactKind.binge]?.value, 'Show a');
    expect(byKind[FactKind.binge]?.caption, startsWith('30 episodes'));
    expect(byKind[FactKind.anime]?.value, '88%');
    expect(byKind[FactKind.network]?.value, 'Tokyo TV');
  });

  test('likes, plan-to-watch time and busiest month', () {
    final titles = {
      for (final id in ['a', 'b', 'c', 'd']) id: film(id, year: '2024', runtime: 90),
    };
    final facts = watchFacts(titles, [
      watchedFilm('a', rating: 1, at: DateTime(2026, 11, 2)),
      watchedFilm('b', rating: 1, at: DateTime(2026, 11, 9)),
      watchedFilm('c', rating: 1, at: DateTime(2025, 3, 1)),
      const TitleProgress(titleId: 'd', saved: true),
    ], now: now);
    final byKind = {for (final f in facts) f.kind: f};

    expect(byKind[FactKind.liked]?.value, '3');
    expect(byKind[FactKind.backlog]?.value, '2 hours');
    expect(byKind[FactKind.busiestMonth]?.value, 'November');
    expect(byKind[FactKind.oldest], isNull);
  });

  test('small libraries skip facts that would not mean much', () {
    final a = film('a', year: '2023', genres: ['Comedy']);
    final kinds = watchFacts({a.id: a}, [watchedFilm('a')], now: now).map((f) => f.kind);
    expect(kinds, isNot(contains(FactKind.genre)));
    expect(kinds, isNot(contains(FactKind.finishRate)));
    expect(kinds, isNot(contains(FactKind.marathon)));
  });
}
