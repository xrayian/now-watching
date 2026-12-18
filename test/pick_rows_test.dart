import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/pick_rows.dart';
import 'package:my_watch_history/domain/recommender.dart';

MediaTitle movie(String id) => MediaTitle.fromJson({
  'id': id,
  'kind': 'movie',
  'name': id,
  'year': '2020',
  'overview': '',
  'runtime': 120,
});

List<String> ids(PickRow row) => [for (final t in row.titles) t.id];

void main() {
  final seed = movie('movie:seed');
  final other = movie('movie:other');
  const because = 'Because you watched movie:seed';
  const becauseOther = 'Because you watched movie:other';
  const next = 'Next in Saga';

  bool any(MediaTitle _) => true;

  test('groups picks by reason and keeps the seed', () {
    final rows = groupPicks([
      Pick(title: movie('movie:1'), reason: because, seed: seed),
      Pick(title: movie('movie:2'), reason: next),
      Pick(title: movie('movie:3'), reason: because, seed: seed),
    ]);
    expect(rows.map((r) => r.heading), [because, next]);
    expect(ids(rows.first), ['movie:1', 'movie:3']);
    expect(rows.first.seed, seed);
    expect(rows.last.seed, isNull);
  });

  test('tops up a thin seed row from its recommendations', () {
    final rows = fillPickRows(
      [PickRow(heading: because, titles: [movie('movie:1')], seed: seed)],
      extras: {
        seed.id: [movie('movie:seed'), movie('movie:1'), movie('movie:4'), movie('movie:5')],
      },
      canSuggest: any,
    );
    expect(ids(rows.single), ['movie:1', 'movie:4', 'movie:5']);
  });

  test('drops a seed row that stays under three titles', () {
    final rows = fillPickRows(
      [
        PickRow(heading: because, titles: [movie('movie:1')], seed: seed),
        PickRow(heading: becauseOther, titles: [movie('movie:2'), movie('movie:3')], seed: other),
      ],
      extras: {
        seed.id: [movie('movie:4')],
      },
      canSuggest: any,
    );
    expect(rows, isEmpty);
  });

  test('keeps a single franchise pick as a single row', () {
    final rows = fillPickRows(
      [PickRow(heading: next, titles: [movie('movie:1')])],
      extras: const {},
      canSuggest: any,
    );
    expect(rows.single.isSingle, isTrue);
  });

  test('never repeats a title across rows or the hero', () {
    final rows = fillPickRows(
      [
        PickRow(heading: next, titles: [movie('movie:2')]),
        PickRow(heading: because, titles: [movie('movie:1')], seed: seed),
      ],
      extras: {
        seed.id: [movie('movie:2'), movie('movie:hero'), movie('movie:4'), movie('movie:5')],
      },
      canSuggest: any,
      exclude: {'movie:hero'},
    );
    expect(ids(rows.last), ['movie:1', 'movie:4', 'movie:5']);
  });

  test('skips recommendations the user cannot be suggested', () {
    final rows = fillPickRows(
      [PickRow(heading: because, titles: [movie('movie:1')], seed: seed)],
      extras: {
        seed.id: [movie('movie:watched'), movie('movie:4'), movie('movie:5')],
      },
      canSuggest: (t) => t.id != 'movie:watched',
    );
    expect(ids(rows.single), ['movie:1', 'movie:4', 'movie:5']);
  });

  test('stops at the row limit', () {
    final rows = fillPickRows(
      [for (var i = 0; i < 6; i++) PickRow(heading: 'Next in $i', titles: [movie('movie:$i')])],
      extras: const {},
      canSuggest: any,
      maxRows: 4,
    );
    expect(rows, hasLength(4));
  });
}
