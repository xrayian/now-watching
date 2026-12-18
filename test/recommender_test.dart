import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/franchise.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/recommender.dart';
import 'package:my_watch_history/domain/title_progress.dart';

MediaTitle movie(String id, {List<String> similar = const []}) => MediaTitle.fromJson({
  'id': id,
  'kind': 'movie',
  'name': id,
  'year': '2020',
  'overview': '',
  'runtime': 120,
  'similar': similar,
});

void main() {
  final titles = {
    for (final t in [
      movie('movie:1', similar: ['movie:9']),
      movie('movie:2'),
      movie('movie:3'),
      movie('movie:9'),
    ])
      t.id: t,
  };
  const saga = Franchise(
    id: 'saga',
    name: 'Saga',
    subtitle: '',
    palette: MediaTitle.fallbackPalette,
    items: ['movie:1', 'movie:2', 'movie:3'],
  );

  test('suggests skipped and next franchise entries', () {
    final r = Recommender(
      titles: titles,
      franchises: const [saga],
      library: {
        'movie:1': const TitleProgress(titleId: 'movie:1', movieWatched: true),
        'movie:3': const TitleProgress(titleId: 'movie:3', movieWatched: true),
      },
    );
    final picks = r.picks();
    expect(picks.first.title.id, 'movie:2');
    expect(picks.first.reason, 'You skipped this in Saga');
    expect(picks.any((p) => p.title.id == 'movie:9'), isTrue);
  });

  test('dismissed titles are left out', () {
    final r = Recommender(
      titles: titles,
      franchises: const [saga],
      library: {
        'movie:1': const TitleProgress(titleId: 'movie:1', movieWatched: true),
      },
      dismissed: {'movie:2'},
    );
    final ids = r.picks().map((p) => p.title.id);
    expect(ids, isNot(contains('movie:2')));
    expect(ids, isNot(contains('movie:1')));
  });

  test('similar picks remember the title they came from', () {
    final r = Recommender(
      titles: titles,
      franchises: const [],
      library: {
        'movie:1': const TitleProgress(titleId: 'movie:1', movieWatched: true),
      },
    );
    final pick = r.picks().singleWhere((p) => p.title.id == 'movie:9');
    expect(pick.seed?.id, 'movie:1');
  });
}
